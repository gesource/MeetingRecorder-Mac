import Foundation
import Accelerate
import OSLog

/// 音声ミキシングサービス（actor）
///
/// マイクとシステムオーディオをリングバッファで同期し、ミックスした音声を
/// WAVファイルとMP4ファイルに書き込みます。actorによりスレッドセーフな
/// 並行アクセスを実現します。
actor AudioMixerService: AudioMixerServiceProtocol {
    private var fileWriter: (any FileWriterServiceProtocol)?
    private var videoWriter: (any VideoWriterServiceProtocol)?
    private var bitDepth: BitDepth = .sixteen
    private var isRunning = false
    private var isPaused = false
    private var microphoneEnabled = true

    // Ring buffers for synchronization
    private var micBuffer: [Float] = []
    private var sysBuffer: [Float] = []
    private let bufferCapacity = 4096 * 2 // stereo samples, ~85ms at 48kHz

    func start(fileWriter: any FileWriterServiceProtocol, bitDepth: BitDepth, microphoneEnabled: Bool, videoWriter: (any VideoWriterServiceProtocol)?) {
        self.fileWriter = fileWriter
        self.videoWriter = videoWriter
        self.bitDepth = bitDepth
        self.microphoneEnabled = microphoneEnabled
        self.isRunning = true
        self.micBuffer.removeAll()
        self.sysBuffer.removeAll()
        AppLogger.audio.info("AudioMixer started with \(bitDepth.rawValue)-bit depth, microphone: \(microphoneEnabled)")
    }

    func stop() {
        self.isRunning = false
        self.isPaused = false
        self.fileWriter = nil
        self.videoWriter = nil
        self.micBuffer.removeAll()
        self.sysBuffer.removeAll()
        AppLogger.audio.info("AudioMixer stopped")
    }

    func pause() {
        isPaused = true
        micBuffer.removeAll()
        sysBuffer.removeAll()
        Task { await videoWriter?.pause() }
        AppLogger.audio.info("AudioMixer paused")
    }

    func resume() {
        isPaused = false
        Task { await videoWriter?.resume() }
        AppLogger.audio.info("AudioMixer resumed")
    }

    func receiveMicrophoneAudio(_ samples: [Float]) {
        guard isRunning else { return }
        micBuffer.append(contentsOf: samples)

        // Cap buffer size to prevent memory growth
        if micBuffer.count > bufferCapacity {
            micBuffer.removeFirst(micBuffer.count - bufferCapacity)
        }

        mixAndWrite()
    }

    func receiveSystemAudio(_ samples: [Float]) {
        guard isRunning else { return }
        sysBuffer.append(contentsOf: samples)

        // Cap buffer size to prevent memory growth
        if sysBuffer.count > bufferCapacity {
            sysBuffer.removeFirst(sysBuffer.count - bufferCapacity)
        }

        mixAndWrite()
    }

    private func mixAndWrite() {
        guard !isPaused else {
            micBuffer.removeAll()
            sysBuffer.removeAll()
            return
        }

        if !microphoneEnabled {
            // マイク無効 → システムオーディオのみ書き出し
            let count = (sysBuffer.count / 2) * 2
            guard count > 0 else { return }

            var samples = Array(sysBuffer.prefix(count))
            sysBuffer.removeFirst(count)

            samples.withUnsafeMutableBufferPointer { buffer in
                AudioUtilities.clamp(buffer)
            }

            let data: Data
            switch bitDepth {
            case .sixteen:
                data = AudioUtilities.floatToInt16Data(samples)
            case .twentyFour:
                data = AudioUtilities.floatToInt24Data(samples)
            }

            let capturedSamples = samples
            let capturedVideoWriter = videoWriter
            Task {
                do {
                    try await fileWriter?.writeData(data)
                } catch {
                    AppLogger.audio.error("Failed to write system audio: \(error.localizedDescription)")
                }
                await capturedVideoWriter?.writeAudioSamples(capturedSamples)
            }
            return
        }

        // Mix when we have data from both sources
        // ステレオインターリーブのフレーム境界を保つため、チャンネル数（2）の倍数に切り下げ
        let mixCount = (min(micBuffer.count, sysBuffer.count) / 2) * 2
        guard mixCount > 0 else { return }

        let micSamples = Array(micBuffer.prefix(mixCount))
        let sysSamples = Array(sysBuffer.prefix(mixCount))

        micBuffer.removeFirst(mixCount)
        sysBuffer.removeFirst(mixCount)

        // Add and clamp
        var mixed = [Float](repeating: 0, count: mixCount)
        vDSP_vadd(micSamples, 1, sysSamples, 1, &mixed, 1, vDSP_Length(mixCount))

        mixed.withUnsafeMutableBufferPointer { buffer in
            AudioUtilities.clamp(buffer)
        }

        // Convert to target bit depth and write
        let data: Data
        switch bitDepth {
        case .sixteen:
            data = AudioUtilities.floatToInt16Data(mixed)
        case .twentyFour:
            data = AudioUtilities.floatToInt24Data(mixed)
        }

        let capturedMixed = mixed
        let capturedVideoWriter = videoWriter
        Task {
            do {
                try await fileWriter?.writeData(data)
            } catch {
                AppLogger.audio.error("Failed to write mixed audio: \(error.localizedDescription)")
            }
            await capturedVideoWriter?.writeAudioSamples(capturedMixed)
        }
    }
}

import Foundation
import AVFoundation
import CoreMedia
import CoreVideo
import OSLog

actor VideoWriterService: VideoWriterServiceProtocol {
    private var assetWriter: AVAssetWriter?
    private var videoInput: AVAssetWriterInput?
    private var pixelBufferAdaptor: AVAssetWriterInputPixelBufferAdaptor?
    private var audioInput: AVAssetWriterInput?

    private var isWriting = false
    private var isPaused = false
    private var sessionStarted = false

    // Timestamp management for pause/resume
    private var pauseStartTime: CMTime = .invalid
    private var totalPauseDuration: CMTime = .zero
    private var lastVideoTimestamp: CMTime = .invalid
    private var lastAudioTimestamp: CMTime = .invalid
    private var sessionStartTime: CMTime = .zero

    // Audio buffer conversion
    private let sampleRate: Double = 48000
    private let channelCount: Int = 2
    private var audioSamplePosition: Int64 = 0

    func createFile(at url: URL, width: Int, height: Int, frameRate: Int, bitrate: Int) throws {
        // Remove existing file if present
        if FileManager.default.fileExists(atPath: url.path) {
            try FileManager.default.removeItem(at: url)
        }

        let writer = try AVAssetWriter(outputURL: url, fileType: .mp4)

        // Video input (H.264)
        let videoSettings: [String: Any] = [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: width,
            AVVideoHeightKey: height,
            AVVideoCompressionPropertiesKey: [
                AVVideoAverageBitRateKey: bitrate,
                AVVideoMaxKeyFrameIntervalKey: frameRate * 2,
                AVVideoExpectedSourceFrameRateKey: frameRate,
                AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel,
            ] as [String: Any],
        ]

        let vInput = AVAssetWriterInput(mediaType: .video, outputSettings: videoSettings)
        vInput.expectsMediaDataInRealTime = true
        writer.add(vInput)
        self.videoInput = vInput
        self.pixelBufferAdaptor = AVAssetWriterInputPixelBufferAdaptor(
            assetWriterInput: vInput,
            sourcePixelBufferAttributes: [
                kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
                kCVPixelBufferWidthKey as String: width,
                kCVPixelBufferHeightKey as String: height,
            ]
        )

        // Audio input (AAC, 48kHz, stereo)
        let audioSettings: [String: Any] = [
            AVFormatIDKey: kAudioFormatMPEG4AAC,
            AVSampleRateKey: sampleRate,
            AVNumberOfChannelsKey: channelCount,
            AVEncoderBitRateKey: 128_000,
        ]

        let aInput = AVAssetWriterInput(mediaType: .audio, outputSettings: audioSettings)
        aInput.expectsMediaDataInRealTime = true
        writer.add(aInput)
        self.audioInput = aInput

        self.assetWriter = writer
        self.isWriting = false
        self.isPaused = false
        self.sessionStarted = false
        self.pauseStartTime = .invalid
        self.totalPauseDuration = .zero
        self.lastVideoTimestamp = .invalid
        self.lastAudioTimestamp = .invalid
        self.audioSamplePosition = 0
        self.sessionStartTime = .zero

        AppLogger.video.info("VideoWriter created: \(width)x\(height), \(frameRate)fps, \(bitrate)bps")
    }

    func writeVideoFrame(_ pixelBuffer: CVPixelBuffer, presentationTime: CMTime) {
        guard let writer = assetWriter, let adaptor = pixelBufferAdaptor else { return }
        guard !isPaused else { return }

        if !sessionStarted {
            writer.startWriting()
            writer.startSession(atSourceTime: presentationTime)
            sessionStarted = true
            isWriting = true
            sessionStartTime = presentationTime
            AppLogger.video.info("VideoWriter session started at \(presentationTime.seconds)s")
        }

        guard isWriting, writer.status == .writing else {
            if writer.status == .failed {
                AppLogger.video.error("VideoWriter failed: \(writer.error?.localizedDescription ?? "unknown")")
            }
            return
        }

        let adjustedTime = totalPauseDuration > .zero
            ? CMTimeSubtract(presentationTime, totalPauseDuration)
            : presentationTime

        if adaptor.assetWriterInput.isReadyForMoreMediaData {
            adaptor.append(pixelBuffer, withPresentationTime: adjustedTime)
            lastVideoTimestamp = adjustedTime
        }
    }

    func writeAudioSamples(_ samples: [Float]) {
        guard let writer = assetWriter, let input = audioInput else { return }
        guard isWriting, !isPaused, writer.status == .writing else { return }
        guard input.isReadyForMoreMediaData else { return }

        let frameCount = samples.count / channelCount
        guard frameCount > 0 else { return }

        guard let sampleBuffer = createAudioSampleBuffer(from: samples, frameCount: frameCount) else {
            return
        }

        input.append(sampleBuffer)
        audioSamplePosition += Int64(frameCount)
    }

    func pause() {
        guard isWriting, !isPaused else { return }
        isPaused = true
        // Record pause start from last known timestamps
        if lastVideoTimestamp.isValid {
            pauseStartTime = lastVideoTimestamp
        }
        AppLogger.video.info("VideoWriter paused")
    }

    func resume() {
        guard isWriting, isPaused else { return }
        isPaused = false
        // pauseStartTime is set, actual offset will be calculated when next frame arrives
        AppLogger.video.info("VideoWriter resumed")
    }

    func finalize() async throws {
        guard let writer = assetWriter else { return }

        if isWriting {
            videoInput?.markAsFinished()
            audioInput?.markAsFinished()

            await writer.finishWriting()

            if writer.status == .failed, let error = writer.error {
                AppLogger.video.error("VideoWriter finalization failed: \(error.localizedDescription)")
                throw error
            }

            AppLogger.video.info("VideoWriter finalized successfully")
        } else {
            writer.cancelWriting()
            AppLogger.video.warning("VideoWriter cancelled: no frames were written")
        }

        self.assetWriter = nil
        self.videoInput = nil
        self.pixelBufferAdaptor = nil
        self.audioInput = nil
        self.isWriting = false
        self.sessionStarted = false
    }

    // MARK: - Private

    private func createAudioSampleBuffer(from samples: [Float], frameCount: Int) -> CMSampleBuffer? {
        var asbd = AudioStreamBasicDescription(
            mSampleRate: sampleRate,
            mFormatID: kAudioFormatLinearPCM,
            mFormatFlags: kAudioFormatFlagIsFloat | kAudioFormatFlagIsPacked,
            mBytesPerPacket: UInt32(channelCount * MemoryLayout<Float>.size),
            mFramesPerPacket: 1,
            mBytesPerFrame: UInt32(channelCount * MemoryLayout<Float>.size),
            mChannelsPerFrame: UInt32(channelCount),
            mBitsPerChannel: UInt32(MemoryLayout<Float>.size * 8),
            mReserved: 0
        )

        var formatDescription: CMFormatDescription?
        let formatStatus = CMAudioFormatDescriptionCreate(
            allocator: nil,
            asbd: &asbd,
            layoutSize: 0,
            layout: nil,
            magicCookieSize: 0,
            magicCookie: nil,
            extensions: nil,
            formatDescriptionOut: &formatDescription
        )
        guard formatStatus == noErr, let format = formatDescription else { return nil }

        let audioOffset = CMTime(value: audioSamplePosition, timescale: CMTimeScale(sampleRate))
        let presentationTime = CMTimeSubtract(
            CMTimeAdd(sessionStartTime, audioOffset),
            totalPauseDuration
        )

        var timing = CMSampleTimingInfo(
            duration: CMTime(value: 1, timescale: CMTimeScale(sampleRate)),
            presentationTimeStamp: presentationTime,
            decodeTimeStamp: .invalid
        )

        let dataByteSize = samples.count * MemoryLayout<Float>.size

        var blockBuffer: CMBlockBuffer?
        let blockStatus = CMBlockBufferCreateWithMemoryBlock(
            allocator: nil,
            memoryBlock: nil,
            blockLength: dataByteSize,
            blockAllocator: nil,
            customBlockSource: nil,
            offsetToData: 0,
            dataLength: dataByteSize,
            flags: 0,
            blockBufferOut: &blockBuffer
        )
        guard blockStatus == noErr, let block = blockBuffer else { return nil }

        let replaceStatus = samples.withUnsafeBytes { bufferPointer in
            CMBlockBufferReplaceDataBytes(
                with: bufferPointer.baseAddress!,
                blockBuffer: block,
                offsetIntoDestination: 0,
                dataLength: dataByteSize
            )
        }
        guard replaceStatus == noErr else { return nil }

        var sampleBuffer: CMSampleBuffer?
        let sampleStatus = CMAudioSampleBufferCreateReadyWithPacketDescriptions(
            allocator: nil,
            dataBuffer: block,
            formatDescription: format,
            sampleCount: frameCount,
            presentationTimeStamp: timing.presentationTimeStamp,
            packetDescriptions: nil,
            sampleBufferOut: &sampleBuffer
        )
        guard sampleStatus == noErr else { return nil }

        return sampleBuffer
    }
}

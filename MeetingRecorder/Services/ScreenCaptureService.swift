import Foundation
import ScreenCaptureKit
import CoreMedia
import CoreGraphics
import AVFoundation
import OSLog

/// 画面キャプチャサービス
///
/// macOS 15+の`SCStream.captureMicrophone`を使用し、単一のSCStreamから
/// マイク、システムオーディオ、画面映像をキャプチャします。
final class ScreenCaptureService: NSObject, @unchecked Sendable {
    private var stream: SCStream?
    private var isRunning = false
    var selectedMicrophoneDeviceID: String?
    var selectedDisplayID: UInt32?
    var captureTargetType: CaptureTargetType = .display
    var selectedWindowID: UInt32?

    /// マイク音声を受信した際のコールバック
    var onMicrophoneAudio: (@Sendable (CMSampleBuffer) -> Void)?
    /// システムオーディオを受信した際のコールバック
    var onSystemAudio: (@Sendable (CMSampleBuffer) -> Void)?
    /// 映像フレームを受信した際のコールバック
    var onVideoFrame: (@Sendable (CMSampleBuffer) -> Void)?

    /// 画面キャプチャを開始する
    ///
    /// 選択されたディスプレイまたはウィンドウをキャプチャし、
    /// 音声と映像のストリームを開始します。
    func startCapture(
        captureMicrophone: Bool = true,
        captureVideo: Bool = false,
        videoWidth: Int = 2,
        videoHeight: Int = 2,
        videoFrameRate: Int = 1
    ) async throws {
        let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: false)

        let filter: SCContentFilter
        switch captureTargetType {
        case .display:
            let display: SCDisplay
            if let selectedID = selectedDisplayID,
               let found = content.displays.first(where: { $0.displayID == selectedID }) {
                display = found
            } else {
                guard let fallback = content.displays.first(where: { CGDisplayIsMain($0.displayID) != 0 })
                        ?? content.displays.first else {
                    throw RecordingError.screenCaptureSetupFailed("ディスプレイが見つかりません")
                }
                display = fallback
            }
            filter = SCContentFilter(display: display, excludingApplications: [], exceptingWindows: [])

        case .window:
            guard let windowID = selectedWindowID,
                  let window = content.windows.first(where: { $0.windowID == windowID }) else {
                throw RecordingError.screenCaptureSetupFailed("選択されたウィンドウが見つかりません")
            }
            filter = SCContentFilter(desktopIndependentWindow: window)
        }
        let config = SCStreamConfiguration()

        // Video configuration
        if captureVideo {
            config.width = videoWidth
            config.height = videoHeight
            config.minimumFrameInterval = CMTime(value: 1, timescale: CMTimeScale(videoFrameRate))
            config.showsCursor = true
            config.pixelFormat = kCVPixelFormatType_32BGRA
        } else {
            config.width = 2
            config.height = 2
            config.minimumFrameInterval = CMTime(value: 1, timescale: 1)
            config.showsCursor = false
        }

        // System audio configuration
        config.capturesAudio = true
        config.sampleRate = 48000
        config.channelCount = 2
        config.excludesCurrentProcessAudio = true

        // Microphone configuration
        config.captureMicrophone = captureMicrophone
        if captureMicrophone {
            config.microphoneCaptureDeviceID = selectedMicrophoneDeviceID ?? AVCaptureDevice.default(for: .audio)?.uniqueID
        }

        let stream = SCStream(filter: filter, configuration: config, delegate: self)
        try stream.addStreamOutput(self, type: .audio, sampleHandlerQueue: .global(qos: .userInteractive))
        if captureMicrophone {
            try stream.addStreamOutput(self, type: .microphone, sampleHandlerQueue: .global(qos: .userInteractive))
        }
        if captureVideo {
            try stream.addStreamOutput(self, type: .screen, sampleHandlerQueue: .global(qos: .userInteractive))
        }

        try await stream.startCapture()
        self.stream = stream
        self.isRunning = true

        AppLogger.audio.info("Screen capture started, microphone: \(captureMicrophone), video: \(captureVideo)")
    }

    func stopCapture() async {
        guard let stream, isRunning else { return }
        do {
            try await stream.stopCapture()
        } catch {
            AppLogger.audio.error("Failed to stop capture: \(error.localizedDescription)")
        }
        self.stream = nil
        self.isRunning = false
        AppLogger.audio.info("Screen capture stopped")
    }
}

extension ScreenCaptureService: SCStreamOutput {
    nonisolated func stream(_ stream: SCStream, didOutputSampleBuffer sampleBuffer: CMSampleBuffer, of type: SCStreamOutputType) {
        guard sampleBuffer.isValid else { return }

        switch type {
        case .audio:
            onSystemAudio?(sampleBuffer)
        case .microphone:
            onMicrophoneAudio?(sampleBuffer)
        case .screen:
            onVideoFrame?(sampleBuffer)
        default:
            break
        }
    }
}

extension ScreenCaptureService: SCStreamDelegate {
    nonisolated func stream(_ stream: SCStream, didStopWithError error: Error) {
        AppLogger.audio.error("Stream stopped with error: \(error.localizedDescription)")
    }
}

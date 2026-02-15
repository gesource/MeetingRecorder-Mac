import Foundation
import SwiftUI
import OSLog
import ScreenCaptureKit
import CoreGraphics
import CoreMedia
import CoreVideo

/// 録音・録画機能を統合管理するViewModelクラス
///
/// MVVM + Repositoryパターンの中核として、すべてのサービス層を統合し、
/// UIとビジネスロジックを橋渡しします。`@Observable`によりSwiftUIとの
/// 双方向バインディングを実現し、`@MainActor`でメインスレッドでの実行を保証します。
@Observable
@MainActor
final class RecordingViewModel {
    // MARK: - State
    /// 現在の録音・録画状態
    var recordingState: RecordingState = .idle
    /// 経過時間（秒）
    var elapsedTime: TimeInterval = 0
    /// フォーマットされた経過時間（HH:MM:SS）
    var formattedTime: String = "00:00:00"
    /// ファイルサイズの表示文字列
    var fileSize: String = "0 MB"
    /// マイクの音声レベル
    var micLevel: AudioLevelInfo = .silence
    /// システムオーディオの音声レベル
    var sysLevel: AudioLevelInfo = .silence
    /// エラーメッセージ
    var errorMessage: String?
    /// エラー表示フラグ
    var showError: Bool = false
    /// 保存先ディレクトリURL
    var saveDirectoryURL: URL?
    /// 最後に保存したファイルのURL
    var lastSavedFileURL: URL?
    /// カウントダウンの残り秒数
    var countdownRemaining: Int = 0
    /// 録音時間警告を表示済みかどうか
    var durationWarningShown: Bool = false

    // MARK: - Services
    /// マイク音声処理サービス
    let microphoneService = MicrophoneService()
    /// システムオーディオ処理サービス
    let systemAudioService = SystemAudioService()
    /// 画面キャプチャサービス
    private let screenCaptureService = ScreenCaptureService()
    /// 音声ミキシングサービス（actor）
    private let audioMixer = AudioMixerService()
    /// WAVファイル書き込みサービス（actor）
    private let fileWriter = FileWriterService()
    /// MP4ファイル書き込みサービス（actor）
    private let videoWriter = VideoWriterService()
    /// システム権限管理サービス
    private let permissionService = PermissionService()
    /// 設定リポジトリ
    let settings = SettingsRepository()
    /// オーディオデバイス管理サービス
    let audioDeviceService = AudioDeviceService()
    /// ディスプレイデバイス管理サービス
    let displayDeviceService = DisplayDeviceService()
    /// ウィンドウリスト管理サービス
    let windowListService = WindowListService()
    /// 通知サービス
    private let notificationService: any NotificationServiceProtocol
    /// ホットキーサービス
    let hotkeyService = HotkeyService()

    private var timer: Timer?
    private var recordingSession: RecordingSession?
    private var countdownTask: Task<Void, Never>?

    /// 現在選択されているマイクデバイス
    var selectedMicrophone: AudioDevice? {
        audioDeviceService.availableDevices.first { $0.id == settings.selectedMicrophoneID }
            ?? audioDeviceService.availableDevices.first { $0.isDefault }
    }

    /// 現在選択されているディスプレイデバイス
    var selectedDisplay: DisplayDevice? {
        displayDeviceService.availableDisplays.first { $0.id == settings.selectedDisplayID }
            ?? displayDeviceService.availableDisplays.first { $0.isMain }
    }

    /// 現在選択されているウィンドウ
    var selectedWindow: WindowInfo? {
        windowListService.availableWindows.first { $0.id == settings.selectedWindowID }
    }

    init(notificationService: any NotificationServiceProtocol = NotificationService()) {
        self.notificationService = notificationService
        saveDirectoryURL = settings.loadSaveDirectory()
        microphoneService.volume = settings.microphoneVolume
        microphoneService.isMuted = settings.microphoneMuted
        systemAudioService.volume = settings.systemAudioVolume
        systemAudioService.isMuted = settings.systemAudioMuted
        screenCaptureService.selectedMicrophoneDeviceID = settings.selectedMicrophoneID
        screenCaptureService.selectedDisplayID = settings.selectedDisplayID
        screenCaptureService.captureTargetType = settings.captureTargetType
        screenCaptureService.selectedWindowID = settings.selectedWindowID

        notificationService.setup()
        Task { await notificationService.requestPermission() }

        setupHotkeys()

        NotificationCenter.default.addObserver(
            forName: .hotkeySettingChanged,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.setupHotkeys()
        }
    }

    /// ホットキーを設定する
    func setupHotkeys() {
        if settings.hotkeyEnabled {
            hotkeyService.restart(
                onToggleRecording: { [weak self] in
                    guard let self else { return }
                    Task { @MainActor in await self.toggleRecording() }
                },
                onTogglePause: { [weak self] in
                    guard let self else { return }
                    Task { @MainActor in await self.togglePause() }
                }
            )
        } else {
            hotkeyService.stop()
        }
    }

    // MARK: - Recording Control

    /// 録音・録画の開始/停止をトグルする
    func toggleRecording() async {
        switch recordingState {
        case .idle:
            if settings.countdownSeconds > 0 {
                startCountdown()
            } else {
                await startRecording()
            }
        case .countingDown:
            cancelCountdown()
        case .recording, .paused:
            await stopRecording()
        }
    }

    // MARK: - Countdown

    /// カウントダウンを開始する
    private func startCountdown() {
        countdownRemaining = settings.countdownSeconds
        recordingState = .countingDown
        countdownTask = Task {
            while countdownRemaining > 0 {
                try? await Task.sleep(for: .seconds(1))
                guard !Task.isCancelled else { return }
                countdownRemaining -= 1
            }
            guard !Task.isCancelled else { return }
            await startRecording()
        }
    }

    /// カウントダウンをキャンセルする
    func cancelCountdown() {
        countdownTask?.cancel()
        countdownTask = nil
        countdownRemaining = 0
        recordingState = .idle
    }

    /// 録音の一時停止/再開をトグルする
    func togglePause() async {
        switch recordingState {
        case .recording:
            await audioMixer.pause()
            recordingSession?.pause()
            recordingState = .paused
            AppLogger.audio.info("Recording paused")
        case .paused:
            await audioMixer.resume()
            recordingSession?.resume()
            recordingState = .recording
            AppLogger.audio.info("Recording resumed")
        case .idle, .countingDown:
            break
        }
    }

    /// 録音・録画を開始する
    ///
    /// 権限チェック、ディスク容量確認、ファイル作成、各種サービスの初期化を行い、
    /// 録音・録画を開始します。
    func startRecording() async {
        guard recordingState == .idle || recordingState == .countingDown else { return }
        countdownTask = nil

        let micEnabled = settings.microphoneEnabled
        let videoEnabled = settings.screenRecordingEnabled

        // Sync capture target before capture
        screenCaptureService.captureTargetType = settings.captureTargetType
        screenCaptureService.selectedDisplayID = settings.selectedDisplayID
        screenCaptureService.selectedWindowID = settings.selectedWindowID

        // Permission check
        if micEnabled {
            let micPermission = await permissionService.requestMicrophonePermission()
            guard micPermission else {
                showErrorMessage(RecordingError.permissionDenied(.microphone).localizedDescription)
                return
            }
        }

        let screenPermission = await permissionService.checkScreenCapturePermission()
        guard screenPermission else {
            showErrorMessage(RecordingError.permissionDenied(.screenCapture).localizedDescription)
            return
        }

        // Save directory check
        guard let saveDir = saveDirectoryURL else {
            showErrorMessage("保存先フォルダを選択してください")
            return
        }

        // Disk space check
        guard FileManagerService.hasSufficientDiskSpace(at: saveDir) else {
            let availableMB = FileManagerService.availableDiskSpaceMB(at: saveDir)
            showErrorMessage(RecordingError.diskSpaceInsufficient(availableMB: availableMB).localizedDescription)
            return
        }

        // Create files
        let baseName = FileManagerService.generateBaseName()
        let accessGranted = saveDir.startAccessingSecurityScopedResource()

        let wavFileURL = saveDir.appendingPathComponent(baseName + ".wav")
        let bitDepth = settings.bitDepth

        // Video setup
        var videoFileURL: URL?
        var videoWidth = 0
        var videoHeight = 0
        var videoFrameRate = 30

        if videoEnabled {
            // Get capture target size for resolution calculation
            let displaySize = await getCaptureSize()
            let resolution = settings.videoResolution
            let dims = resolution.dimensions(for: displaySize)
            videoWidth = dims.width
            videoHeight = dims.height
            videoFrameRate = settings.videoFrameRate.rawValue
            let videoBitrate = settings.videoBitrate.rawValue

            let mp4URL = saveDir.appendingPathComponent(baseName + ".mp4")
            videoFileURL = mp4URL

            do {
                try await videoWriter.createFile(
                    at: mp4URL,
                    width: videoWidth,
                    height: videoHeight,
                    frameRate: videoFrameRate,
                    bitrate: videoBitrate
                )
            } catch {
                if accessGranted {
                    saveDir.stopAccessingSecurityScopedResource()
                }
                showErrorMessage("ビデオファイル作成に失敗しました: \(error.localizedDescription)")
                AppLogger.video.error("Failed to create video file: \(error.localizedDescription)")
                return
            }
        }

        do {
            try await fileWriter.createFile(
                at: wavFileURL,
                sampleRate: 48000,
                channelCount: 2,
                bitDepth: UInt16(bitDepth.rawValue)
            )

            await audioMixer.start(
                fileWriter: fileWriter,
                bitDepth: bitDepth,
                microphoneEnabled: micEnabled,
                videoWriter: videoEnabled ? videoWriter : nil
            )

            // Setup audio callbacks
            if micEnabled {
                screenCaptureService.onMicrophoneAudio = { [weak self] sampleBuffer in
                    guard let self else { return }
                    if let samples = self.microphoneService.processSampleBuffer(sampleBuffer) {
                        Task { await self.audioMixer.receiveMicrophoneAudio(samples) }
                    }
                }
            }

            screenCaptureService.onSystemAudio = { [weak self] sampleBuffer in
                guard let self else { return }
                if let samples = self.systemAudioService.processSampleBuffer(sampleBuffer) {
                    Task { await self.audioMixer.receiveSystemAudio(samples) }
                }
            }

            // Setup video callback
            if videoEnabled {
                let writer = self.videoWriter
                screenCaptureService.onVideoFrame = { sampleBuffer in
                    guard let sourceBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
                    let pts = CMSampleBufferGetPresentationTimeStamp(sampleBuffer)
                    guard let copy = Self.copyPixelBuffer(sourceBuffer) else { return }
                    Task { await writer.writeVideoFrame(copy, presentationTime: pts) }
                }
            }

            try await screenCaptureService.startCapture(
                captureMicrophone: micEnabled,
                captureVideo: videoEnabled,
                videoWidth: videoWidth,
                videoHeight: videoHeight,
                videoFrameRate: videoFrameRate
            )

            recordingSession = RecordingSession(
                startTime: Date(),
                fileURL: wavFileURL,
                videoFileURL: videoFileURL,
                sampleRate: 48000,
                channelCount: 2,
                bitDepth: bitDepth
            )

            recordingState = .recording
            startTimer()
            notificationService.notifyRecordingStarted()

            AppLogger.audio.info("Recording started: \(baseName)")

        } catch {
            if accessGranted {
                saveDir.stopAccessingSecurityScopedResource()
            }
            showErrorMessage("録音開始に失敗しました: \(error.localizedDescription)")
            AppLogger.audio.error("Failed to start recording: \(error.localizedDescription)")
        }
    }

    func stopRecording() async {
        if recordingState == .countingDown {
            cancelCountdown()
            return
        }
        guard recordingState != .idle else { return }

        stopTimer()

        await screenCaptureService.stopCapture()
        screenCaptureService.onVideoFrame = nil

        // Give in-flight video frame Tasks time to reach the actor
        try? await Task.sleep(for: .milliseconds(100))

        await audioMixer.stop()

        do {
            try await fileWriter.finalize()
        } catch {
            AppLogger.audio.error("Failed to finalize WAV file: \(error.localizedDescription)")
        }

        if recordingSession?.videoFileURL != nil {
            do {
                try await videoWriter.finalize()
            } catch {
                AppLogger.video.error("Failed to finalize MP4 file: \(error.localizedDescription)")
            }
        }

        lastSavedFileURL = recordingSession?.fileURL

        if let session = recordingSession {
            notificationService.notifyRecordingStopped(
                fileName: session.fileURL.lastPathComponent,
                fileURL: session.fileURL
            )
        }

        if let saveDir = saveDirectoryURL {
            saveDir.stopAccessingSecurityScopedResource()
        }

        recordingState = .idle
        recordingSession = nil

        AppLogger.audio.info("Recording stopped")
    }

    // MARK: - Timer

    private func startTimer() {
        elapsedTime = 0
        durationWarningShown = false
        timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self, let session = self.recordingSession else { return }
                self.elapsedTime = session.duration
                self.formattedTime = RecordingSession.formatDuration(self.elapsedTime)

                // Update levels
                self.micLevel = self.microphoneService.audioLevel
                self.sysLevel = self.systemAudioService.audioLevel

                // Update file size
                let bytes = await self.fileWriter.totalBytesWritten
                self.fileSize = FileManagerService.formatFileSize(bytes)

                // Check max duration
                self.checkMaxDuration()
            }
        }
    }

    private func checkMaxDuration() {
        let maxMinutes = settings.maxRecordingDuration
        guard maxMinutes > 0, recordingState == .recording else { return }

        let maxSeconds = Double(maxMinutes) * 60.0
        let remaining = maxSeconds - elapsedTime

        // 残り5分で警告（1回のみ）
        if remaining <= 300 && remaining > 0 && !durationWarningShown {
            durationWarningShown = true
            notificationService.notifyError(message: "録音時間の上限まで残り5分です")
        }

        // 上限到達で自動停止
        if remaining <= 0 {
            Task { await stopRecording() }
            notificationService.notifyError(message: "録音時間の上限（\(maxMinutes)分）に達したため録音を停止しました")
        }
    }

    var remainingTimeText: String? {
        let maxMinutes = settings.maxRecordingDuration
        guard maxMinutes > 0, recordingState == .recording else { return nil }
        let maxSeconds = Double(maxMinutes) * 60.0
        let remaining = max(0, maxSeconds - elapsedTime)
        return "残り " + RecordingSession.formatDuration(remaining)
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }

    // MARK: - Capture Size

    private func getCaptureSize() async -> CGSize {
        switch settings.captureTargetType {
        case .window:
            if let window = selectedWindow {
                return CGSize(width: window.width, height: window.height)
            }
            return CGSize(width: 1920, height: 1080)

        case .display:
            do {
                let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: false)
                let display: SCDisplay?
                if let selectedID = settings.selectedDisplayID {
                    display = content.displays.first(where: { $0.displayID == selectedID })
                        ?? content.displays.first(where: { CGDisplayIsMain($0.displayID) != 0 })
                        ?? content.displays.first
                } else {
                    display = content.displays.first(where: { CGDisplayIsMain($0.displayID) != 0 })
                        ?? content.displays.first
                }
                if let display { return CGSize(width: display.width, height: display.height) }
            } catch {
                AppLogger.video.error("Failed to get display size: \(error.localizedDescription)")
            }
            return CGSize(width: 1920, height: 1080)
        }
    }

    // MARK: - Settings

    func selectSaveDirectory() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.prompt = "選択"
        panel.message = "録音ファイルの保存先を選択してください"

        if panel.runModal() == .OK, let url = panel.url {
            saveDirectoryURL = url
            settings.saveSaveDirectory(url)
        }
    }

    func openSaveDirectory() {
        guard let url = saveDirectoryURL else { return }
        let accessed = url.startAccessingSecurityScopedResource()
        defer {
            if accessed { url.stopAccessingSecurityScopedResource() }
        }
        FileManagerService.openInFinder(url: url)
    }

    func revealLastFile() {
        guard let url = lastSavedFileURL else { return }
        if let saveDir = saveDirectoryURL {
            let accessed = saveDir.startAccessingSecurityScopedResource()
            defer {
                if accessed { saveDir.stopAccessingSecurityScopedResource() }
            }
            FileManagerService.revealInFinder(fileURL: url)
        }
    }

    func updateMicrophoneVolume(_ value: Float) {
        microphoneService.volume = value
        settings.microphoneVolume = value
    }

    func updateSystemAudioVolume(_ value: Float) {
        systemAudioService.volume = value
        settings.systemAudioVolume = value
    }

    func toggleMicrophoneMute() {
        microphoneService.isMuted.toggle()
        settings.microphoneMuted = microphoneService.isMuted
    }

    func toggleSystemAudioMute() {
        systemAudioService.isMuted.toggle()
        settings.systemAudioMuted = systemAudioService.isMuted
    }

    func selectMicrophone(_ device: AudioDevice?) {
        settings.selectedMicrophoneID = device?.id
        screenCaptureService.selectedMicrophoneDeviceID = device?.id
    }

    func selectDisplay(_ device: DisplayDevice?) {
        settings.selectedDisplayID = device?.id
        screenCaptureService.selectedDisplayID = device?.id
    }

    func selectCaptureTargetType(_ type: CaptureTargetType) {
        settings.captureTargetType = type
        screenCaptureService.captureTargetType = type
        if type == .window {
            windowListService.refreshWindows()
        }
    }

    func selectWindow(_ window: WindowInfo?) {
        settings.selectedWindowID = window?.id
        screenCaptureService.selectedWindowID = window?.id
    }

    func updateBitDepth(_ depth: BitDepth) {
        settings.bitDepth = depth
    }

    // MARK: - Error

    private func showErrorMessage(_ message: String) {
        errorMessage = message
        showError = true
        notificationService.notifyError(message: message)
    }

    // MARK: - Pixel Buffer Copy

    nonisolated private static func copyPixelBuffer(_ source: CVPixelBuffer) -> CVPixelBuffer? {
        let width = CVPixelBufferGetWidth(source)
        let height = CVPixelBufferGetHeight(source)
        let format = CVPixelBufferGetPixelFormatType(source)

        var copy: CVPixelBuffer?
        let status = CVPixelBufferCreate(kCFAllocatorDefault, width, height, format, nil, &copy)
        guard status == kCVReturnSuccess, let dest = copy else { return nil }

        CVPixelBufferLockBaseAddress(source, .readOnly)
        CVPixelBufferLockBaseAddress(dest, [])
        defer {
            CVPixelBufferUnlockBaseAddress(source, .readOnly)
            CVPixelBufferUnlockBaseAddress(dest, [])
        }

        if CVPixelBufferIsPlanar(source) {
            for plane in 0..<CVPixelBufferGetPlaneCount(source) {
                guard let srcAddr = CVPixelBufferGetBaseAddressOfPlane(source, plane),
                      let dstAddr = CVPixelBufferGetBaseAddressOfPlane(dest, plane) else { continue }
                let srcStride = CVPixelBufferGetBytesPerRowOfPlane(source, plane)
                let dstStride = CVPixelBufferGetBytesPerRowOfPlane(dest, plane)
                let rowBytes = min(srcStride, dstStride)
                let planeHeight = CVPixelBufferGetHeightOfPlane(source, plane)
                for row in 0..<planeHeight {
                    memcpy(dstAddr + row * dstStride, srcAddr + row * srcStride, rowBytes)
                }
            }
        } else {
            guard let srcAddr = CVPixelBufferGetBaseAddress(source),
                  let dstAddr = CVPixelBufferGetBaseAddress(dest) else { return nil }
            let srcStride = CVPixelBufferGetBytesPerRow(source)
            let dstStride = CVPixelBufferGetBytesPerRow(dest)
            let rowBytes = min(srcStride, dstStride)
            for row in 0..<height {
                memcpy(dstAddr + row * dstStride, srcAddr + row * srcStride, rowBytes)
            }
        }

        return dest
    }
}

import Foundation
import OSLog

/// アプリケーション設定を永続化・管理するリポジトリクラス
///
/// UserDefaultsを使用して各種設定を保存し、`@Observable`により
/// SwiftUIビューとの双方向バインディングを実現します。
/// 保存先フォルダはSecurity-Scoped Bookmarkで管理されます。
@Observable
final class SettingsRepository {
    private let defaults = UserDefaults.standard

    /// UserDefaultsのキー定義
    private enum Keys {
        static let saveDirectoryBookmark = "saveDirectoryBookmark"
        static let microphoneVolume = "microphoneVolume"
        static let systemAudioVolume = "systemAudioVolume"
        static let microphoneMuted = "microphoneMuted"
        static let systemAudioMuted = "systemAudioMuted"
        static let bitDepth = "bitDepth"
        static let selectedMicrophoneID = "selectedMicrophoneID"
        static let fileNamePrefix = "fileNamePrefix"
        static let notificationsEnabled = "notificationsEnabled"

        static let countdownSeconds = "countdownSeconds"
        static let maxRecordingDuration = "maxRecordingDuration"
        static let diskSpaceWarningMB = "diskSpaceWarningMB"
        static let alwaysOnTop = "alwaysOnTop"
        static let hotkeyEnabled = "hotkeyEnabled"
        static let microphoneEnabled = "microphoneEnabled"
        static let screenRecordingEnabled = "screenRecordingEnabled"
        static let videoResolution = "videoResolution"
        static let videoFrameRate = "videoFrameRate"
        static let videoBitrate = "videoBitrate"
        static let selectedDisplayID = "selectedDisplayID"
        static let captureTargetType = "captureTargetType"
        static let selectedWindowID = "selectedWindowID"
    }

    /// マイク音量（0.0〜2.0）
    var microphoneVolume: Float {
        didSet { defaults.set(microphoneVolume, forKey: Keys.microphoneVolume) }
    }

    /// システムオーディオ音量（0.0〜2.0）
    var systemAudioVolume: Float {
        didSet { defaults.set(systemAudioVolume, forKey: Keys.systemAudioVolume) }
    }

    /// マイクがミュートされているか
    var microphoneMuted: Bool {
        didSet { defaults.set(microphoneMuted, forKey: Keys.microphoneMuted) }
    }

    /// システムオーディオがミュートされているか
    var systemAudioMuted: Bool {
        didSet { defaults.set(systemAudioMuted, forKey: Keys.systemAudioMuted) }
    }

    /// 音声のビット深度（16bitまたは24bit）
    var bitDepth: BitDepth {
        didSet { defaults.set(bitDepth.rawValue, forKey: Keys.bitDepth) }
    }

    /// 選択されているマイクのID
    var selectedMicrophoneID: String? {
        didSet { defaults.set(selectedMicrophoneID, forKey: Keys.selectedMicrophoneID) }
    }

    /// ファイル名のプレフィックス
    var fileNamePrefix: String {
        didSet { defaults.set(fileNamePrefix, forKey: Keys.fileNamePrefix) }
    }

    /// 通知が有効かどうか
    var notificationsEnabled: Bool {
        didSet { defaults.set(notificationsEnabled, forKey: Keys.notificationsEnabled) }
    }

    /// 録音開始前のカウントダウン秒数
    var countdownSeconds: Int {
        didSet { defaults.set(countdownSeconds, forKey: Keys.countdownSeconds) }
    }

    /// 最大録音時間（秒）。0の場合は無制限
    var maxRecordingDuration: Int {
        didSet { defaults.set(maxRecordingDuration, forKey: Keys.maxRecordingDuration) }
    }

    /// ディスク容量警告のしきい値（MB）
    var diskSpaceWarningMB: Int64 {
        didSet { defaults.set(diskSpaceWarningMB, forKey: Keys.diskSpaceWarningMB) }
    }

    /// ウィンドウを常に最前面に表示するか
    var alwaysOnTop: Bool {
        didSet { defaults.set(alwaysOnTop, forKey: Keys.alwaysOnTop) }
    }

    /// ホットキーが有効かどうか
    var hotkeyEnabled: Bool {
        didSet { defaults.set(hotkeyEnabled, forKey: Keys.hotkeyEnabled) }
    }

    /// マイク録音が有効かどうか
    var microphoneEnabled: Bool {
        didSet { defaults.set(microphoneEnabled, forKey: Keys.microphoneEnabled) }
    }

    /// 画面録画が有効かどうか
    var screenRecordingEnabled: Bool {
        didSet { defaults.set(screenRecordingEnabled, forKey: Keys.screenRecordingEnabled) }
    }

    /// 映像解像度
    var videoResolution: VideoResolution {
        didSet { defaults.set(videoResolution.rawValue, forKey: Keys.videoResolution) }
    }

    /// 映像フレームレート
    var videoFrameRate: VideoFrameRate {
        didSet { defaults.set(videoFrameRate.rawValue, forKey: Keys.videoFrameRate) }
    }

    /// 映像ビットレート
    var videoBitrate: VideoBitrate {
        didSet { defaults.set(videoBitrate.rawValue, forKey: Keys.videoBitrate) }
    }

    /// 選択されているディスプレイのID
    var selectedDisplayID: UInt32? {
        didSet {
            if let id = selectedDisplayID {
                defaults.set(Int(id), forKey: Keys.selectedDisplayID)
            } else {
                defaults.removeObject(forKey: Keys.selectedDisplayID)
            }
        }
    }

    /// キャプチャ対象タイプ（ディスプレイまたはウィンドウ）
    var captureTargetType: CaptureTargetType {
        didSet { defaults.set(captureTargetType.rawValue, forKey: Keys.captureTargetType) }
    }

    /// 選択されているウィンドウのID
    var selectedWindowID: UInt32? {
        didSet {
            if let id = selectedWindowID {
                defaults.set(Int(id), forKey: Keys.selectedWindowID)
            } else {
                defaults.removeObject(forKey: Keys.selectedWindowID)
            }
        }
    }

    init() {
        let hasLaunched = defaults.object(forKey: Keys.microphoneVolume) != nil

        self.microphoneVolume = hasLaunched ? defaults.float(forKey: Keys.microphoneVolume) : 1.0
        self.systemAudioVolume = hasLaunched ? defaults.float(forKey: Keys.systemAudioVolume) : 1.0
        self.microphoneMuted = defaults.bool(forKey: Keys.microphoneMuted)
        self.systemAudioMuted = defaults.bool(forKey: Keys.systemAudioMuted)

        let savedBitDepth = defaults.integer(forKey: Keys.bitDepth)
        self.bitDepth = BitDepth(rawValue: savedBitDepth) ?? .sixteen

        self.selectedMicrophoneID = defaults.string(forKey: Keys.selectedMicrophoneID)

        let savedPrefix = defaults.string(forKey: Keys.fileNamePrefix)
        self.fileNamePrefix = savedPrefix ?? "recording"

        let hasNotificationsKey = defaults.object(forKey: Keys.notificationsEnabled) != nil
        self.notificationsEnabled = hasNotificationsKey ? defaults.bool(forKey: Keys.notificationsEnabled) : true

        self.countdownSeconds = defaults.integer(forKey: Keys.countdownSeconds)
        self.maxRecordingDuration = defaults.integer(forKey: Keys.maxRecordingDuration)

        let savedDiskWarning = defaults.object(forKey: Keys.diskSpaceWarningMB) != nil
        self.diskSpaceWarningMB = savedDiskWarning ? Int64(defaults.integer(forKey: Keys.diskSpaceWarningMB)) : 1024

        self.alwaysOnTop = defaults.bool(forKey: Keys.alwaysOnTop)
        self.hotkeyEnabled = defaults.bool(forKey: Keys.hotkeyEnabled)

        let hasMicEnabledKey = defaults.object(forKey: Keys.microphoneEnabled) != nil
        self.microphoneEnabled = hasMicEnabledKey ? defaults.bool(forKey: Keys.microphoneEnabled) : true

        self.screenRecordingEnabled = defaults.bool(forKey: Keys.screenRecordingEnabled)

        let savedResolution = defaults.string(forKey: Keys.videoResolution)
        self.videoResolution = savedResolution.flatMap { VideoResolution(rawValue: $0) } ?? .hd1080

        let savedFrameRate = defaults.integer(forKey: Keys.videoFrameRate)
        self.videoFrameRate = VideoFrameRate(rawValue: savedFrameRate) ?? .fps30

        let savedBitrate = defaults.integer(forKey: Keys.videoBitrate)
        self.videoBitrate = VideoBitrate(rawValue: savedBitrate) ?? .medium

        if let saved = defaults.object(forKey: Keys.selectedDisplayID) as? Int, saved >= 0 {
            self.selectedDisplayID = UInt32(saved)
        } else {
            self.selectedDisplayID = nil
        }

        let savedTargetType = defaults.string(forKey: Keys.captureTargetType)
        self.captureTargetType = savedTargetType.flatMap { CaptureTargetType(rawValue: $0) } ?? .display

        if let savedWindowID = defaults.object(forKey: Keys.selectedWindowID) as? Int, savedWindowID >= 0 {
            self.selectedWindowID = UInt32(savedWindowID)
        } else {
            self.selectedWindowID = nil
        }
    }

    // MARK: - Security-Scoped Bookmark

    /// 保存先ディレクトリをSecurity-Scoped Bookmarkとして保存する
    /// - Parameter url: 保存先ディレクトリのURL
    func saveSaveDirectory(_ url: URL) {
        do {
            let bookmarkData = try url.bookmarkData(
                options: .withSecurityScope,
                includingResourceValuesForKeys: nil,
                relativeTo: nil
            )
            defaults.set(bookmarkData, forKey: Keys.saveDirectoryBookmark)
        } catch {
            AppLogger.file.error("Failed to save directory bookmark: \(error.localizedDescription)")
        }
    }

    /// 保存されたSecurity-Scoped Bookmarkから保存先ディレクトリを復元する
    /// - Returns: 復元されたディレクトリURL（失敗時はnil）
    func loadSaveDirectory() -> URL? {
        guard let bookmarkData = defaults.data(forKey: Keys.saveDirectoryBookmark) else {
            return nil
        }
        do {
            var isStale = false
            let url = try URL(
                resolvingBookmarkData: bookmarkData,
                options: .withSecurityScope,
                relativeTo: nil,
                bookmarkDataIsStale: &isStale
            )
            if isStale {
                saveSaveDirectory(url)
            }
            return url
        } catch {
            AppLogger.file.error("Failed to resolve directory bookmark: \(error.localizedDescription)")
            return nil
        }
    }
}

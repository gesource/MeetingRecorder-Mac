import OSLog

/// アプリケーション全体で使用するロガーを提供する列挙型
///
/// カテゴリ別にロガーを分けることで、ログのフィルタリングや分析を容易にします。
enum AppLogger {
    /// 音声処理関連のログ
    static let audio = Logger(subsystem: Bundle.main.bundleIdentifier ?? "MeetingRecorder", category: "Audio")
    /// ファイル操作関連のログ
    static let file = Logger(subsystem: Bundle.main.bundleIdentifier ?? "MeetingRecorder", category: "File")
    /// UI関連のログ
    static let ui = Logger(subsystem: Bundle.main.bundleIdentifier ?? "MeetingRecorder", category: "UI")
    /// 権限関連のログ
    static let permission = Logger(subsystem: Bundle.main.bundleIdentifier ?? "MeetingRecorder", category: "Permission")
    /// 通知関連のログ
    static let notification = Logger(subsystem: Bundle.main.bundleIdentifier ?? "MeetingRecorder", category: "Notification")
    /// 映像処理関連のログ
    static let video = Logger(subsystem: Bundle.main.bundleIdentifier ?? "MeetingRecorder", category: "Video")
}

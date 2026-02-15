import Foundation

/// 通知サービスのプロトコル
///
/// macOSのユーザー通知を管理します。
protocol NotificationServiceProtocol: Sendable {
    /// 通知サービスを初期化する
    func setup()
    /// 通知権限をリクエストする
    func requestPermission() async
    /// 録音開始の通知を送信する
    func notifyRecordingStarted()
    /// 録音停止の通知を送信する
    func notifyRecordingStopped(fileName: String, fileURL: URL)
    /// エラー通知を送信する
    func notifyError(message: String)
    /// ディスク容量警告の通知を送信する
    func notifyDiskSpaceWarning(availableMB: Int64)
}

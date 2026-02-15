import Foundation
import UserNotifications
import OSLog

final class NotificationService: NotificationServiceProtocol, @unchecked Sendable {
    static let recordingStoppedCategory = "RECORDING_STOPPED"
    static let recordingErrorCategory = "RECORDING_ERROR"
    static let revealInFinderAction = "REVEAL_IN_FINDER"
    static let openLogsAction = "OPEN_LOGS"

    func setup() {
        let revealAction = UNNotificationAction(
            identifier: Self.revealInFinderAction,
            title: "Finderで表示"
        )
        let stoppedCategory = UNNotificationCategory(
            identifier: Self.recordingStoppedCategory,
            actions: [revealAction],
            intentIdentifiers: []
        )

        let openLogsAction = UNNotificationAction(
            identifier: Self.openLogsAction,
            title: "ログを確認"
        )
        let errorCategory = UNNotificationCategory(
            identifier: Self.recordingErrorCategory,
            actions: [openLogsAction],
            intentIdentifiers: []
        )

        UNUserNotificationCenter.current().setNotificationCategories([stoppedCategory, errorCategory])
        AppLogger.notification.info("Notification categories registered")
    }

    func requestPermission() async {
        let center = UNUserNotificationCenter.current()

        // 現在の権限状態を確認
        let settings = await center.notificationSettings()
        AppLogger.notification.info("Current authorization status: \(settings.authorizationStatus.rawValue)")

        switch settings.authorizationStatus {
        case .notDetermined:
            do {
                let granted = try await center.requestAuthorization(options: [.alert, .sound])
                AppLogger.notification.info("Notification permission granted: \(granted)")
            } catch {
                AppLogger.notification.error("Failed to request notification permission: \(error.localizedDescription)")
            }
        case .denied:
            AppLogger.notification.warning("通知の権限が拒否されています。システム設定 > 通知 から有効にしてください。")
        case .authorized, .provisional, .ephemeral:
            AppLogger.notification.info("Notification permission already authorized")
        @unknown default:
            break
        }
    }

    func notifyRecordingStarted() {
        sendNotification(
            title: "録音を開始しました",
            body: "録音中です。アプリに戻って操作できます。",
            identifier: "recording-started-\(UUID().uuidString)"
        )
    }

    func notifyRecordingStopped(fileName: String, fileURL: URL) {
        let content = UNMutableNotificationContent()
        content.title = "録音を停止しました"
        content.body = "ファイル: \(fileName)"
        content.sound = .default
        content.categoryIdentifier = Self.recordingStoppedCategory
        content.userInfo = ["fileURL": fileURL.absoluteString]

        addRequest(content: content, identifier: "recording-stopped-\(UUID().uuidString)")
    }

    func notifyError(message: String) {
        let content = UNMutableNotificationContent()
        content.title = "録音エラー"
        content.body = message
        content.sound = .defaultCritical
        content.categoryIdentifier = Self.recordingErrorCategory

        addRequest(content: content, identifier: "recording-error-\(UUID().uuidString)")
    }

    func notifyDiskSpaceWarning(availableMB: Int64) {
        sendNotification(
            title: "ディスク容量警告",
            body: "残り容量が \(availableMB) MB です。録音を停止することを検討してください。",
            identifier: "disk-space-warning",
            criticalSound: true
        )
    }

    // MARK: - Private

    private func sendNotification(title: String, body: String, identifier: String, criticalSound: Bool = false) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = criticalSound ? .defaultCritical : .default
        addRequest(content: content, identifier: identifier)
    }

    private func addRequest(content: UNMutableNotificationContent, identifier: String) {
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request) { error in
            if let error {
                AppLogger.notification.error("通知の送信に失敗: \(error.localizedDescription)")
            } else {
                AppLogger.notification.debug("通知を送信: \(content.title)")
            }
        }
    }
}

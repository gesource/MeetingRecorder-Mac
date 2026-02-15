import AppKit
import UserNotifications
import OSLog

final class AppDelegate: NSObject, NSApplicationDelegate {
    var viewModel: RecordingViewModel?
    let menuBarManager = MenuBarManager()

    func applicationWillFinishLaunching(_ notification: Notification) {
        UNUserNotificationCenter.current().delegate = self
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        if let window = NSApplication.shared.windows.first {
            window.minSize = NSSize(width: 400, height: 520)
        }

        UNUserNotificationCenter.current().getNotificationSettings { settings in
            AppLogger.notification.info("Notification authorization: \(settings.authorizationStatus.rawValue), alert: \(settings.alertSetting.rawValue), sound: \(settings.soundSetting.rawValue)")
        }
    }

    func setupMenuBar() {
        guard let vm = viewModel else { return }
        menuBarManager.setup(viewModel: vm)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return false
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag {
            sender.windows.first?.makeKeyAndOrderFront(nil)
        }
        return true
    }
}

extension AppDelegate: UNUserNotificationCenterDelegate {
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        AppLogger.notification.info("willPresent called for: \(notification.request.content.title)")
        completionHandler([.banner, .sound, .list])
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let userInfo = response.notification.request.content.userInfo

        switch response.actionIdentifier {
        case NotificationService.revealInFinderAction:
            if let urlString = userInfo["fileURL"] as? String,
               let url = URL(string: urlString) {
                DispatchQueue.main.async {
                    NSApp.activate()
                    FileManagerService.revealInFinder(fileURL: url)
                }
            }
        case NotificationService.openLogsAction:
            DispatchQueue.main.async {
                NSApp.activate()
                if let logDir = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask).first?.appendingPathComponent("Logs") {
                    FileManagerService.openInFinder(url: logDir)
                }
            }
        case UNNotificationDefaultActionIdentifier:
            DispatchQueue.main.async {
                NSApp.activate()
            }
        default:
            break
        }

        completionHandler()
    }
}



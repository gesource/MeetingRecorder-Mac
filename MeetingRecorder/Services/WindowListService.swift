import Foundation
import ScreenCaptureKit
import OSLog

@Observable
final class WindowListService {
    private(set) var availableWindows: [WindowInfo] = []

    private static let minimumSize = 100

    func refreshWindows() {
        Task {
            do {
                let content = try await SCShareableContent.excludingDesktopWindows(true, onScreenWindowsOnly: true)
                let selfBundleID = Bundle.main.bundleIdentifier ?? ""

                let windows = content.windows.compactMap { window -> WindowInfo? in
                    guard let app = window.owningApplication else { return nil }
                    guard app.bundleIdentifier != selfBundleID else { return nil }
                    guard window.frame.width >= CGFloat(Self.minimumSize),
                          window.frame.height >= CGFloat(Self.minimumSize) else { return nil }
                    guard window.isOnScreen else { return nil }

                    return WindowInfo(
                        id: window.windowID,
                        title: window.title ?? "",
                        appName: app.applicationName,
                        appBundleID: app.bundleIdentifier,
                        width: Int(window.frame.width),
                        height: Int(window.frame.height),
                        isOnScreen: window.isOnScreen
                    )
                }

                await MainActor.run {
                    self.availableWindows = windows
                }
                AppLogger.video.info("Found \(windows.count) windows")
            } catch {
                AppLogger.video.error("Failed to refresh windows: \(error.localizedDescription)")
            }
        }
    }
}

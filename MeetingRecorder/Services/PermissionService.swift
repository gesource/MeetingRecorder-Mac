import AVFoundation
import ScreenCaptureKit
import OSLog

final class PermissionService: PermissionServiceProtocol {
    func requestMicrophonePermission() async -> Bool {
        let status = AVCaptureDevice.authorizationStatus(for: .audio)
        switch status {
        case .authorized:
            return true
        case .notDetermined:
            return await AVCaptureDevice.requestAccess(for: .audio)
        default:
            AppLogger.permission.warning("Microphone permission denied")
            return false
        }
    }

    func checkScreenCapturePermission() async -> Bool {
        do {
            // Attempting to get shareable content will trigger the permission dialog
            // if not yet authorized, or throw if denied
            _ = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: false)
            return true
        } catch {
            AppLogger.permission.warning("Screen capture permission check failed: \(error.localizedDescription)")
            return false
        }
    }
}

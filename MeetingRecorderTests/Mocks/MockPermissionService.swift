import Foundation
@testable import MeetingRecorder

final class MockPermissionService: PermissionServiceProtocol {
    var microphonePermissionResult = true
    var screenCapturePermissionResult = true

    func requestMicrophonePermission() async -> Bool {
        microphonePermissionResult
    }

    func checkScreenCapturePermission() async -> Bool {
        screenCapturePermissionResult
    }
}

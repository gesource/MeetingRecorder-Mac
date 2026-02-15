import Foundation
@testable import MeetingRecorder

final class MockNotificationService: NotificationServiceProtocol, @unchecked Sendable {
    var setupCalled = false
    var permissionRequested = false
    var recordingStartedNotified = false
    var recordingStoppedNotified = false
    var lastStoppedFileName: String?
    var lastStoppedFileURL: URL?
    var errorNotified = false
    var lastErrorMessage: String?
    var diskWarningNotified = false
    var lastDiskWarningMB: Int64?

    func setup() {
        setupCalled = true
    }

    func requestPermission() async {
        permissionRequested = true
    }

    func notifyRecordingStarted() {
        recordingStartedNotified = true
    }

    func notifyRecordingStopped(fileName: String, fileURL: URL) {
        recordingStoppedNotified = true
        lastStoppedFileName = fileName
        lastStoppedFileURL = fileURL
    }

    func notifyError(message: String) {
        errorNotified = true
        lastErrorMessage = message
    }

    func notifyDiskSpaceWarning(availableMB: Int64) {
        diskWarningNotified = true
        lastDiskWarningMB = availableMB
    }
}

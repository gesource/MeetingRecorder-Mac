import Testing
import Foundation
@testable import MeetingRecorder

struct RecordingViewModelTests {

    @Test @MainActor func initialState() {
        let vm = RecordingViewModel()
        #expect(vm.recordingState == .idle)
        #expect(vm.formattedTime == "00:00:00")
        #expect(vm.showError == false)
        #expect(vm.errorMessage == nil)
    }

    @Test func recordingStateBehavior() {
        let idle = RecordingState.idle
        #expect(idle.displayText == "待機中")
        #expect(!idle.isActive)

        let recording = RecordingState.recording
        #expect(recording.displayText == "録音中")
        #expect(recording.isActive)

        let paused = RecordingState.paused
        #expect(paused.displayText == "一時停止")
        #expect(paused.isActive)
    }

    @Test func durationFormatting() {
        #expect(RecordingSession.formatDuration(0) == "00:00:00")
        #expect(RecordingSession.formatDuration(59) == "00:00:59")
        #expect(RecordingSession.formatDuration(60) == "00:01:00")
        #expect(RecordingSession.formatDuration(3661) == "01:01:01")
    }

    @Test func bitDepthProperties() {
        let sixteen = BitDepth.sixteen
        #expect(sixteen.bytesPerSample == 2)
        #expect(sixteen.displayName == "16bit")

        let twentyFour = BitDepth.twentyFour
        #expect(twentyFour.bytesPerSample == 3)
        #expect(twentyFour.displayName == "24bit")
    }

    @Test @MainActor func volumeSettings() {
        let vm = RecordingViewModel()
        vm.updateMicrophoneVolume(0.5)
        #expect(vm.microphoneService.volume == 0.5)

        vm.updateSystemAudioVolume(0.75)
        #expect(vm.systemAudioService.volume == 0.75)
    }

    @Test @MainActor func muteToggle() {
        // Reset mute state via UserDefaults before test
        UserDefaults.standard.set(false, forKey: "microphoneMuted")
        UserDefaults.standard.set(false, forKey: "systemAudioMuted")

        let vm = RecordingViewModel()
        let initialMicMute = vm.microphoneService.isMuted

        vm.toggleMicrophoneMute()
        #expect(vm.microphoneService.isMuted == !initialMicMute)

        vm.toggleMicrophoneMute()
        #expect(vm.microphoneService.isMuted == initialMicMute)

        let initialSysMute = vm.systemAudioService.isMuted
        vm.toggleSystemAudioMute()
        #expect(vm.systemAudioService.isMuted == !initialSysMute)

        // Cleanup
        UserDefaults.standard.set(false, forKey: "microphoneMuted")
        UserDefaults.standard.set(false, forKey: "systemAudioMuted")
    }

    @Test func fileSizeFormatting() {
        let small = FileManagerService.formatFileSize(1024 * 1024)
        #expect(small.contains("MB") || small.contains("MB"))

        let large = FileManagerService.formatFileSize(1024 * 1024 * 1024 * 2)
        #expect(large.contains("GB"))
    }

    @Test func fileNameGeneration() {
        let name = FileManagerService.generateFileName()
        #expect(name.hasPrefix("recording_"))
        #expect(name.hasSuffix(".wav"))
    }

    @Test func recordingErrorMessages() {
        let micError = RecordingError.microphoneUnavailable
        #expect(micError.localizedDescription.contains("マイク"))

        let permError = RecordingError.permissionDenied(.microphone)
        #expect(permError.localizedDescription.contains("権限"))
        #expect(permError.recoverySuggestion != nil)

        let diskError = RecordingError.diskSpaceInsufficient(availableMB: 500)
        #expect(diskError.localizedDescription.contains("500"))
    }

    // MARK: - Pause/Resume Tests

    @Test func recordingSessionPause() throws {
        var session = RecordingSession(
            startTime: Date(),
            fileURL: URL(fileURLWithPath: "/tmp/test.wav"),
            videoFileURL: nil,
            sampleRate: 48000,
            channelCount: 2,
            bitDepth: .sixteen
        )

        #expect(session.lastPausedAt == nil)
        #expect(session.pausedDuration == 0)

        session.pause()
        #expect(session.lastPausedAt != nil)
    }

    @Test func recordingSessionResume() throws {
        var session = RecordingSession(
            startTime: Date().addingTimeInterval(-10),
            fileURL: URL(fileURLWithPath: "/tmp/test.wav"),
            videoFileURL: nil,
            sampleRate: 48000,
            channelCount: 2,
            bitDepth: .sixteen
        )

        session.pause()
        // Simulate a small pause
        Thread.sleep(forTimeInterval: 0.1)
        session.resume()

        #expect(session.lastPausedAt == nil)
        #expect(session.pausedDuration > 0)
    }

    @Test func recordingSessionDurationExcludesPause() throws {
        var session = RecordingSession(
            startTime: Date().addingTimeInterval(-5),
            fileURL: URL(fileURLWithPath: "/tmp/test.wav"),
            videoFileURL: nil,
            sampleRate: 48000,
            channelCount: 2,
            bitDepth: .sixteen
        )

        let durationBeforePause = session.duration

        session.pause()
        Thread.sleep(forTimeInterval: 0.2)
        session.resume()

        // Duration should account for paused time
        let durationAfterResume = session.duration
        // The difference between durations should be small (not including the 0.2s pause)
        let drift = abs(durationAfterResume - durationBeforePause)
        #expect(drift < 0.15) // Allow small timing tolerance
    }

    @Test func fileNameGenerationWithPrefix() {
        let name = FileManagerService.generateFileName(prefix: "meeting")
        #expect(name.hasPrefix("meeting_"))
        #expect(name.hasSuffix(".wav"))
    }

    @Test @MainActor func notificationServiceSetupOnInit() {
        let mockNotification = MockNotificationService()
        let _ = RecordingViewModel(notificationService: mockNotification)
        #expect(mockNotification.setupCalled)
    }

    // MARK: - Countdown Tests

    @Test func countingDownState() {
        let state = RecordingState.countingDown
        #expect(state.displayText == "カウントダウン中")
        #expect(!state.isActive)
    }

    @Test @MainActor func countdownZeroStartsImmediately() {
        UserDefaults.standard.set(0, forKey: "countdownSeconds")
        let vm = RecordingViewModel()
        #expect(vm.countdownRemaining == 0)
        #expect(vm.recordingState == .idle)
        // Cleanup
        UserDefaults.standard.set(0, forKey: "countdownSeconds")
    }

    @Test @MainActor func cancelCountdownResetsToIdle() {
        let vm = RecordingViewModel()
        // Simulate countdown state
        vm.countdownRemaining = 5
        vm.cancelCountdown()
        #expect(vm.countdownRemaining == 0)
        #expect(vm.recordingState == .idle)
    }

    // MARK: - Max Duration Tests

    @Test @MainActor func remainingTimeTextNilWhenUnlimited() {
        UserDefaults.standard.set(0, forKey: "maxRecordingDuration")
        let vm = RecordingViewModel()
        #expect(vm.remainingTimeText == nil)
        UserDefaults.standard.set(0, forKey: "maxRecordingDuration")
    }

    @Test @MainActor func remainingTimeTextNilWhenIdle() {
        UserDefaults.standard.set(60, forKey: "maxRecordingDuration")
        let vm = RecordingViewModel()
        // VM is idle, so remainingTimeText should be nil
        #expect(vm.remainingTimeText == nil)
        UserDefaults.standard.set(0, forKey: "maxRecordingDuration")
    }
}

import Testing
import Foundation
@testable import MeetingRecorder

struct SettingsRepositoryTests {

    @Test @MainActor func defaultValues() {
        // Clear relevant UserDefaults keys for a clean test
        let defaults = UserDefaults.standard
        let keys = ["microphoneVolume", "systemAudioVolume", "microphoneMuted", "systemAudioMuted", "bitDepth"]
        for key in keys {
            defaults.removeObject(forKey: key)
        }

        let repo = SettingsRepository()
        // After clearing, first launch defaults
        #expect(repo.microphoneVolume == 1.0)
        #expect(repo.systemAudioVolume == 1.0)
        #expect(repo.microphoneMuted == false)
        #expect(repo.systemAudioMuted == false)
        #expect(repo.bitDepth == .sixteen)
    }

    @Test @MainActor func persistVolume() {
        let repo = SettingsRepository()
        repo.microphoneVolume = 0.42
        repo.systemAudioVolume = 0.73

        let repo2 = SettingsRepository()
        #expect(abs(repo2.microphoneVolume - 0.42) < 0.01)
        #expect(abs(repo2.systemAudioVolume - 0.73) < 0.01)
    }

    @Test @MainActor func persistBitDepth() {
        let repo = SettingsRepository()
        repo.bitDepth = .twentyFour

        let repo2 = SettingsRepository()
        #expect(repo2.bitDepth == .twentyFour)

        // Reset
        repo.bitDepth = .sixteen
    }

    @Test @MainActor func persistMuteState() {
        let repo = SettingsRepository()
        repo.microphoneMuted = true
        repo.systemAudioMuted = true

        let repo2 = SettingsRepository()
        #expect(repo2.microphoneMuted == true)
        #expect(repo2.systemAudioMuted == true)

        // Reset
        repo.microphoneMuted = false
        repo.systemAudioMuted = false
    }

    @Test @MainActor func defaultFileNamePrefix() {
        UserDefaults.standard.removeObject(forKey: "fileNamePrefix")
        let repo = SettingsRepository()
        #expect(repo.fileNamePrefix == "recording")
    }

    @Test @MainActor func persistFileNamePrefix() {
        let repo = SettingsRepository()
        repo.fileNamePrefix = "meeting"

        let repo2 = SettingsRepository()
        #expect(repo2.fileNamePrefix == "meeting")

        // Reset
        repo.fileNamePrefix = "recording"
    }

    @Test @MainActor func defaultNotificationsEnabled() {
        UserDefaults.standard.removeObject(forKey: "notificationsEnabled")
        let repo = SettingsRepository()
        #expect(repo.notificationsEnabled == true)
    }

    @Test @MainActor func persistNotificationsEnabled() {
        let repo = SettingsRepository()
        repo.notificationsEnabled = false

        let repo2 = SettingsRepository()
        #expect(repo2.notificationsEnabled == false)

        // Reset
        repo.notificationsEnabled = true
    }

    @Test @MainActor func defaultDiskSpaceWarningMB() {
        UserDefaults.standard.removeObject(forKey: "diskSpaceWarningMB")
        let repo = SettingsRepository()
        #expect(repo.diskSpaceWarningMB == 1024)
    }

    @Test @MainActor func persistDiskSpaceWarningMB() {
        let repo = SettingsRepository()
        repo.diskSpaceWarningMB = 2048

        let repo2 = SettingsRepository()
        #expect(repo2.diskSpaceWarningMB == 2048)

        // Reset
        repo.diskSpaceWarningMB = 1024
    }

    // MARK: - Always On Top

    @Test @MainActor func defaultAlwaysOnTop() {
        UserDefaults.standard.removeObject(forKey: "alwaysOnTop")
        let repo = SettingsRepository()
        #expect(repo.alwaysOnTop == false)
    }

    @Test @MainActor func persistAlwaysOnTop() {
        let repo = SettingsRepository()
        repo.alwaysOnTop = true

        let repo2 = SettingsRepository()
        #expect(repo2.alwaysOnTop == true)

        // Reset
        repo.alwaysOnTop = false
    }

    // MARK: - Hotkey Enabled

    @Test @MainActor func defaultHotkeyEnabled() {
        UserDefaults.standard.removeObject(forKey: "hotkeyEnabled")
        let repo = SettingsRepository()
        #expect(repo.hotkeyEnabled == false)
    }

    @Test @MainActor func persistHotkeyEnabled() {
        let repo = SettingsRepository()
        repo.hotkeyEnabled = true

        let repo2 = SettingsRepository()
        #expect(repo2.hotkeyEnabled == true)

        // Reset
        repo.hotkeyEnabled = false
    }

    // MARK: - Microphone Enabled

    @Test @MainActor func defaultMicrophoneEnabled() {
        UserDefaults.standard.removeObject(forKey: "microphoneEnabled")
        let repo = SettingsRepository()
        #expect(repo.microphoneEnabled == true)
    }

    @Test @MainActor func persistMicrophoneEnabled() {
        let repo = SettingsRepository()
        repo.microphoneEnabled = false

        let repo2 = SettingsRepository()
        #expect(repo2.microphoneEnabled == false)

        // Reset
        repo.microphoneEnabled = true
    }

    // MARK: - Selected Display ID

    @Test @MainActor func defaultSelectedDisplayID() {
        UserDefaults.standard.removeObject(forKey: "selectedDisplayID")
        let repo = SettingsRepository()
        #expect(repo.selectedDisplayID == nil)
    }

    @Test @MainActor func persistSelectedDisplayID() {
        UserDefaults.standard.removeObject(forKey: "selectedDisplayID")
        let repo = SettingsRepository()
        repo.selectedDisplayID = 12345

        let repo2 = SettingsRepository()
        #expect(repo2.selectedDisplayID == 12345)

        // Reset
        repo.selectedDisplayID = nil
    }

    @Test @MainActor func clearSelectedDisplayID() {
        let repo = SettingsRepository()
        repo.selectedDisplayID = 99999
        repo.selectedDisplayID = nil

        let repo2 = SettingsRepository()
        #expect(repo2.selectedDisplayID == nil)
    }
}

import AppKit
import OSLog

final class HotkeyService {
    private var localMonitor: Any?
    private var globalMonitor: Any?
    private var onToggleRecording: (() -> Void)?
    private var onTogglePause: (() -> Void)?

    func start(onToggleRecording: @escaping () -> Void, onTogglePause: @escaping () -> Void) {
        self.onToggleRecording = onToggleRecording
        self.onTogglePause = onTogglePause

        // Local monitor (app is active)
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            if self?.handleKeyEvent(event) == true {
                return nil // consume the event
            }
            return event
        }

        // Global monitor (app is inactive) — requires Accessibility permission
        if checkAccessibilityPermission() {
            globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
                _ = self?.handleKeyEvent(event)
            }
        }

        AppLogger.ui.info("HotkeyService started")
    }

    func stop() {
        if let local = localMonitor {
            NSEvent.removeMonitor(local)
            localMonitor = nil
        }
        if let global = globalMonitor {
            NSEvent.removeMonitor(global)
            globalMonitor = nil
        }
        onToggleRecording = nil
        onTogglePause = nil
        AppLogger.ui.info("HotkeyService stopped")
    }

    func restart(onToggleRecording: @escaping () -> Void, onTogglePause: @escaping () -> Void) {
        stop()
        start(onToggleRecording: onToggleRecording, onTogglePause: onTogglePause)
    }

    private func handleKeyEvent(_ event: NSEvent) -> Bool {
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        let requiredFlags: NSEvent.ModifierFlags = [.command, .shift]

        guard flags == requiredFlags else { return false }

        switch event.keyCode {
        case 15: // R key — ⌘⇧R toggle recording
            onToggleRecording?()
            return true
        case 35: // P key — ⌘⇧P toggle pause
            onTogglePause?()
            return true
        default:
            return false
        }
    }

    func checkAccessibilityPermission() -> Bool {
        AXIsProcessTrusted()
    }

    func requestAccessibilityPermission() {
        let options = [kAXTrustedCheckOptionPrompt.takeRetainedValue(): true] as CFDictionary
        AXIsProcessTrustedWithOptions(options)
    }

    deinit {
        // Safety: remove monitors if still active
        if let local = localMonitor {
            NSEvent.removeMonitor(local)
        }
        if let global = globalMonitor {
            NSEvent.removeMonitor(global)
        }
    }
}

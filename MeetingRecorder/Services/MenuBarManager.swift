import AppKit
import OSLog
import SwiftUI

@MainActor
final class MenuBarManager: NSObject, NSMenuDelegate {
    private var statusItem: NSStatusItem?
    private var viewModel: RecordingViewModel?
    private var blinkTimer: Timer?
    private var isIconVisible = true
    private var observationTask: Task<Void, Never>?
    var openSettingsHandler: (() -> Void)?

    func setup(viewModel: RecordingViewModel) {
        self.viewModel = viewModel

        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        self.statusItem = item

        if let button = item.button {
            button.image = NSImage(systemSymbolName: "mic.fill", accessibilityDescription: "MeetingRecorder")
            button.image?.isTemplate = true
        }

        let menu = buildMenu()
        item.menu = menu
        menu.delegate = self

        startObservation()
        AppLogger.ui.info("MenuBarManager setup complete")
    }

    func teardown() {
        observationTask?.cancel()
        observationTask = nil
        stopBlinkTimer()
        if let item = statusItem {
            NSStatusBar.system.removeStatusItem(item)
        }
        statusItem = nil
        viewModel = nil
        AppLogger.ui.info("MenuBarManager teardown")
    }

    // MARK: - Menu

    private func buildMenu() -> NSMenu {
        let menu = NSMenu()

        let startItem = NSMenuItem(title: "録画開始", action: #selector(startRecordingAction), keyEquivalent: "")
        startItem.target = self
        menu.addItem(startItem)

        let stopItem = NSMenuItem(title: "録画停止", action: #selector(stopRecordingAction), keyEquivalent: "")
        stopItem.target = self
        menu.addItem(stopItem)

        let pauseItem = NSMenuItem(title: "一時停止", action: #selector(togglePauseAction), keyEquivalent: "")
        pauseItem.target = self
        menu.addItem(pauseItem)

        menu.addItem(NSMenuItem.separator())

        let showWindowItem = NSMenuItem(title: "表示", action: #selector(showWindowAction), keyEquivalent: "")
        showWindowItem.target = self
        menu.addItem(showWindowItem)

        let openFolderItem = NSMenuItem(title: "保存先をFinderで開く", action: #selector(openSaveDirectoryAction), keyEquivalent: "")
        openFolderItem.target = self
        menu.addItem(openFolderItem)

        menu.addItem(NSMenuItem.separator())

        let settingsItem = NSMenuItem(title: "設定...", action: #selector(openSettingsAction), keyEquivalent: ",")
        settingsItem.target = self
        menu.addItem(settingsItem)

        menu.addItem(NSMenuItem.separator())

        let quitItem = NSMenuItem(title: "アプリ終了", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        menu.addItem(quitItem)

        return menu
    }

    nonisolated func menuWillOpen(_ menu: NSMenu) {
        Task { @MainActor in
            updateMenuItems(menu)
        }
    }

    private func updateMenuItems(_ menu: NSMenu) {
        guard let vm = viewModel else { return }

        // Update start item
        if let startItem = menu.items.first(where: { $0.action == #selector(startRecordingAction) }) {
            startItem.isEnabled = vm.recordingState == .idle
        }

        // Update stop item
        if let stopItem = menu.items.first(where: { $0.action == #selector(stopRecordingAction) }) {
            stopItem.isEnabled = vm.recordingState != .idle
        }

        // Update pause item
        if let pauseItem = menu.items.first(where: { $0.action == #selector(togglePauseAction) }) {
            pauseItem.title = vm.recordingState == .paused ? "再開" : "一時停止"
            pauseItem.isEnabled = vm.recordingState.isActive
        }
    }

    // MARK: - Actions

    @objc private func startRecordingAction() {
        guard let vm = viewModel else { return }
        Task { await vm.toggleRecording() }
    }

    @objc private func stopRecordingAction() {
        guard let vm = viewModel else { return }
        switch vm.recordingState {
        case .countingDown:
            vm.cancelCountdown()
        case .recording, .paused:
            Task { await vm.stopRecording() }
        case .idle:
            break
        }
    }

    @objc private func togglePauseAction() {
        guard let vm = viewModel else { return }
        Task { await vm.togglePause() }
    }

    @objc private func showWindowAction() {
        NSApp.activate()
        NSApp.windows.first { $0.title != "" }?.makeKeyAndOrderFront(nil)
    }

    @objc private func openSaveDirectoryAction() {
        viewModel?.openSaveDirectory()
    }

    @objc private func openSettingsAction() {
        NSApp.activate()
        if let handler = openSettingsHandler {
            handler()
        }
    }

    // MARK: - Icon Updates

    private func startObservation() {
        observationTask = Task { [weak self] in
            guard let self else { return }
            var lastState: RecordingState?
            while !Task.isCancelled {
                guard let vm = self.viewModel else { break }
                let currentState = vm.recordingState
                if currentState != lastState {
                    lastState = currentState
                    self.updateIcon(for: currentState)
                }
                try? await Task.sleep(for: .milliseconds(500))
            }
        }
    }

    private func updateIcon(for state: RecordingState) {
        guard let button = statusItem?.button else { return }

        stopBlinkTimer()
        isIconVisible = true

        switch state {
        case .idle:
            button.image = NSImage(systemSymbolName: "mic.fill", accessibilityDescription: "待機中")
            button.image?.isTemplate = true
            button.contentTintColor = nil
        case .countingDown:
            button.image = NSImage(systemSymbolName: "timer", accessibilityDescription: "カウントダウン中")
            button.image?.isTemplate = false
            button.contentTintColor = .orange
        case .recording:
            button.image = NSImage(systemSymbolName: "mic.fill", accessibilityDescription: "録音中")
            button.image?.isTemplate = false
            button.contentTintColor = .red
            startBlinkTimer()
        case .paused:
            button.image = NSImage(systemSymbolName: "pause.circle.fill", accessibilityDescription: "一時停止")
            button.image?.isTemplate = false
            button.contentTintColor = .yellow
        }
    }

    private func startBlinkTimer() {
        blinkTimer = Timer.scheduledTimer(withTimeInterval: 0.8, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self, let button = self.statusItem?.button else { return }
                self.isIconVisible.toggle()
                button.alphaValue = self.isIconVisible ? 1.0 : 0.3
            }
        }
    }

    private func stopBlinkTimer() {
        blinkTimer?.invalidate()
        blinkTimer = nil
        statusItem?.button?.alphaValue = 1.0
    }
}

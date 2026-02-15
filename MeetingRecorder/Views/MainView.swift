import SwiftUI
import AppKit

struct MainView: View {
    @State var viewModel: RecordingViewModel

    var body: some View {
        HStack(spacing: 0) {
            sidebarContent
                .frame(width: 240)
            Divider()
            detailContent
        }
        .frame(minWidth: 640, minHeight: 480)
        .background(
            WindowAccessor { window in
                window.level = viewModel.settings.alwaysOnTop ? .floating : .normal
            }
        )
        .alert("エラー", isPresented: $viewModel.showError) {
            Button("OK") {}
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }

    // MARK: - Sidebar

    private var sidebarContent: some View {
        VStack(spacing: 16) {
            // ステータス + 設定ギア
            HStack {
                StatusIndicatorView(state: viewModel.recordingState)
                Spacer()
                SettingsLink {
                    Image(systemName: "gearshape")
                }
                .buttonStyle(.borderless)
                .help("設定")
            }
            .padding(.horizontal)
            .padding(.top, 12)

            Spacer()

            // 録音ボタン + 一時停止
            HStack(spacing: 16) {
                RecordButton(state: viewModel.recordingState) {
                    Task { await viewModel.toggleRecording() }
                }
                if viewModel.recordingState.isActive {
                    PauseButton(isPaused: viewModel.recordingState == .paused) {
                        Task { await viewModel.togglePause() }
                    }
                    .transition(.scale.combined(with: .opacity))
                }
            }
            .animation(.easeInOut(duration: 0.2), value: viewModel.recordingState.isActive)

            // 経過時間 / カウントダウン
            if viewModel.recordingState == .countingDown {
                Text("\(viewModel.countdownRemaining)")
                    .font(.system(size: 56, weight: .bold, design: .monospaced))
                    .foregroundStyle(.orange)
            } else {
                Text(viewModel.formattedTime)
                    .font(.system(size: 40, weight: .light, design: .monospaced))
            }

            // ファイルサイズ + 残り時間
            VStack(spacing: 2) {
                Text(viewModel.fileSize)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                if let remaining = viewModel.remainingTimeText {
                    Text(remaining)
                        .font(.caption)
                        .foregroundStyle(
                            viewModel.elapsedTime >= Double(viewModel.settings.maxRecordingDuration) * 60.0 - 300
                                ? .red : .secondary
                        )
                }
            }

            // レベルメーター
            VStack(spacing: 8) {
                if viewModel.settings.microphoneEnabled {
                    LevelMeterView(level: viewModel.micLevel, label: "マイク", color: .blue)
                }
                LevelMeterView(level: viewModel.sysLevel, label: "システム", color: .green)
            }
            .padding(.horizontal)

            Spacer()
        }
    }

    // MARK: - Detail

    private var detailContent: some View {
        Form {
            Section("音量") {
                if viewModel.settings.microphoneEnabled {
                    VolumeControlView(
                        label: "マイク",
                        volume: Binding(
                            get: { viewModel.microphoneService.volume },
                            set: { viewModel.updateMicrophoneVolume($0) }
                        ),
                        isMuted: Binding(
                            get: { viewModel.microphoneService.isMuted },
                            set: { _ in viewModel.toggleMicrophoneMute() }
                        ),
                        onVolumeChange: { viewModel.updateMicrophoneVolume($0) },
                        onMuteToggle: { viewModel.toggleMicrophoneMute() }
                    )
                }
                VolumeControlView(
                    label: "システム",
                    volume: Binding(
                        get: { viewModel.systemAudioService.volume },
                        set: { viewModel.updateSystemAudioVolume($0) }
                    ),
                    isMuted: Binding(
                        get: { viewModel.systemAudioService.isMuted },
                        set: { _ in viewModel.toggleSystemAudioMute() }
                    ),
                    onVolumeChange: { viewModel.updateSystemAudioVolume($0) },
                    onMuteToggle: { viewModel.toggleSystemAudioMute() }
                )
            }

            Section("入力") {
                Toggle("画面録画", isOn: Binding(
                    get: { viewModel.settings.screenRecordingEnabled },
                    set: { viewModel.settings.screenRecordingEnabled = $0 }
                ))
                .disabled(viewModel.recordingState.isActive)

                if viewModel.settings.screenRecordingEnabled {
                    Picker("キャプチャ対象", selection: Binding(
                        get: { viewModel.settings.captureTargetType },
                        set: { viewModel.selectCaptureTargetType($0) }
                    )) {
                        ForEach(CaptureTargetType.allCases, id: \.self) { type in
                            Text(type.displayName).tag(type)
                        }
                    }
                    .pickerStyle(.segmented)
                    .disabled(viewModel.recordingState.isActive)

                    switch viewModel.settings.captureTargetType {
                    case .display:
                        Picker("ディスプレイ", selection: Binding(
                            get: { viewModel.selectedDisplay },
                            set: { viewModel.selectDisplay($0) }
                        )) {
                            ForEach(viewModel.displayDeviceService.availableDisplays) { display in
                                Text(display.displayName).tag(Optional(display))
                            }
                        }
                        .disabled(viewModel.recordingState.isActive)

                    case .window:
                        Picker("ウィンドウ", selection: Binding(
                            get: { viewModel.selectedWindow },
                            set: { viewModel.selectWindow($0) }
                        )) {
                            Text("選択してください").tag(Optional<WindowInfo>.none)
                            ForEach(viewModel.windowListService.availableWindows) { window in
                                Text(window.displayName).tag(Optional(window))
                            }
                        }
                        .disabled(viewModel.recordingState.isActive)

                        Button {
                            viewModel.windowListService.refreshWindows()
                        } label: {
                            Label("更新", systemImage: "arrow.clockwise")
                        }
                        .controlSize(.small)
                        .disabled(viewModel.recordingState.isActive)
                    }
                }

                Toggle("マイク録音", isOn: Binding(
                    get: { viewModel.settings.microphoneEnabled },
                    set: { viewModel.settings.microphoneEnabled = $0 }
                ))
                .disabled(viewModel.recordingState.isActive)

                Picker("マイクデバイス", selection: Binding(
                    get: { viewModel.selectedMicrophone },
                    set: { viewModel.selectMicrophone($0) }
                )) {
                    ForEach(viewModel.audioDeviceService.availableDevices) { device in
                        Text(device.name).tag(Optional(device))
                    }
                }
                .disabled(!viewModel.settings.microphoneEnabled || viewModel.recordingState.isActive)

                Picker("ビット深度", selection: Binding(
                    get: { viewModel.settings.bitDepth },
                    set: { viewModel.updateBitDepth($0) }
                )) {
                    ForEach(BitDepth.allCases, id: \.self) { depth in
                        Text(depth.displayName).tag(depth)
                    }
                }
                .pickerStyle(.segmented)
            }

            Section("ファイル") {
                LabeledContent("保存先") {
                    HStack {
                        if let url = viewModel.saveDirectoryURL {
                            Text(url.lastPathComponent)
                                .lineLimit(1)
                                .truncationMode(.middle)
                        } else {
                            Text("未選択")
                                .foregroundStyle(.secondary)
                        }
                        Button("変更") { viewModel.selectSaveDirectory() }
                            .controlSize(.small)
                        Button {
                            viewModel.openSaveDirectory()
                        } label: {
                            Image(systemName: "folder.badge.gearshape")
                        }
                        .controlSize(.small)
                        .help("Finderで保存先フォルダを開く")
                        .disabled(viewModel.saveDirectoryURL == nil)
                    }
                }

                if viewModel.lastSavedFileURL != nil {
                    LabeledContent("最後の録音") {
                        Button("Finderで表示") { viewModel.revealLastFile() }
                            .controlSize(.small)
                    }
                }
            }
        }
        .formStyle(.grouped)
    }
}

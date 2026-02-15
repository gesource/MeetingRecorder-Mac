import SwiftUI
import UserNotifications

struct GeneralSettingsTab: View {
    @State private var settings = SettingsRepository()
    @State private var notificationDenied = false

    var body: some View {
        Form {
            Section("保存先") {
                HStack {
                    if let url = settings.loadSaveDirectory() {
                        Text(url.path)
                            .lineLimit(1)
                            .truncationMode(.middle)
                    } else {
                        Text("未選択")
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button("変更...") {
                        selectSaveDirectory()
                    }
                }
            }

            Section("ファイル名") {
                TextField("プレフィックス", text: $settings.fileNamePrefix)
                    .textFieldStyle(.roundedBorder)
                Text("例: \(settings.fileNamePrefix)_20250101_120000.wav")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("ウィンドウ") {
                Toggle("ウィンドウを常に手前に表示", isOn: $settings.alwaysOnTop)
            }

            Section("通知") {
                Toggle("録音の開始/停止時に通知を表示", isOn: $settings.notificationsEnabled)

                if notificationDenied {
                    HStack {
                        Label("通知の権限が許可されていません", systemImage: "exclamationmark.triangle.fill")
                            .font(.caption)
                            .foregroundStyle(.orange)
                        Spacer()
                        Button("システム設定を開く") {
                            openNotificationSettings()
                        }
                        .controlSize(.small)
                    }
                }
            }
        }
        .formStyle(.grouped)
        .padding()
        .task {
            await checkNotificationStatus()
        }
    }

    private func checkNotificationStatus() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        notificationDenied = settings.authorizationStatus == .denied
    }

    private func openNotificationSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.notifications") {
            NSWorkspace.shared.open(url)
        }
    }

    private func selectSaveDirectory() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.prompt = "選択"
        panel.message = "録音ファイルの保存先を選択してください"

        if panel.runModal() == .OK, let url = panel.url {
            settings.saveSaveDirectory(url)
        }
    }
}

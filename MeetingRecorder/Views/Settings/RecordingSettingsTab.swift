import SwiftUI

struct RecordingSettingsTab: View {
    @State private var settings = SettingsRepository()

    var body: some View {
        Form {
            Section("カウントダウン") {
                Stepper("開始前カウントダウン: \(settings.countdownSeconds)秒", value: $settings.countdownSeconds, in: 0...10)
                Text("録音開始前にカウントダウンを表示します（0秒で無効）")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("録音時間上限") {
                Picker("最大録音時間", selection: $settings.maxRecordingDuration) {
                    Text("無制限").tag(0)
                    Text("30分").tag(30)
                    Text("1時間").tag(60)
                    Text("2時間").tag(120)
                    Text("3時間").tag(180)
                }
                Text("上限に達すると自動的に録音を停止します")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("ディスク容量") {
                HStack {
                    Text("警告しきい値")
                    Spacer()
                    TextField("MB", value: $settings.diskSpaceWarningMB, format: .number)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 100)
                    Text("MB")
                        .foregroundStyle(.secondary)
                }
                Text("残りディスク容量がこの値以下になると警告を表示します")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .padding()
    }
}

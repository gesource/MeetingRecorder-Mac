import SwiftUI

struct AdvancedSettingsTab: View {
    var body: some View {
        Form {
            Section("ログ") {
                Button("ログフォルダを開く") {
                    if let logDir = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask).first?.appendingPathComponent("Logs") {
                        FileManagerService.openInFinder(url: logDir)
                    }
                }
            }

            Section("自動リカバリ") {
                Toggle("クラッシュ時に録音ファイルを自動回復", isOn: .constant(false))
                    .disabled(true)
                Text("今後のアップデートで実装予定")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .padding()
    }
}

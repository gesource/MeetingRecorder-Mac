import SwiftUI

struct AudioSettingsTab: View {
    @State private var settings = SettingsRepository()
    @State private var audioDeviceService = AudioDeviceService()

    var body: some View {
        Form {
            Section("マイクデバイス") {
                Picker("マイク", selection: Binding(
                    get: { settings.selectedMicrophoneID },
                    set: { settings.selectedMicrophoneID = $0 }
                )) {
                    Text("デフォルト").tag(nil as String?)
                    ForEach(audioDeviceService.availableDevices) { device in
                        Text(device.name).tag(Optional(device.id))
                    }
                }
            }

            Section("出力設定") {
                HStack {
                    Text("サンプルレート")
                    Spacer()
                    Text("48,000 Hz")
                        .foregroundStyle(.secondary)
                }

                Picker("ビット深度", selection: $settings.bitDepth) {
                    ForEach(BitDepth.allCases, id: \.self) { depth in
                        Text(depth.displayName).tag(depth)
                    }
                }
                .pickerStyle(.segmented)
            }

            Section("ノイズ抑制") {
                Toggle("ノイズ抑制を有効にする", isOn: .constant(false))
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

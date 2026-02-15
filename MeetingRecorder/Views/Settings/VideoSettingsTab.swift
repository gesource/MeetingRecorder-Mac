import SwiftUI

struct VideoSettingsTab: View {
    @State private var settings = SettingsRepository()

    var body: some View {
        Form {
            Section("画面録画") {
                Toggle("画面録画を有効にする", isOn: $settings.screenRecordingEnabled)
                Text("録画対象のディスプレイまたはウィンドウはメイン画面で選択できます。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("映像品質") {
                Picker("解像度", selection: $settings.videoResolution) {
                    ForEach(VideoResolution.allCases, id: \.self) { resolution in
                        Text(resolution.displayName).tag(resolution)
                    }
                }

                Picker("フレームレート", selection: $settings.videoFrameRate) {
                    ForEach(VideoFrameRate.allCases, id: \.self) { fps in
                        Text(fps.displayName).tag(fps)
                    }
                }

                Picker("ビットレート", selection: $settings.videoBitrate) {
                    ForEach(VideoBitrate.allCases, id: \.self) { bitrate in
                        Text(bitrate.displayName).tag(bitrate)
                    }
                }
            }
            .disabled(!settings.screenRecordingEnabled)

            Section {
                Text("画面録画ON時、MP4（映像+音声）とWAV（音声のみ）が同時に出力されます。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .padding()
    }
}

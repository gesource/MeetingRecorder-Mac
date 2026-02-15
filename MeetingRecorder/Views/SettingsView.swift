import SwiftUI

struct SettingsView: View {
    var body: some View {
        TabView {
            GeneralSettingsTab()
                .tabItem {
                    Label("一般", systemImage: "gearshape")
                }

            AudioSettingsTab()
                .tabItem {
                    Label("オーディオ", systemImage: "waveform")
                }

            VideoSettingsTab()
                .tabItem {
                    Label("ビデオ", systemImage: "video")
                }

            RecordingSettingsTab()
                .tabItem {
                    Label("録音", systemImage: "record.circle")
                }

            ShortcutSettingsTab()
                .tabItem {
                    Label("ショートカット", systemImage: "command")
                }

            AdvancedSettingsTab()
                .tabItem {
                    Label("詳細", systemImage: "wrench.and.screwdriver")
                }
        }
        .frame(width: 520, height: 420)
    }
}

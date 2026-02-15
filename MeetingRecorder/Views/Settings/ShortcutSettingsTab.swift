import SwiftUI
import AppKit

struct ShortcutSettingsTab: View {
    @State private var settings = SettingsRepository()
    @State private var hasAccessibilityPermission = false

    var body: some View {
        Form {
            Section("ホットキー") {
                Toggle("ホットキーを有効にする", isOn: $settings.hotkeyEnabled)
                    .onChange(of: settings.hotkeyEnabled) { _, _ in
                        NotificationCenter.default.post(name: .hotkeySettingChanged, object: nil)
                    }
            }

            Section("キーボードショートカット") {
                shortcutRow(label: "録音開始/停止", shortcut: "⌘⇧R")
                shortcutRow(label: "一時停止/再開", shortcut: "⌘⇧P")
            }
            .opacity(settings.hotkeyEnabled ? 1.0 : 0.5)

            Section("アクセシビリティ権限") {
                HStack {
                    if hasAccessibilityPermission {
                        Label("アクセシビリティ権限が許可されています", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                            .font(.caption)
                    } else {
                        Label("グローバルショートカットにはアクセシビリティ権限が必要です", systemImage: "exclamationmark.triangle.fill")
                            .foregroundStyle(.orange)
                            .font(.caption)
                    }
                    Spacer()
                    if !hasAccessibilityPermission {
                        Button("権限を許可") {
                            requestAccessibility()
                        }
                        .controlSize(.small)
                    }
                }
                Text("権限がない場合、アプリがアクティブな時のみショートカットが有効です")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .padding()
        .onAppear {
            checkAccessibility()
        }
    }

    private func shortcutRow(label: String, shortcut: String) -> some View {
        HStack {
            Text(label)
            Spacer()
            Text(shortcut)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(.quaternary)
                .clipShape(RoundedRectangle(cornerRadius: 4))
        }
    }

    private func checkAccessibility() {
        hasAccessibilityPermission = AXIsProcessTrusted()
    }

    private func requestAccessibility() {
        let options = [kAXTrustedCheckOptionPrompt.takeRetainedValue(): true] as CFDictionary
        AXIsProcessTrustedWithOptions(options)
        // Check again after a short delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            checkAccessibility()
        }
    }
}

extension Notification.Name {
    static let hotkeySettingChanged = Notification.Name("hotkeySettingChanged")
}

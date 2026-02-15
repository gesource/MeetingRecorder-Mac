import SwiftUI

@main
struct MeetingRecorderApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @State private var viewModel = RecordingViewModel()
    @Environment(\.openSettings) private var openSettings

    var body: some Scene {
        Window("MeetingRecorder", id: "main") {
            MainView(viewModel: viewModel)
                .task {
                    appDelegate.viewModel = viewModel
                    appDelegate.menuBarManager.openSettingsHandler = { openSettings() }
                    appDelegate.setupMenuBar()
                }
        }
        .defaultSize(width: 700, height: 540)

        Settings {
            SettingsView()
        }
    }
}

import SwiftUI

struct PauseButton: View {
    let isPaused: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .fill(isPaused ? .green : .yellow)
                    .frame(width: 48, height: 48)

                Image(systemName: isPaused ? "play.fill" : "pause.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(.white)
            }
        }
        .buttonStyle(.plain)
        .help(isPaused ? "録音を再開" : "一時停止")
    }
}

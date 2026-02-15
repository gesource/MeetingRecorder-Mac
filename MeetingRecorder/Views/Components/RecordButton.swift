import SwiftUI

struct RecordButton: View {
    let state: RecordingState
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .fill(buttonColor)
                    .frame(width: 120, height: 120)
                    .shadow(color: buttonColor.opacity(0.4), radius: state == .recording ? 10 : 0)

                switch state {
                case .recording:
                    RoundedRectangle(cornerRadius: 6)
                        .fill(.white)
                        .frame(width: 36, height: 36)
                case .countingDown:
                    Image(systemName: "xmark")
                        .font(.system(size: 36, weight: .bold))
                        .foregroundStyle(.white)
                default:
                    Circle()
                        .fill(.white)
                        .frame(width: 44, height: 44)
                }
            }
        }
        .buttonStyle(.plain)
        .help(helpText)
    }

    private var buttonColor: Color {
        switch state {
        case .idle:
            return .red
        case .countingDown:
            return .orange
        case .recording:
            return .red
        case .paused:
            return .orange
        }
    }

    private var helpText: String {
        switch state {
        case .idle:
            return "録音を開始"
        case .countingDown:
            return "カウントダウンをキャンセル"
        case .recording, .paused:
            return "録音を停止"
        }
    }
}

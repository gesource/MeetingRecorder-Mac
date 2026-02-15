import SwiftUI

struct StatusIndicatorView: View {
    let state: RecordingState
    @State private var isBlinking = false

    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(indicatorColor)
                .frame(width: 10, height: 10)
                .opacity(shouldBlink ? (isBlinking ? 1.0 : 0.3) : 1.0)

            Text(state.displayText)
                .font(.subheadline)
                .foregroundStyle(textColor)
        }
        .onAppear {
            startBlinkingIfNeeded()
        }
        .onChange(of: state) { _, _ in
            startBlinkingIfNeeded()
        }
    }

    private var shouldBlink: Bool {
        state == .recording || state == .countingDown
    }

    private var indicatorColor: Color {
        switch state {
        case .idle:
            return .gray
        case .countingDown:
            return .orange
        case .recording:
            return .red
        case .paused:
            return .yellow
        }
    }

    private var textColor: Color {
        switch state {
        case .idle:
            return .secondary
        case .countingDown:
            return .orange
        case .recording:
            return .red
        case .paused:
            return .yellow
        }
    }

    private func startBlinkingIfNeeded() {
        if shouldBlink {
            withAnimation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true)) {
                isBlinking = true
            }
        } else {
            withAnimation(.default) {
                isBlinking = false
            }
        }
    }
}

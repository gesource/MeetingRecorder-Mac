import SwiftUI

struct VolumeControlView: View {
    let label: String
    @Binding var volume: Float
    @Binding var isMuted: Bool
    let onVolumeChange: (Float) -> Void
    let onMuteToggle: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            Button(action: onMuteToggle) {
                Image(systemName: isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                    .foregroundStyle(isMuted ? .red : .secondary)
                    .frame(width: 20)
            }
            .buttonStyle(.plain)
            .help(isMuted ? "ミュート解除" : "ミュート")

            Text(label)
                .font(.caption)
                .frame(width: 80, alignment: .leading)

            Slider(value: $volume, in: 0...1) { _ in
                onVolumeChange(volume)
            }

            Text("\(Int(volume * 100))%")
                .font(.caption)
                .monospacedDigit()
                .frame(width: 36, alignment: .trailing)
        }
    }
}

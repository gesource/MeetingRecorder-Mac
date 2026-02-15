import SwiftUI

struct LevelMeterView: View {
    let level: AudioLevelInfo
    let label: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(label)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Text(String(format: "%.0f dB", level.averagePower))
                    .font(.caption2)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }

            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(Color.gray.opacity(0.2))

                    RoundedRectangle(cornerRadius: 3)
                        .fill(meterColor)
                        .frame(width: geometry.size.width * CGFloat(level.normalizedAverage))
                        .animation(.linear(duration: 0.05), value: level.normalizedAverage)
                }
            }
            .frame(height: 8)
        }
    }

    private var meterColor: Color {
        if level.isClipping {
            return .red
        }
        return color
    }
}

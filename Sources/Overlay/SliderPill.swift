import PadModel
import SwiftUI

/// The level of a slider, or its name when it has no level.
struct SliderPill: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let slider: PadModel.Slider
    let level: Double?

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: slider.icon)
                .font(.system(size: 18, weight: .semibold))
                .frame(width: 28)
                .accessibilityLabel(slider.label)
            if let level {
                Capsule()
                    .fill(.primary.opacity(0.18))
                    .overlay(alignment: .leading) {
                        Capsule()
                            .fill(.primary)
                            .frame(width: 184 * level)
                    }
                    .frame(width: 184, height: 7)
                    .animation(reduceMotion ? nil : .linear(duration: 0.08), value: level)
                    .accessibilityHidden(true)
                Text(level * 100, format: .number.precision(.fractionLength(0)))
                    .font(.system(size: 16, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .frame(width: 30, alignment: .trailing)
            } else {
                Text(slider.label)
                    .font(.system(size: 17, weight: .semibold))
                    .lineLimit(1)
            }
        }
        .padding(.horizontal, 18)
        .frame(height: 50)
        .modifier(IndicatorSurface(cornerRadius: 25))
    }
}

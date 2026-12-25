import PadModel
import PadViews
import SwiftUI

/// The pill for the part of the pad under the finger.
struct SmallIndicator: View {
    let state: IndicatorState

    var body: some View {
        switch state.mark {
        case .button(_, let button):
            ButtonPill(button: button)
        case .slider(_, let slider, let level, _):
            SliderPill(slider: slider, level: level)
        case .stroke(let points, let result):
            // The points come one by one, and one point is not a line yet.
            if points.count > 1 {
                VStack(alignment: .trailing, spacing: 10) {
                    ShapeCard(points: points, pad: state.pad)
                    if let result { ShapePill(result: result).frame(maxWidth: 420, alignment: .trailing) }
                }
            }
        case nil:
            EmptyView()
        }
    }
}

struct ButtonPill: View {
    let button: PadButton

    var body: some View {
        HStack(spacing: 11) {
            Image(systemName: button.icon)
                .font(.system(size: 15, weight: .semibold))
                .frame(width: 32, height: 32)
                .foregroundStyle(.white)
                .background(PadPalette.highlight, in: .circle)
                .accessibilityHidden(true)
            Text(button.label)
                .font(.system(size: 17, weight: .semibold))
                .lineLimit(1)
        }
        .padding(.leading, 9)
        .padding(.trailing, 20)
        .frame(height: 50)
        .modifier(IndicatorSurface(cornerRadius: 25))
        .frame(maxWidth: 360, alignment: .trailing)
    }
}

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

/// The drawing as it lies on the pad.
struct ShapeCard: View {
    private static let width = 200.0

    /// Millimetres on the pad.
    let points: [CGPoint]
    let pad: CGSize

    var body: some View {
        StrokeShape(points: points, pad: pad)
            .stroke(PadPalette.highlight, style: StrokeStyle(lineWidth: 4.5, lineCap: .round, lineJoin: .round))
            .frame(width: Self.width, height: Self.width / pad.width * pad.height)
            .modifier(IndicatorSurface(cornerRadius: 28))
            .accessibilityHidden(true)
    }
}

/// The name of the drawn shape and what it does.
struct ShapePill: View {
    let result: ShapeResult

    var body: some View {
        HStack(spacing: 9) {
            switch result {
            case .matched(let name, let action?):
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.white, .green)
                    .accessibilityHidden(true)
                Text(name).bold()
                Image(systemName: "arrow.right")
                    .foregroundStyle(.secondary)
                    .accessibilityLabel("runs")
                Text(action.label)
            case .matched(let name, nil):
                Image(systemName: "minus.circle.fill")
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
                Text(name).bold()
                Text("does nothing here")
                    .foregroundStyle(.secondary)
            case .unknown:
                Image(systemName: "questionmark.circle.fill")
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
                Text("Unknown shape").bold()
            }
        }
        .font(.system(size: 16))
        .lineLimit(1)
        .padding(.horizontal, 12)
        .frame(height: 36)
        .modifier(IndicatorSurface(cornerRadius: 18))
    }
}

/// Liquid Glass behind a part of the indicator. macOS makes it solid enough itself with Reduce Transparency.
struct IndicatorSurface: ViewModifier {
    let cornerRadius: Double

    func body(content: Content) -> some View {
        content.glassEffect(.regular, in: .rect(cornerRadius: cornerRadius, style: .continuous))
    }
}

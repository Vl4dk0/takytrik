import PadModel
import SwiftUI

/// One part of the drawn pad, a button when `select` is set.
struct PadZone: View {
    let layout: ResolvedLayout
    let zone: PadGeometry.Zone
    let drawing: PadDrawing
    let frame: CGRect
    let isHighlighted: Bool
    let isInherited: Bool
    let level: Double?
    let select: ((PadGeometry.Zone) -> Void)?

    var body: some View {
        if let select {
            Button {
                select(zone)
            } label: {
                face.contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(name)
            .accessibilityValue(isInherited ? "From Everything" : "")
            .accessibilityAddTraits(isHighlighted ? .isSelected : [])
            .help(isInherited ? "\(name), from Everything" : name)
        } else {
            face
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(name)
        }
    }

    private var face: some View {
        let shape = drawing.shape(of: frame)
        return ZStack {
            switch zone {
            case .button(let index):
                shape.fill(isHighlighted ? PadPalette.highlight : PadPalette.control)
                VStack(spacing: 10 * drawing.unit) {
                    Image(systemName: layout.buttons[index].icon)
                        .font(.system(size: 30 * drawing.unit, weight: .semibold))
                        .frame(height: 34 * drawing.unit)
                    Text(layout.buttons[index].label)
                        .font(.system(size: 20 * drawing.unit, weight: .medium))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                .padding(.horizontal, 4 * drawing.unit)
            case .slider(let edge):
                SliderTrack(
                    edge: edge,
                    fill: isHighlighted ? level : nil,
                    color: isHighlighted && level == nil ? PadPalette.highlight : PadPalette.control
                )
                .clipShape(shape)
                if let icon = layout.sliders[edge]?.icon {
                    Image(systemName: icon)
                        .font(.system(size: 30 * drawing.unit, weight: .semibold))
                }
            case .middle:
                shape.fill(PadPalette.middle)
                if isHighlighted {
                    shape.fill(PadPalette.highlight.opacity(0.2))
                        .strokeBorder(PadPalette.highlight, lineWidth: 4 * drawing.unit)
                }
            }
            if isInherited {
                shape.fill(PadPalette.pad.opacity(0.5))
                    .strokeBorder(.white.opacity(0.45), style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
            } else {
                shape.strokeBorder(PadPalette.hairline, lineWidth: 2 * drawing.unit)
            }
        }
        .foregroundStyle(isHighlighted && zone != .middle ? AnyShapeStyle(.white) : AnyShapeStyle(.primary))
    }

    private var name: String {
        switch zone {
        case .button(let index): layout.buttons[index].label
        case .slider(let edge): layout.sliders[edge]?.label ?? edge.rawValue
        case .middle: "Drawing area"
        }
    }
}

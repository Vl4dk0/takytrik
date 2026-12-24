import PadModel
import SwiftUI

/// One part of the drawn pad, without behaviour.
public struct PadZone: View {
    private let layout: ResolvedLayout
    private let zone: PadGeometry.Zone
    private let drawing: PadDrawing
    private let frame: CGRect
    private let isHighlighted: Bool
    private let level: Double?

    /// `frame` is the frame of the zone in `drawing`. `level` fills a highlighted slider, 0...1.
    public init(
        layout: ResolvedLayout,
        zone: PadGeometry.Zone,
        drawing: PadDrawing,
        frame: CGRect,
        isHighlighted: Bool,
        level: Double? = nil
    ) {
        self.layout = layout
        self.zone = zone
        self.drawing = drawing
        self.frame = frame
        self.isHighlighted = isHighlighted
        self.level = level
    }

    public var body: some View {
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
            shape.strokeBorder(PadPalette.hairline, lineWidth: 2 * drawing.unit)
        }
        .foregroundStyle(isHighlighted && zone != .middle ? AnyShapeStyle(.white) : AnyShapeStyle(.primary))
    }
}

import PadModel
import SwiftUI

/// The pad as a drawing, with the parts of a layout in their real proportions. It fills the width it gets and has no
/// background of its own: the caller puts one in the shape of `PadRim` behind it.
public struct PadView: View {
    private let layout: ResolvedLayout
    private let highlighted: PadGeometry.Zone?
    private let size: CGSize
    private let level: Double?
    private let finger: CGPoint?
    private let stroke: [CGPoint]

    /// `level` fills the highlighted slider, 0...1. `finger` and `stroke` are millimetres on a pad of `size`.
    public init(
        layout: ResolvedLayout,
        highlighted: PadGeometry.Zone? = nil,
        size: CGSize = PadGeometry.builtInSize,
        level: Double? = nil,
        finger: CGPoint? = nil,
        stroke: [CGPoint] = []
    ) {
        self.layout = layout
        self.highlighted = highlighted
        self.size = size
        self.level = level
        self.finger = finger
        self.stroke = stroke
    }

    public var body: some View {
        GeometryReader { proxy in
            let drawing = PadDrawing(geometry: PadGeometry(size: size, layout: layout), in: proxy.size)
            ZStack(alignment: .topLeading) {
                ForEach(drawing.geometry.zones, id: \.self) { zone in
                    if let frame = drawing.frame(of: zone) {
                        PadZone(
                            layout: layout,
                            zone: zone,
                            drawing: drawing,
                            frame: frame,
                            isHighlighted: zone == highlighted,
                            level: level
                        )
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(layout.label(of: zone))
                        .frame(width: frame.width, height: frame.height)
                        .offset(x: frame.minX, y: frame.minY)
                    }
                }

                StrokeShape(points: stroke, pad: size)
                    .stroke(
                        PadPalette.highlight,
                        style: StrokeStyle(lineWidth: 12 * drawing.unit, lineCap: .round, lineJoin: .round)
                    )
                    .padding(drawing.rim)
                    .allowsHitTesting(false)

                if let finger {
                    FingerDot(unit: drawing.unit)
                        .position(drawing.point(finger))
                        .allowsHitTesting(false)
                }
            }
        }
        .aspectRatio(size.width / size.height, contentMode: .fit)
    }
}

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

/// The background of a slider, filled from the bottom or from the left up to its level.
struct SliderTrack: View {
    let edge: PadModel.Edge
    let fill: Double?
    let color: Color

    var body: some View {
        color.overlay {
            if let fill {
                PadPalette.highlight
                    .scaleEffect(
                        x: edge == .bottom ? fill : 1,
                        y: edge == .bottom ? 1 : fill,
                        anchor: edge == .bottom ? .leading : .bottom
                    )
            }
        }
    }
}

/// The finger on the drawn pad.
struct FingerDot: View {
    /// Points per unit of the reference drawing.
    let unit: Double

    var body: some View {
        Circle()
            .fill(.white.opacity(0.3))
            .frame(width: 95 * unit, height: 95 * unit)
            .overlay {
                Circle()
                    .fill(.white.opacity(0.95))
                    .frame(width: 58 * unit, height: 58 * unit)
            }
            .shadow(color: .black.opacity(0.3), radius: 6 * unit)
            .accessibilityHidden(true)
    }
}

extension ResolvedLayout {
    /// What a part does, in words.
    public func label(of zone: PadGeometry.Zone) -> String {
        switch zone {
        case .button(let index): buttons[index].label
        case .slider(let edge): sliders[edge]?.label ?? edge.rawValue
        case .middle: "Drawing area"
        }
    }
}

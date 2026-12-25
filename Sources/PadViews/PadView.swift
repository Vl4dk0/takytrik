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

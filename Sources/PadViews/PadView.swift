import PadModel
import SwiftUI

/// The pad as a drawing, with the parts of a layout in their real proportions. It fills the width it gets.
public struct PadView: View {
    /// The sensor of a 14-inch MacBook Pro in millimetres.
    public static let builtInSize = CGSize(width: 124.8, height: 76.8)

    private let layout: ResolvedLayout
    private let highlighted: PadGeometry.Zone?
    private let inherited: Set<PadGeometry.Zone>
    private let size: CGSize
    private let level: Double?
    private let finger: CGPoint?
    private let stroke: [CGPoint]
    private let select: ((PadGeometry.Zone) -> Void)?

    /// `level` fills the highlighted slider, 0...1. `finger` and `stroke` are millimetres on a pad of `size`.
    /// `inherited` parts are faint and dashed. With `select`, every part is a button.
    public init(
        layout: ResolvedLayout,
        highlighted: PadGeometry.Zone? = nil,
        inherited: Set<PadGeometry.Zone> = [],
        size: CGSize = PadView.builtInSize,
        level: Double? = nil,
        finger: CGPoint? = nil,
        stroke: [CGPoint] = [],
        select: ((PadGeometry.Zone) -> Void)? = nil
    ) {
        self.layout = layout
        self.highlighted = highlighted
        self.inherited = inherited
        self.size = size
        self.level = level
        self.finger = finger
        self.stroke = stroke
        self.select = select
    }

    public var body: some View {
        GeometryReader { proxy in
            let drawing = PadDrawing(geometry: PadGeometry(size: size, layout: layout), in: proxy.size)
            let rim = RoundedRectangle(cornerRadius: 55 * drawing.unit, style: .continuous)
            ZStack(alignment: .topLeading) {
                rim.fill(PadPalette.pad).strokeBorder(PadPalette.rim, lineWidth: 3 * drawing.unit)

                ForEach(drawing.zones, id: \.self) { zone in
                    if let frame = drawing.frame(of: zone) {
                        PadZone(
                            layout: layout,
                            zone: zone,
                            drawing: drawing,
                            frame: frame,
                            isHighlighted: zone == highlighted,
                            isInherited: inherited.contains(zone),
                            level: level,
                            select: select
                        )
                        .frame(width: frame.width, height: frame.height)
                        .offset(x: frame.minX, y: frame.minY)
                    }
                }

                StrokeShape(points: stroke.map(drawing.point))
                    .stroke(
                        PadPalette.highlight,
                        style: StrokeStyle(lineWidth: 12 * drawing.unit, lineCap: .round, lineJoin: .round)
                    )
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

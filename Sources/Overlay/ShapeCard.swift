import PadViews
import SwiftUI

/// The drawing as it lies on the pad.
struct ShapeCard: View {
    private static let width = 200.0

    /// Millimetres on the pad.
    let points: [CGPoint]
    let pad: CGSize

    var body: some View {
        let scale = Self.width / pad.width
        StrokeShape(points: points.map { CGPoint(x: $0.x * scale, y: (pad.height - $0.y) * scale) })
            .stroke(PadPalette.highlight, style: StrokeStyle(lineWidth: 4.5, lineCap: .round, lineJoin: .round))
            .frame(width: Self.width, height: pad.height * scale)
            .modifier(IndicatorSurface(cornerRadius: 28))
            .accessibilityHidden(true)
    }
}

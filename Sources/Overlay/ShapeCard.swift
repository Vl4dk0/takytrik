import PadViews
import SwiftUI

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

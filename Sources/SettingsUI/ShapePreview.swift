import PadModel
import SwiftUI

/// Strokes scaled together into the view, with a dot where the first one starts.
struct ShapePreview: View {
    let samples: [Stroke]

    var body: some View {
        Canvas { context, size in
            let points = samples.flatMap(\.points)
            guard let first = points.first else { return }
            let bounds = points.reduce(CGRect(origin: first, size: .zero)) {
                $0.union(CGRect(origin: $1, size: .zero))
            }
            let inset = 4.0
            // A straight swipe has no width or height.
            let scale = min(
                (size.width - 2 * inset) / max(bounds.width, 1),
                (size.height - 2 * inset) / max(bounds.height, 1)
            )
            func place(_ point: CGPoint) -> CGPoint {
                CGPoint(
                    x: size.width / 2 + (point.x - bounds.midX) * scale,
                    y: size.height / 2 - (point.y - bounds.midY) * scale
                )
            }
            for sample in samples {
                var path = Path()
                path.addLines(sample.points.map(place))
                context.stroke(
                    path,
                    with: .color(.accentColor),
                    style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round)
                )
            }
            let start = place(first)
            context.fill(
                Path(ellipseIn: CGRect(x: start.x - 3, y: start.y - 3, width: 6, height: 6)), with: .color(.primary))
        }
        .accessibilityHidden(true)
    }
}

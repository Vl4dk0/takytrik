import PadModel
import SwiftUI

/// The pad during teaching: the collected samples faint, the stroke under the finger bright.
struct TeachCanvas: View {
    let samples: [Stroke]
    let stroke: [CGPoint]
    /// Size in millimetres.
    let pad: CGSize

    var body: some View {
        Canvas { context, size in
            let scale = size.width / pad.width
            func path(_ points: [CGPoint]) -> Path {
                var path = Path()
                path.addLines(points.map { CGPoint(x: $0.x * scale, y: size.height - $0.y * scale) })
                return path
            }
            let style = StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round)
            for sample in samples {
                context.stroke(path(sample.points), with: .color(.secondary.opacity(0.35)), style: style)
            }
            context.stroke(path(stroke), with: .color(.accentColor), style: style)
        }
        .background(.quaternary, in: .rect(cornerRadius: 16))
        .accessibilityLabel("Drawing area")
    }
}

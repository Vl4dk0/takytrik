import PadModel
import SwiftUI

/// The pill for the part of the pad under the finger.
struct SmallIndicator: View {
    /// A press that hardly moves is a click and shows no drawing, in millimetres.
    private static let drawingStarts = 3.0

    let state: IndicatorState

    var body: some View {
        switch state.mark {
        case .button(let index):
            if state.layout.buttons.indices.contains(index) {
                ButtonPill(button: state.layout.buttons[index])
            }
        case .slider(_, let slider, let level, _):
            SliderPill(slider: slider, level: level)
        case .stroke(let points, let result):
            if result != nil || zip(points, points.dropFirst()).reduce(0, { $0 + distance($1) }) >= Self.drawingStarts {
                VStack(spacing: 10) {
                    ShapeCard(points: points, pad: state.pad)
                    if let result { ShapePill(result: result) }
                }
            }
        case nil:
            EmptyView()
        }
    }

    private func distance(_ segment: (CGPoint, CGPoint)) -> Double {
        hypot(segment.1.x - segment.0.x, segment.1.y - segment.0.y)
    }
}

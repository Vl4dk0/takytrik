import PadModel
import SwiftUI

/// The pill for the part of the pad under the finger.
struct SmallIndicator: View {
    let state: IndicatorState

    var body: some View {
        switch state.mark {
        case .button(_, let button):
            ButtonPill(button: button)
        case .slider(_, let slider, let level, _):
            SliderPill(slider: slider, level: level)
        case .stroke(let points, let result):
            // The points come one by one, and one point is not a line yet.
            if points.count > 1 {
                VStack(alignment: .trailing, spacing: 10) {
                    ShapeCard(points: points, pad: state.pad)
                    if let result { ShapePill(result: result).frame(maxWidth: 420, alignment: .trailing) }
                }
            }
        case nil:
            EmptyView()
        }
    }
}

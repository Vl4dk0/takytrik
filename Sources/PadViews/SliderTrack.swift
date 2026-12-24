import PadModel
import SwiftUI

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

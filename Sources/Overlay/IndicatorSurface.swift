import PadViews
import SwiftUI

/// The dark, nearly opaque background of a pill. It is solid with Reduce Transparency.
struct IndicatorSurface: ViewModifier {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    let cornerRadius: Double

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        content
            .foregroundStyle(.white)
            .background {
                shape
                    .fill(PadPalette.surface.opacity(reduceTransparency ? 1 : 0.92))
                    .strokeBorder(PadPalette.hairline, lineWidth: 1)
                    .shadow(color: .black.opacity(0.35), radius: 14, y: 6)
            }
    }
}

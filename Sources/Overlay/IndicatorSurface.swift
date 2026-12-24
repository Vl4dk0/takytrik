import SwiftUI

/// Liquid Glass behind a part of the indicator. macOS makes it solid enough itself with Reduce Transparency.
struct IndicatorSurface: ViewModifier {
    let cornerRadius: Double

    func body(content: Content) -> some View {
        content.glassEffect(.regular, in: .rect(cornerRadius: cornerRadius, style: .continuous))
    }
}

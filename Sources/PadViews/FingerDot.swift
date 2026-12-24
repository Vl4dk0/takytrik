import SwiftUI

/// The finger on the drawn pad.
struct FingerDot: View {
    /// Points per unit of the reference drawing.
    let unit: Double

    var body: some View {
        Circle()
            .fill(.white.opacity(0.3))
            .frame(width: 95 * unit, height: 95 * unit)
            .overlay {
                Circle()
                    .fill(.white.opacity(0.95))
                    .frame(width: 58 * unit, height: 58 * unit)
            }
            .accessibilityHidden(true)
    }
}

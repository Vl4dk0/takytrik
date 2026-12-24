import SwiftUI

/// Stands for Everything in the app row, and marks each part that comes from it.
struct EverythingIcon: View {
    let size: Double

    var body: some View {
        Image(systemName: "square.grid.2x2")
            .font(.system(size: size * 0.45, weight: .medium))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(.blue, in: .rect(cornerRadius: size * 0.22))
            .accessibilityHidden(true)
    }
}

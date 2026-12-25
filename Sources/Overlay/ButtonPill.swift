import PadModel
import PadViews
import SwiftUI

struct ButtonPill: View {
    let button: PadButton

    var body: some View {
        HStack(spacing: 11) {
            Image(systemName: button.icon)
                .font(.system(size: 15, weight: .semibold))
                .frame(width: 32, height: 32)
                .foregroundStyle(.white)
                .background(PadPalette.highlight, in: .circle)
                .accessibilityHidden(true)
            Text(button.label)
                .font(.system(size: 17, weight: .semibold))
                .lineLimit(1)
        }
        .padding(.leading, 9)
        .padding(.trailing, 20)
        .frame(height: 50)
        .modifier(IndicatorSurface(cornerRadius: 25))
        .frame(maxWidth: 360, alignment: .trailing)
    }
}

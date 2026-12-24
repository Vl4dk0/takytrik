import SwiftUI

/// One entry of the app row: the icon above the name.
struct AppTile<Icon: View>: View {
    let name: String
    let isSelected: Bool
    @ViewBuilder let icon: Icon

    var body: some View {
        VStack(spacing: 5) {
            icon
            Text(name)
                .font(.callout)
                .lineLimit(1)
                .foregroundStyle(isSelected ? .primary : .secondary)
        }
        .frame(width: 84)
        .padding(.vertical, 8)
        .background(isSelected ? AnyShapeStyle(.quaternary) : AnyShapeStyle(.clear), in: .rect(cornerRadius: 12))
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

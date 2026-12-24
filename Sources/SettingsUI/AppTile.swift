import SwiftUI

/// One entry of the app row: the icon above the name.
struct AppTile<Icon: View>: View {
    let name: String
    let isSelected: Bool
    let select: () -> Void
    @ViewBuilder let icon: Icon

    @FocusState private var isFocused: Bool

    var body: some View {
        Button(action: select) {
            VStack(spacing: 5) {
                icon
                Text(name)
                    .font(.callout)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .foregroundStyle(isSelected ? .primary : .secondary)
            }
            .padding(.horizontal, 1)
            .frame(width: 75)
            .padding(.vertical, 8)
            .background(isSelected ? AnyShapeStyle(.quaternary) : AnyShapeStyle(.clear), in: .rect(cornerRadius: 12))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .modifier(KeyboardFocusRing(outline: .rect(cornerRadius: 12), isFocused: $isFocused))
        .help(name)
        .accessibilityLabel(name)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

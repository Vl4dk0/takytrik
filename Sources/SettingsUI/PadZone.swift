import SwiftUI

/// The click target of one part, placed over the pad drawing.
struct PadZone: View {
    let name: String
    let frame: CGRect
    let isInherited: Bool
    let isSelected: Bool
    let select: () -> Void

    var body: some View {
        Button(action: select) {
            RoundedRectangle(cornerRadius: 10)
                .fill(.clear)
                .strokeBorder(Color.accentColor, lineWidth: isSelected ? 2 : 0)
                .overlay {
                    if isInherited {
                        RoundedRectangle(cornerRadius: 10)
                            .fill(.background.opacity(0.45))
                            .strokeBorder(.secondary, style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                    }
                }
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(name)
        .accessibilityValue(isInherited ? "From Everything" : "")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .help(isInherited ? "\(name), from Everything" : name)
        .padding(2)
        .frame(width: frame.width, height: frame.height)
        .offset(x: frame.minX, y: frame.minY)
    }
}

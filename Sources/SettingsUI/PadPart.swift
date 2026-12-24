import PadModel
import PadViews
import SwiftUI

/// One part of the pad in the settings window: a click selects it, and a button or a slider can be removed.
struct PadPart: View {
    /// Keeps a badge inside the round corners of the pad.
    private static let badgeInset = 9.0

    let model: SettingsModel
    let layout: ResolvedLayout
    let zone: PadGeometry.Zone
    let drawing: PadDrawing
    let frame: CGRect
    let isInherited: Bool
    let isDragged: Bool
    let select: () -> Void

    @State private var isHovered = false

    var body: some View {
        let isSelected = model.selectedZone == zone
        ZStack {
            PadZone(layout: layout, zone: zone, drawing: drawing, frame: frame, isHighlighted: isSelected)
            if zone == .middle {
                VStack(spacing: 10 * drawing.unit) {
                    Image(systemName: "scribble").font(.system(size: 30 * drawing.unit, weight: .semibold))
                    Text("Shapes").font(.system(size: 20 * drawing.unit, weight: .medium))
                }
            }
        }
        .opacity(isInherited && !isSelected ? 0.5 : 1)
        .overlay(alignment: .topLeading) {
            if isInherited { EverythingIcon(size: 14).padding(Self.badgeInset) }
        }
        .contentShape(.rect)
        .onTapGesture(perform: select)
        .overlay(alignment: .topTrailing) {
            if let remove, isHovered || isSelected, !isDragged {
                Button("Remove \(name)", systemImage: "xmark.circle.fill", action: remove)
                    .labelStyle(.iconOnly)
                    .buttonStyle(.plain)
                    .font(.system(size: 16))
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(.black, .white)
                    .padding(Self.badgeInset - 1)
                    .contentShape(.rect)
                    .focusable(false)
                    .help("Remove \(name)")
                    .accessibilityHidden(true)
            }
        }
        .onHover { isHovered = $0 }
        .help(isInherited ? "\(name), from Everything" : name)
        .contextMenu {
            if case .button(let index) = zone {
                Button("Move Left", systemImage: "arrow.left") { model.moveButton(from: index, to: index - 1) }
                    .disabled(index == 0)
                Button("Move Right", systemImage: "arrow.right") { model.moveButton(from: index, to: index + 1) }
                    .disabled(index == layout.buttons.count - 1)
                Divider()
            }
            if let remove {
                Button("Remove \(name)", systemImage: "trash", role: .destructive, action: remove)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(name)
        .accessibilityValue(isInherited ? "From Everything" : "")
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityAction(.default, select)
        .accessibilityActions {
            if case .button(let index) = zone {
                if index > 0 { Button("Move Left") { model.moveButton(from: index, to: index - 1) } }
                if index < layout.buttons.count - 1 {
                    Button("Move Right") { model.moveButton(from: index, to: index + 1) }
                }
            }
            if let remove { Button("Remove", action: remove) }
        }
    }

    private var name: String {
        switch zone {
        case .button: layout.label(of: zone)
        case .slider(let edge): "\(edge.title): \(layout.label(of: zone))"
        case .middle: "Shapes"
        }
    }

    private var remove: (() -> Void)? {
        switch zone {
        case .button(let index): { model.removeButton(index) }
        case .slider(let edge): { model.removeSlider(edge) }
        case .middle: nil
        }
    }
}

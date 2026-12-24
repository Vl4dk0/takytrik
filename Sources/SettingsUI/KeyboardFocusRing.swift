import AppKit
import SwiftUI

/// Marks the view with the keyboard focus, but only when a key brought the focus there. macOS also gives the focus to
/// the first control of a window that opens, and to a view that is clicked.
struct KeyboardFocusRing<Outline: InsettableShape>: ViewModifier {
    let outline: Outline
    @FocusState.Binding var isFocused: Bool

    @State private var isShown = false

    func body(content: Content) -> some View {
        content
            .focused($isFocused)
            .focusEffectDisabled()
            .overlay {
                if isShown {
                    outline.strokeBorder(.tint, lineWidth: 2).allowsHitTesting(false)
                }
            }
            .onChange(of: isFocused) {
                isShown = isFocused && NSApp.currentEvent?.type == .keyDown
            }
    }
}

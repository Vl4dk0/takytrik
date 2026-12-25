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

/// A click outside a text field takes the focus from it. AppKit leaves the focus there unless the clicked view accepts
/// it, which empty space and buttons do not.
struct ClickAwayEndsEditing: ViewModifier {
    @State private var monitor: Any?

    func body(content: Content) -> some View {
        content
            .onAppear {
                monitor = NSEvent.addLocalMonitorForEvents(matching: .leftMouseDown) { event in
                    // The theme frame, whose coordinates are those of the window.
                    let hit = event.window?.contentView?.superview?.hitTest(event.locationInWindow)
                    if !(hit is NSText || hit is NSTextField) { event.window?.makeFirstResponder(nil) }
                    return event
                }
            }
            .onDisappear {
                if let monitor { NSEvent.removeMonitor(monitor) }
                monitor = nil
            }
    }
}

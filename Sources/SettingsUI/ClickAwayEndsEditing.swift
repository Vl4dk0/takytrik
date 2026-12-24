import AppKit
import SwiftUI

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

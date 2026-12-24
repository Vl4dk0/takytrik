import AppKit
import SwiftUI

/// A clear window above full-screen apps that takes neither clicks nor the keyboard.
final class ClickThroughPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    /// AppKit asks this undocumented method how to draw glass, and frosts it in a window that is not key. Without the
    /// answer the indicator only looks inactive.
    @objc func _hasActiveAppearance() -> Bool { true }

    init(content: some View) {
        super.init(
            contentRect: CGRect(x: 0, y: 0, width: 520, height: 400),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: true
        )
        level = .statusBar
        collectionBehavior = [
            .canJoinAllSpaces, .canJoinAllApplications, .fullScreenAuxiliary, .stationary, .ignoresCycle,
        ]
        ignoresMouseEvents = true
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        hidesOnDeactivate = false
        animationBehavior = .none
        let host = NSHostingView(rootView: content)
        host.sizingOptions = []
        contentView = host
    }
}

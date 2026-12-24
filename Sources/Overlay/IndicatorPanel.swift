import AppKit
import PadModel
import SwiftUI

/// The floating panel that shows what the pad does. It stays on the screen that has the cursor when the pad opens.
public final class IndicatorPanel: PadIndicator {
    public var style: IndicatorStyle

    private let model = IndicatorModel()
    private var panel: ClickThroughPanel?
    private var fade: Task<Void, Never>?

    public init(style: IndicatorStyle) {
        self.style = style
    }

    public func show(_ event: PadEvent, level: Double?) {
        fade?.cancel()
        let linger = model.state.apply(event, level: level)
        switch event {
        case .opened: open()
        case .closed:
            model.isVisible = false
            panel?.orderOut(nil)
        case .cancelled:
            // The whole pad stays for the next finger; a pill has nothing left to show.
            model.isVisible = model.style == .pad
        default:
            model.isVisible = true
        }
        if let linger { fadeOut(after: linger) }
    }

    private func open() {
        model.style = style
        model.isVisible = style == .pad
        guard style != .none else { return }
        let panel = panel ?? ClickThroughPanel(content: PanelContent(model: model))
        self.panel = panel
        let mouse = NSEvent.mouseLocation
        if let screen = NSScreen.screens.first(where: { NSMouseInRect(mouse, $0.frame, false) }) ?? NSScreen.main {
            let area = screen.visibleFrame
            panel.setFrameOrigin(CGPoint(x: area.midX - panel.frame.width / 2, y: area.minY))
        }
        panel.orderFrontRegardless()
    }

    /// The whole pad stays until the key is released and only loses its mark.
    private func fadeOut(after linger: Duration) {
        fade = Task { [model] in
            try? await Task.sleep(for: linger)
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.25)) {
                if model.style == .pad {
                    model.state.mark = nil
                } else {
                    model.isVisible = false
                }
            }
        }
    }
}

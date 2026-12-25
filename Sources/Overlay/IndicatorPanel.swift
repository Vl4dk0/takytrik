import AppKit
import PadModel
import SwiftUI

/// The floating panel that shows what the pad does. It stays on the screen that has the cursor when the pad opens.
public final class IndicatorPanel: PadIndicator {
    /// How long the key is held, without a use of the pad, before the whole pad appears. A shortcut takes less.
    private static let padDelay = Duration.milliseconds(1000)

    public var style: IndicatorStyle

    private let model = IndicatorModel()
    private var panel: ClickThroughPanel?
    private var fade: Task<Void, Never>?
    private var delayedAppearance: Task<Void, Never>?

    public init(style: IndicatorStyle) {
        self.style = style
    }

    public func show(_ event: PadEvent, level: Double?) {
        // The pill of the action that changed the layout stays for its time.
        if case .layoutChanged = event {
            _ = model.state.apply(event, level: nil)
            return
        }
        fade?.cancel()
        let linger = model.state.apply(event, level: level)
        switch event {
        case .opened: open()
        case .closed:
            delayedAppearance?.cancel()
            model.isVisible = false
            panel?.orderOut(nil)
        case .buttonTouched, .sliderBegan, .strokeBegan:
            delayedAppearance?.cancel()
            appear()
        case .cancelled:
            // The whole pad stays for the next finger; a pill has nothing left to show.
            model.isVisible = model.style == .pad
        default:
            model.isVisible = true
        }
        if let linger { fadeOut(after: linger) }
    }

    /// Returns when the indicator is gone from the screen. It comes back with the next finger.
    public func hide() async {
        delayedAppearance?.cancel()
        fade?.cancel()
        model.state.mark = nil
        model.isVisible = false
        panel?.orderOut(nil)
        CATransaction.flush()
        // The screen changes only with its next frames.
        try? await Task.sleep(for: .milliseconds(50))
    }

    private func appear() {
        if model.style != .none { panel?.orderFrontRegardless() }
        model.isVisible = true
    }

    private func open() {
        delayedAppearance?.cancel()
        model.style = style
        model.isVisible = false
        guard style != .none else { return }
        let panel = panel ?? ClickThroughPanel(content: PanelContent(model: model))
        self.panel = panel
        let mouse = NSEvent.mouseLocation
        if let screen = NSScreen.screens.first(where: { NSMouseInRect(mouse, $0.frame, false) }) ?? NSScreen.main {
            let area = screen.visibleFrame
            panel.setFrameOrigin(CGPoint(x: area.maxX - panel.frame.width, y: area.minY))
        }
        panel.orderFrontRegardless()
        guard style == .pad else { return }
        delayedAppearance = Task {
            try? await Task.sleep(for: Self.padDelay)
            guard !Task.isCancelled else { return }
            appear()
        }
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

import AppKit
import Observation
import PadModel
import SwiftUI

/// The floating panel that shows what the pad does. It stays on the screen that has the cursor when the pad opens.
/// `IndicatorState` decides what is on it and when.
public final class IndicatorPanel {
    private let model: IndicatorModel
    private var panel: ClickThroughPanel?
    private var timer: Task<Void, Never>?

    public init(style: IndicatorStyle, padDelay: Duration) {
        model = IndicatorModel(state: IndicatorState(style: style, padDelay: padDelay))
    }

    /// Counts from the next hold on.
    public func setStyle(_ style: IndicatorStyle, padDelay: Duration) {
        model.state.chosenStyle = style
        model.state.padDelay = padDelay
    }

    /// `level` is the result of `ActionRunner.perform` for the same event.
    public func show(_ event: PadEvent, level: Double?) {
        update { $0.apply(event, level: level) }
    }

    /// Returns when the indicator is gone from the screen. It comes back with the next finger.
    public func hide() async {
        update { $0.hide() }
        CATransaction.flush()
        // The screen changes only with its next frames.
        try? await Task.sleep(for: .milliseconds(50))
    }

    private func update(_ change: (inout IndicatorState) -> Void) {
        let (presence, wait) = (model.state.presence, model.state.wait)
        change(&model.state)
        switch (presence, model.state.presence) {
        case (.gone, .empty): open()
        case (.gone, .visible), (.empty, .visible): panel?.orderFrontRegardless()
        case (.empty, .gone), (.visible, .gone): panel?.orderOut(nil)
        case (.visible, .empty), (.gone, .gone), (.empty, .empty), (.visible, .visible): break
        }
        // A finger lands between two equal waits, and that ends the first one.
        if wait != model.state.wait { restartTimer() }
    }

    private func open() {
        let panel = panel ?? ClickThroughPanel(content: PanelContent(model: model))
        self.panel = panel
        let mouse = NSEvent.mouseLocation
        if let screen = NSScreen.screens.first(where: { NSMouseInRect(mouse, $0.frame, false) }) ?? NSScreen.main {
            let area = screen.visibleFrame
            panel.setFrameOrigin(CGPoint(x: area.maxX - panel.frame.width, y: area.minY))
        }
        panel.orderFrontRegardless()
    }

    private func restartTimer() {
        timer?.cancel()
        guard let wait = model.state.wait else { return }
        timer = Task {
            try? await Task.sleep(for: wait.duration)
            guard !Task.isCancelled else { return }
            withAnimation(wait.end == .fade ? .easeOut(duration: 0.25) : nil) {
                update { $0.endWait() }
            }
        }
    }
}

/// Lets the content of the panel follow the state.
@Observable
final class IndicatorModel {
    var state: IndicatorState

    init(state: IndicatorState) {
        self.state = state
    }
}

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

/// The indicator in the bottom right corner of the clear panel. The padding leaves room for the shadow of the glass.
struct PanelContent: View {
    let model: IndicatorModel

    var body: some View {
        // Glass cannot sample other glass, so the card and the pill under it share a container.
        GlassEffectContainer(spacing: 0) {
            if model.state.presence == .visible {
                IndicatorView(state: model.state)
            }
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
    }
}

/// The content of the panel for one state.
struct IndicatorView: View {
    let state: IndicatorState

    var body: some View {
        switch state.style {
        case .small: SmallIndicator(state: state)
        case .pad: PadIndicatorView(state: state)
        case .none: EmptyView()
        }
    }
}

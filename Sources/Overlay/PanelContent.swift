import SwiftUI

/// The indicator in the bottom right corner of the clear panel. The padding leaves room for the shadow of the glass.
struct PanelContent: View {
    let model: IndicatorModel

    var body: some View {
        // Glass cannot sample other glass, so the card and the pill under it share a container.
        GlassEffectContainer(spacing: 0) {
            if model.isVisible {
                IndicatorView(style: model.style, state: model.state)
            }
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
    }
}

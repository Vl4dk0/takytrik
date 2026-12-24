import SwiftUI

/// The indicator at the bottom of the clear panel.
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
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
    }
}

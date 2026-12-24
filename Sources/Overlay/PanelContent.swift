import SwiftUI

/// The indicator at the bottom of the clear panel.
struct PanelContent: View {
    let model: IndicatorModel

    var body: some View {
        IndicatorView(style: model.style, state: model.state)
            .opacity(model.isVisible ? 1 : 0)
            .padding(32)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
    }
}

import SwiftUI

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

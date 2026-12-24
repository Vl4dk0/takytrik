import PadModel
import PadViews
import SwiftUI

/// The content of the panel for one state.
struct IndicatorView: View {
    let style: IndicatorStyle
    let state: IndicatorState

    var body: some View {
        switch style {
        case .small: SmallIndicator(state: state)
        case .pad: PadIndicatorView(state: state)
        case .none: EmptyView()
        }
    }
}

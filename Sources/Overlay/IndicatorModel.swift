import Observation

/// Lets the content of the panel follow the state.
@Observable
final class IndicatorModel {
    var state: IndicatorState

    init(state: IndicatorState) {
        self.state = state
    }
}

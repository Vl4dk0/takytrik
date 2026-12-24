import Observation
import PadModel

/// What the content of the panel draws.
@Observable
final class IndicatorModel {
    var style = IndicatorStyle.small
    var state = IndicatorState()
    var isVisible = false
}

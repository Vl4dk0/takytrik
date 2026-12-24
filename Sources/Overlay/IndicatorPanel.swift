import AppKit
import PadModel
import PadViews

/// The floating panel that shows what the pad does.
public final class IndicatorPanel: PadIndicator {
    public var style: IndicatorStyle

    public init(style: IndicatorStyle) {
        self.style = style
    }

    public func show(_ event: PadEvent, level: Double?) {}
}

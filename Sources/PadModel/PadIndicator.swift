/// Shows on screen what the pad does.
@MainActor
public protocol PadIndicator: AnyObject {
    var style: IndicatorStyle { get set }

    /// `level` is the result of `ActionRunner.perform` for the same event.
    func show(_ event: PadEvent, level: Double?)
}

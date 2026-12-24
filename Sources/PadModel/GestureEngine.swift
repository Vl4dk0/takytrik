import Foundation

/// Turns input into pad events. A value without timers: time comes only from the events.
public protocol GestureEngine: Sendable {
    /// Uses the layout from now on. What a finger does ends when the layout gives it something else to do, so nothing
    /// of one app runs in another.
    mutating func setLayout(_ layout: ResolvedLayout) -> [PadEvent]

    mutating func process(_ event: InputEvent) -> [PadEvent]

    /// The rule for a pointer event at this time. A press is first given to `process`.
    ///
    /// A button release follows the rule of its own press, so the caller remembers that one.
    func pointerRule(at time: TimeInterval) -> PointerRule

    /// Whether a press at this time can be the tap-to-click of a finger that the pad had, also after the hold.
    func expectsLateClick(at time: TimeInterval) -> Bool
}

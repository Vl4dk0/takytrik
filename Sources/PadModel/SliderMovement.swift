/// How far a slider moved since the last event. Up and right are positive.
public enum SliderMovement: Sendable, Hashable {
    /// Share of the full range, for a slider with continuous motion.
    case fraction(Double)
    /// Whole steps, for a slider with stepped motion.
    case steps(Int)
}

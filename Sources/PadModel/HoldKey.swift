/// A modifier key of the keyboard. Left and right are two keys.
public enum HoldKey: Sendable, Hashable, CaseIterable {
    case leftCommand, rightCommand, leftOption, rightOption, leftControl, rightControl, leftShift, rightShift, fn
}

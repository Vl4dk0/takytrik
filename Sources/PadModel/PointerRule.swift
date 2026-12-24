/// What happens to a move, drag or press of the pointer.
public enum PointerRule: Sendable, Hashable {
    /// It belongs to macOS.
    case pass
    /// It goes through without the modifier flags of the held key.
    case passWithoutHeldKey
    /// It is dropped.
    case block
}

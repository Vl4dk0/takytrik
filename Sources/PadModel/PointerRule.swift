/// What happens to a move, drag or press of the pointer.
public enum PointerRule: Sendable, Hashable {
    /// It belongs to macOS.
    case pass
    /// It is dropped.
    case block
}

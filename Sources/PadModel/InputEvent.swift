import Foundation

/// Everything the engine learns about the outside world.
public struct InputEvent: Sendable, Hashable {
    /// Seconds on one clock that all events share.
    public var time: TimeInterval
    public var kind: Kind

    public init(time: TimeInterval, _ kind: Kind) {
        self.time = time
        self.kind = kind
    }

    public enum Kind: Sendable, Hashable {
        /// All keys that open the pad are down.
        case holdBegan
        case holdEnded
        /// Another key was typed while the pad was open, so the hold is a keyboard shortcut.
        case keyTyped
        /// The trackpad or a mouse button went down.
        case pressed
        case touches(TouchFrame)
    }
}

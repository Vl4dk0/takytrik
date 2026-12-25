import CoreGraphics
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
}

/// What happens to a move, drag or press of the pointer.
public enum PointerRule: Sendable, Hashable {
    /// It belongs to macOS.
    case pass
    /// It is dropped.
    case block
}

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
        /// One of the keys is up, or another key was typed, so the hold is a keyboard shortcut.
        case holdEnded
        /// The trackpad or a mouse button went down.
        case pressed
        case touches(TouchFrame)
    }
}

/// All fingers on one pad at one moment. A frame without contacts means that the last finger lifted.
public struct TouchFrame: Sendable, Hashable {
    /// Size of the pad in millimetres.
    public var pad: CGSize
    public var contacts: [Contact]

    public init(pad: CGSize, contacts: [Contact]) {
        self.pad = pad
        self.contacts = contacts
    }

    /// A finger or a palm that touches the surface. A finger that hovers is not a contact.
    public struct Contact: Sendable, Hashable, Identifiable {
        /// Stays the same from landing to lift, and is unique across pads.
        public var id: Int
        /// Millimetres from the near left corner. x grows right, y grows away from the user.
        public var position: CGPoint
        /// Longer axis of the contact area in millimetres. A palm is larger than a finger.
        public var size: Double

        public init(id: Int, position: CGPoint, size: Double) {
            self.id = id
            self.position = position
            self.size = size
        }
    }
}

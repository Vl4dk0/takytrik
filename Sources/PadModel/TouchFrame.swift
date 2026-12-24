import CoreGraphics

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

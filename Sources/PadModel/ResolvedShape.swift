/// A shape and what it does in one layout.
public struct ResolvedShape: Sendable, Hashable {
    public let name: String
    public let samples: [Stroke]
    /// `nil` when the shape does nothing here. It stays in the list, so that a drawing of it is not taken for another.
    public let action: Action?

    public init(name: String, samples: [Stroke], action: Action?) {
        self.name = name
        self.samples = samples
        self.action = action
    }
}

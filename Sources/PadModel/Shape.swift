/// A shape the user taught.
public struct Shape: Sendable, Hashable, Codable {
    /// A shape can have any number of samples from this one up.
    public static let minSampleCount = 3

    public var samples: [Stroke]

    public init(samples: [Stroke]) {
        self.samples = samples
    }

    private enum CodingKeys: String, CodingKey, CaseIterable {
        case samples
    }

    public init(from decoder: any Decoder) throws {
        samples = try decoder.strictContainer(keyedBy: CodingKeys.self).decode([Stroke].self, forKey: .samples)
    }
}

/// A shape the user taught.
public struct Shape: Sendable, Hashable, Codable {
    public static let sampleCount = 3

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

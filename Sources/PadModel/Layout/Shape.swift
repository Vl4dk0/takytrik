import Foundation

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

/// The path of one finger, in millimetres from the near left corner of the pad. x grows right, y grows away from the
/// user. Millimetres keep the proportions of a shape the same on every pad.
///
/// In the config file it is one string, `"40,30 42.5,31"`, so that a sample stays on one line.
public struct Stroke: Sendable, Hashable {
    public var points: [CGPoint]

    public init(points: [CGPoint]) {
        self.points = points
    }
}

extension Stroke: Codable {
    public init(from decoder: any Decoder) throws {
        let string = try decoder.singleValueContainer().decode(String.self)
        points = try string.split(separator: " ").map { pair in
            let numbers = pair.split(separator: ",", omittingEmptySubsequences: false).map { Double($0) }
            guard numbers.count == 2, let x = numbers[0], let y = numbers[1], x.isFinite, y.isFinite else {
                throw decoder.problem("\"\(pair)\" is not a point such as 40.5,30")
            }
            return CGPoint(x: x, y: y)
        }
        guard points.count >= 2 else { throw decoder.problem("a sample needs at least 2 points") }
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(points.map { "\(Self.number($0.x)),\(Self.number($0.y))" }.joined(separator: " "))
    }

    /// Hundredths of a millimetre are finer than the sensor.
    private static func number(_ value: Double) -> String {
        let rounded = (value * 100).rounded() / 100
        return rounded == rounded.rounded() ? String(Int(rounded)) : String(rounded)
    }
}

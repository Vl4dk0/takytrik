import Foundation

/// Everything the user can choose. The config file is its JSON form.
public struct Config: Sendable, Hashable {
    /// Keys that open the pad when all of them are held together.
    public var key: Set<PadKey>
    public var indicator: IndicatorStyle
    /// Milliseconds the key is held, without a use of the pad, before the whole pad appears.
    public var padDelay: Int
    /// Taught shapes by name.
    public var shapes: [String: Shape]
    public var everything: Layout
    /// In the order of the app row in the settings window.
    public var apps: [AppLayout]

    public init(
        key: Set<PadKey> = [.command],
        indicator: IndicatorStyle = .pad,
        padDelay: Int = Config.defaultPadDelay,
        shapes: [String: Shape] = [:],
        everything: Layout = Layout(),
        apps: [AppLayout] = []
    ) {
        self.key = key
        self.indicator = indicator
        self.padDelay = padDelay
        self.shapes = shapes
        self.everything = everything
        self.apps = apps
    }
}

extension Config {
    public static let defaultPadDelay = 600
    public static let padDelayRange = 0...5000

    /// Reads and checks a config file.
    public init(data: Data) throws(ConfigError) {
        do {
            self = try JSONDecoder().decode(Config.self, from: data)
        } catch {
            throw ConfigError(error, in: data)
        }
        let problems = problems
        if !problems.isEmpty { throw ConfigError(problems: problems) }
    }

    /// The content of the config file.
    public func fileData() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        return try encoder.encode(self) + Data("\n".utf8)
    }
}

extension Config: Codable {
    private static let version = 1
    private static let schema = "./config.schema.json"

    private enum CodingKeys: String, CodingKey, CaseIterable {
        case schema = "$schema"
        case version, key, indicator, padDelay, shapes, everything, apps
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.strictContainer(keyedBy: CodingKeys.self)
        let version = try container.decode(Int.self, forKey: .version)
        guard version == Self.version else {
            throw DecodingError.dataCorruptedError(
                forKey: .version,
                in: container,
                debugDescription: "expected \(Self.version), found \(version)"
            )
        }
        key = try container.decode(Set<PadKey>.self, forKey: .key)
        indicator = try container.decode(IndicatorStyle.self, forKey: .indicator)
        padDelay = try container.decodeIfPresent(Int.self, forKey: .padDelay) ?? Self.defaultPadDelay
        shapes = try container.decodeIfPresent([String: Shape].self, forKey: .shapes) ?? [:]
        everything = try container.decode(Layout.self, forKey: .everything)
        apps = try container.decodeIfPresent([AppLayout].self, forKey: .apps) ?? []
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(Self.schema, forKey: .schema)
        try container.encode(Self.version, forKey: .version)
        try container.encode(PadKey.allCases.filter(key.contains), forKey: .key)
        try container.encode(indicator, forKey: .indicator)
        try container.encode(padDelay, forKey: .padDelay)
        try container.encode(shapes, forKey: .shapes)
        try container.encode(everything, forKey: .everything)
        try container.encode(apps, forKey: .apps)
    }
}

/// What the screen shows while the pad is in use. The raw value is its name in the config file.
public enum IndicatorStyle: String, Sendable, Hashable, CaseIterable, Codable {
    case small, pad, none

    public var label: String {
        switch self {
        case .small: "Small indicator"
        case .pad: "Whole pad"
        case .none: "Nothing"
        }
    }
}

extension Config {
    /// The config of a first launch.
    public static let initial: Config = {
        do {
            return try Config(data: resource("config.default"))
        } catch {
            preconditionFailure("config.default.json: \(error)")
        }
    }()

    /// JSON Schema of the config file, for completion and checks in an editor.
    public static let schemaFile = resource("config.schema")

    private static func resource(_ name: String) -> Data {
        guard let url = Bundle.module.url(forResource: name, withExtension: "json", subdirectory: "Resources"),
            let data = try? Data(contentsOf: url)
        else { preconditionFailure("\(name).json is not in the bundle") }
        return data
    }
}

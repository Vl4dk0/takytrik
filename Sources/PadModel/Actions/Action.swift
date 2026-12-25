import Foundation

/// What a button, a shape, or one direction of a custom slider does.
///
/// In the config file a named action is a string and any other action is an object with one key:
/// `"edit.copy"`, `{"keys": "cmd+t"}`, `{"text": "Hi"}`, `{"shortcut": "Name"}`, `{"open": "~/Downloads"}`.
public enum Action: Sendable, Hashable {
    case named(NamedAction)
    case keys(KeyStroke)
    case text(String)
    /// Name of a Shortcut in the Shortcuts app.
    case shortcut(String)
    case open(OpenTarget)

    public var label: String {
        switch self {
        case .named(let action): action.label
        case .keys(let stroke): stroke.symbols
        case .text(let text): text
        case .shortcut(let name): name
        case .open(let target): target.label
        }
    }

    /// SF Symbol name.
    public var icon: String {
        switch self {
        case .named(let action): action.icon
        case .keys: "keyboard"
        case .text: "character.cursor.ibeam"
        case .shortcut: "square.2.layers.3d"
        case .open(let target): target.icon
        }
    }
}

extension Action: Codable {
    private enum Keys: String, CodingKey, CaseIterable {
        case keys, text, shortcut, open
    }

    public init(from decoder: any Decoder) throws {
        if let name = try? decoder.singleValueContainer().decode(String.self) {
            guard let action = NamedAction(rawValue: name) else {
                throw decoder.problem("unknown action \"\(name)\"")
            }
            self = .named(action)
            return
        }
        let container = try decoder.strictContainer(keyedBy: Keys.self)
        guard container.allKeys.count == 1, let key = container.allKeys.first else {
            throw decoder.problem("an action has exactly one of: keys, text, shortcut, open")
        }
        let value = try container.decode(String.self, forKey: key)
        guard !value.isEmpty else {
            throw DecodingError.dataCorruptedError(forKey: key, in: container, debugDescription: "must not be empty")
        }
        switch key {
        case .keys: self = .keys(try container.decode(KeyStroke.self, forKey: key))
        case .text: self = .text(value)
        case .shortcut: self = .shortcut(value)
        case .open: self = .open(try container.decode(OpenTarget.self, forKey: key))
        }
    }

    public func encode(to encoder: any Encoder) throws {
        if case .named(let action) = self {
            var container = encoder.singleValueContainer()
            try container.encode(action.rawValue)
            return
        }
        var container = encoder.container(keyedBy: Keys.self)
        switch self {
        case .named: break
        case .keys(let stroke): try container.encode(stroke, forKey: .keys)
        case .text(let text): try container.encode(text, forKey: .text)
        case .shortcut(let name): try container.encode(name, forKey: .shortcut)
        case .open(let target): try container.encode(target, forKey: .open)
        }
    }
}

/// What an open action opens. In the config file it is one string:
/// a bundle ID, a path that starts with `/` or `~`, or a link with a scheme.
public enum OpenTarget: Sendable, Hashable {
    case app(bundleID: String)
    /// A file or folder. A leading `~` is the home folder.
    case path(String)
    case link(URL)

    public init?(_ string: String) {
        if string.hasPrefix("/") || string == "~" || string.hasPrefix("~/") {
            self = .path(string)
        } else if string.contains(":") {
            guard let url = URL(string: string), url.scheme != nil else { return nil }
            self = .link(url)
        } else if string.wholeMatch(of: /[A-Za-z0-9_-]+(\.[A-Za-z0-9_-]+)+/) != nil {
            self = .app(bundleID: string)
        } else {
            return nil
        }
    }

    public var string: String {
        switch self {
        case .app(let bundleID): bundleID
        case .path(let path): path
        case .link(let url): url.absoluteString
        }
    }

    public var label: String {
        switch self {
        case .app(let bundleID): String(bundleID.split(separator: ".").last ?? "App")
        case .path(let path): URL(filePath: path).lastPathComponent
        case .link(let url): url.host() ?? url.absoluteString
        }
    }

    /// SF Symbol name.
    public var icon: String {
        switch self {
        case .app: "app"
        case .path: "folder"
        case .link: "link"
        }
    }
}

extension OpenTarget: Codable {
    public init(from decoder: any Decoder) throws {
        let string = try decoder.singleValueContainer().decode(String.self)
        guard let target = OpenTarget(string) else {
            throw decoder.problem(
                "\"\(string)\" is not a bundle ID, a path that starts with / or ~, or a link such as https://apple.com"
            )
        }
        self = target
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(string)
    }
}

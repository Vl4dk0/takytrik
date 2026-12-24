import Foundation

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

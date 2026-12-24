import Foundation

/// Why a config file cannot be used. Holds every broken rule, or the first mistake in the JSON itself.
public struct ConfigError: Error, Equatable, LocalizedError {
    public let problems: [ConfigProblem]

    public init(problems: [ConfigProblem]) {
        self.problems = problems
    }

    public var errorDescription: String? { problems.map(\.description).joined(separator: "\n") }
}

extension ConfigError {
    init(_ error: any Error, in data: Data) {
        let problem =
            switch error {
            case DecodingError.typeMismatch(let type, let context):
                ConfigProblem(path: Self.path(context.codingPath, in: data), message: "expected \(Self.name(of: type))")
            case DecodingError.valueNotFound(let type, let context):
                ConfigProblem(
                    path: Self.path(context.codingPath, in: data),
                    message: "expected \(Self.name(of: type)), found null"
                )
            case DecodingError.keyNotFound(let key, let context):
                ConfigProblem(
                    path: Self.path(context.codingPath, in: data),
                    message: "missing key \"\(key.stringValue)\""
                )
            case DecodingError.dataCorrupted(let context):
                ConfigProblem(
                    path: Self.path(context.codingPath, in: data),
                    message: Self.syntaxMessage(context.underlyingError) ?? context.debugDescription
                )
            default:
                ConfigProblem(path: "", message: error.localizedDescription)
            }
        problems = [problem]
    }

    /// The parser names the line and column only in the underlying error.
    private static func syntaxMessage(_ error: (any Error)?) -> String? {
        (error as NSError?)?.userInfo[NSDebugDescriptionErrorKey] as? String
    }

    private static func name(of type: any Any.Type) -> String {
        switch type {
        case is String.Type: "a string"
        case is any Numeric.Type: "a number"
        case is Bool.Type: "true or false"
        case is [Any].Type: "a list"
        default: "an object"
        }
    }

    /// Names an app by its bundle ID, because a list position says little in a long file.
    private static func path(_ keys: [any CodingKey], in data: Data) -> String {
        struct Apps: Decodable {
            struct App: Decodable { let app: String? }
            let apps: [App]?
        }
        var path = ""
        for (position, key) in keys.enumerated() {
            if let index = key.intValue {
                let apps =
                    position == 1 && keys[0].stringValue == "apps"
                    ? try? JSONDecoder().decode(Apps.self, from: data) : nil
                path += apps?.apps?[index].app.map(Config.quoted) ?? "[\(index)]"
            } else if key.stringValue.wholeMatch(of: /[A-Za-z$][A-Za-z0-9]*/) != nil {
                path += (path.isEmpty ? "" : ".") + key.stringValue
            } else {
                path += Config.quoted(key.stringValue)
            }
        }
        return path
    }
}

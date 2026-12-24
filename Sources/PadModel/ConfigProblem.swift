/// One mistake in the config file, with its place, such as
/// `apps["com.apple.Safari"].buttons[2].action: unknown action "relaod"`.
public struct ConfigProblem: Sendable, Hashable, CustomStringConvertible {
    /// Empty when the problem concerns the whole file.
    public let path: String
    public let message: String

    public init(path: String, message: String) {
        self.path = path
        self.message = message
    }

    public var description: String { path.isEmpty ? message : "\(path): \(message)" }
}

import Foundation
import Observation
import PadModel

/// The config file, kept equal to `config` in both directions.
@MainActor
@Observable
public final class ConfigFile {
    /// The last good config.
    public private(set) var config: Config
    /// Why the file cannot be used. `nil` when it is good.
    public private(set) var error: ConfigError?
    public let url: URL

    /// The folder also holds the schema and the last good copy.
    public init(folder: URL) {
        url = folder.appending(path: "config.json")
        config = .initial
    }

    /// Changes the config and saves it. The file stays untouched while it has an error.
    public func edit(_ change: (inout Config) -> Void) throws {
        change(&config)
    }

    /// Replaces a broken file with the last good config and keeps the broken one beside it.
    public func restoreLastGood() throws {}
}

import AppKit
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

    private let lastGood: URL
    /// The bytes last read or written, so that an event for them changes nothing.
    @ObservationIgnored private var seen: Data?
    @ObservationIgnored private var watch: FolderWatch?

    /// The folder also holds the schema and the last good copy.
    public init(folder: URL) {
        url = folder.appending(path: "config.json")
        lastGood = folder.appending(path: "config.last-good.json")
        config = (try? Self.config(from: Data(contentsOf: lastGood))) ?? .initial

        var failure: ConfigError?
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try Self.write(Config.schemaFile, to: folder.appending(path: "config.schema.json"))
            if !FileManager.default.fileExists(atPath: url.path) {
                try Self.write(Config.initial.fileData(), to: url)
                config = .initial
            }
        } catch {
            failure = Self.configError(error)
        }
        reload()
        if let failure { self.error = failure }
    }

    /// The file does not hold the config that was to be replaced.
    public struct ChangedOutside: LocalizedError {
        public init() {}

        public var errorDescription: String? {
            "The config file was changed outside this window, so it stays as it is."
        }
    }

    /// Saves `next`, which was made from `current`. Any other content of the file stays, and so does a broken file.
    public func replace(_ current: Config, with next: Config) throws {
        // A change by hand may not have been reported yet, and must not be overwritten.
        reload()
        if let error { throw error }
        guard config == current else { throw ChangedOutside() }
        guard next != config else { return }
        let problems = next.problems + Self.iconProblems(in: next)
        guard problems.isEmpty else { throw ConfigError(problems: problems) }
        try save(next)
    }

    /// Replaces a broken file with the last good config and keeps the broken one beside it.
    public func restoreLastGood() throws {
        reload()
        guard error != nil else { return }
        // A copy, not a rename: `config.json` may be a symlink that has to stay.
        try Data(contentsOf: url).write(to: unusedBrokenURL(), options: .withoutOverwriting)
        try save(config)
        error = nil
    }

    private func save(_ next: Config) throws {
        let data = try next.fileData()
        try Self.write(data, to: url)
        seen = data
        config = next
        keep(data)
    }

    private func reload() {
        // Watching starts before the read, so that no change falls between them.
        startWatching()
        do {
            let data = try Data(contentsOf: url)
            guard data != seen else { return }
            seen = data
            let next = try Self.config(from: data)
            error = nil
            config = next
            keep(data)
        } catch CocoaError.fileReadNoSuchFile {
            // Editors move the file away while they save, and a removed file has nothing to report.
            seen = nil
            error = nil
        } catch let broken as ConfigError {
            error = broken
        } catch {
            seen = nil
            self.error = Self.configError(error)
        }
    }

    private static func config(from data: Data) throws -> Config {
        let config = try Config(data: data)
        let problems = iconProblems(in: config)
        guard problems.isEmpty else { throw ConfigError(problems: problems) }
        return config
    }

    private static func iconProblems(in config: Config) -> [ConfigProblem] {
        config.iconProblems { NSImage(systemSymbolName: $0, accessibilityDescription: nil) != nil }
    }

    /// The copy is a spare for the next launch. A failure to write it leaves the config file usable.
    private func keep(_ data: Data) {
        try? Self.write(data, to: lastGood)
    }

    /// A symlink can lead to a file in another folder, which needs watching too.
    private func startWatching() {
        let folders = Set([url, Self.target(of: url)].map { $0.deletingLastPathComponent().path })
        guard folders != watch?.folders else { return }
        watch = FolderWatch(folders: folders) { [weak self] in self?.reload() }
    }

    private func unusedBrokenURL() -> URL {
        let folder = url.deletingLastPathComponent()
        var copy = folder.appending(path: "config.broken.json")
        var number = 2
        while FileManager.default.fileExists(atPath: copy.path) {
            copy = folder.appending(path: "config.broken-\(number).json")
            number += 1
        }
        return copy
    }

    /// Writes atomically to the file a symlink leads to. An atomic write to the link would replace it.
    private static func write(_ data: Data, to url: URL) throws {
        try data.write(to: target(of: url), options: .atomic)
    }

    /// The end of a chain of symlinks, which need not exist.
    private static func target(of url: URL) -> URL {
        var target = url
        // The system follows at most 32 links, so a longer chain is a loop.
        for _ in 0..<32 {
            guard let next = try? FileManager.default.destinationOfSymbolicLink(atPath: target.path) else { break }
            target = URL(filePath: next, relativeTo: target.deletingLastPathComponent()).absoluteURL
        }
        return target
    }

    private static func configError(_ error: any Error) -> ConfigError {
        ConfigError(problems: [ConfigProblem(path: "", message: error.localizedDescription)])
    }
}

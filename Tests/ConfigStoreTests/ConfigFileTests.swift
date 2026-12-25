import ConfigStore
import Foundation
import PadModel
import Testing

private func temporaryFolder() throws -> URL {
    let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    return folder
}

private func contents(_ indicator: IndicatorStyle) throws -> Data {
    var config = Config.initial
    config.indicator = indicator
    return try config.fileData()
}

/// The file system reports a change after a delay.
@MainActor
private func expectSoon(_ condition: () -> Bool, sourceLocation: SourceLocation = #_sourceLocation) async throws {
    let deadline = ContinuousClock.now + .seconds(5)
    while !condition(), ContinuousClock.now < deadline {
        try await Task.sleep(for: .milliseconds(20))
    }
    #expect(condition(), sourceLocation: sourceLocation)
}

@MainActor
@Test func firstLaunchWritesTheFilesAndHandEditsApply() async throws {
    let folder = try temporaryFolder()
    let file = ConfigFile(folder: folder)
    #expect(file.error == nil)
    #expect(try Config(data: Data(contentsOf: file.url)) == .initial)
    #expect(try Data(contentsOf: folder.appending(path: "config.schema.json")) == Config.schemaFile)

    try contents(.pad).write(to: file.url)
    try await expectSoon { file.config.indicator == .pad }

    try contents(.none).write(to: file.url, options: .atomic)
    try await expectSoon { file.config.indicator == .none }

    let broken = Data("{ \"version\": 1,".utf8)
    try broken.write(to: file.url)
    try await expectSoon { file.error != nil }
    #expect(file.config.indicator == .none)
    #expect(try Data(contentsOf: file.url) == broken)

    try contents(.small).write(to: file.url)
    try await expectSoon { file.error == nil && file.config.indicator == .small }
}

@MainActor
@Test func anUnknownIconIsAnErrorWithItsPlace() throws {
    let folder = try temporaryFolder()
    var config = Config.initial
    config.apps[0].layout.buttons?[1].customIcon = "no.such.symbol"
    let slider = CustomSlider(decrease: .named(.undo), increase: .named(.redo), icon: "star")
    config.everything.bottom = .set(.custom(slider))
    try config.fileData().write(to: folder.appending(path: "config.json"))
    #expect(
        ConfigFile(folder: folder).error?.problems == [
            ConfigProblem(
                path: #"apps["com.anthropic.claudefordesktop"].buttons[1].icon"#,
                message: #"no SF Symbol has the name "no.such.symbol""#)
        ])
}

@MainActor
@Test func symlinkedFileStaysALinkAndIsWatched() async throws {
    let folder = try temporaryFolder()
    let dotfile = try temporaryFolder().appending(path: "trackpad.json")
    try contents(.small).write(to: dotfile)
    let link = folder.appending(path: "config.json")
    try FileManager.default.createSymbolicLink(at: link, withDestinationURL: dotfile)
    let file = ConfigFile(folder: folder)

    var edited = file.config
    edited.indicator = .pad
    try file.replace(file.config, with: edited)
    #expect(try FileManager.default.destinationOfSymbolicLink(atPath: link.path) == dotfile.path)
    #expect(try Config(data: Data(contentsOf: dotfile)).indicator == .pad)

    try contents(.none).write(to: dotfile, options: .atomic)
    try await expectSoon { file.config.indicator == .none }
}

@MainActor
@Test func brokenFileIsKeptUntilRestore() throws {
    let folder = try temporaryFolder()
    let url = folder.appending(path: "config.json")
    try contents(.pad).write(to: url)
    _ = ConfigFile(folder: folder)
    let broken = Data("{ \"version\": 1,".utf8)
    try broken.write(to: url)

    let file = ConfigFile(folder: folder)
    #expect(file.config.indicator == .pad)
    #expect(file.error != nil)
    #expect(throws: ConfigError.self) { try file.replace(file.config, with: .initial) }
    #expect(try Data(contentsOf: url) == broken)

    try file.restoreLastGood()
    #expect(file.error == nil)
    #expect(try Config(data: Data(contentsOf: url)) == file.config)
    #expect(try Data(contentsOf: folder.appending(path: "config.broken.json")) == broken)
}

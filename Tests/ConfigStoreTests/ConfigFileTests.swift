import ConfigStore
import Foundation
import PadModel
import Testing

@MainActor
@Test func firstLaunchHasTheInitialConfig() {
    let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    #expect(ConfigFile(folder: folder).config == .initial)
}

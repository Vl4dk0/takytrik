import ConfigStore
import Observation
import PadModel

/// What the settings window shows, and the one way it writes the config.
@Observable
final class SettingsModel {
    enum Tab {
        case pad, shapes, general
    }

    /// The part of the pad that the inspector edits.
    enum Part: Hashable {
        /// Position in the row, from the left.
        case button(Int)
        case slider(PadModel.Edge)
        case shapes
    }

    let file: ConfigFile
    var tab = Tab.pad
    var part: Part?
    /// Why the last write failed.
    var failure: String?
    private var chosenApp: String?

    init(file: ConfigFile) {
        self.file = file
    }

    var config: Config { file.config }

    /// Bundle ID of the edited layout. `nil` is Everything, also after an edit by hand removed the app.
    var app: String? {
        get { config.apps.contains { $0.app == chosenApp } ? chosenApp : nil }
        set {
            chosenApp = newValue
            part = nil
        }
    }

    var isReadOnly: Bool { file.error != nil }

    func edit(_ change: (inout Config) -> Void) {
        attempt { try file.edit(change) }
    }

    func restoreLastGood() {
        attempt { try file.restoreLastGood() }
    }

    private func attempt(_ write: () throws -> Void) {
        do {
            try write()
        } catch {
            failure = error.localizedDescription
        }
    }
}

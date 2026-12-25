import ConfigStore
import Observation
import PadModel

/// What the settings window shows, and the one way it writes the config.
@Observable
public final class SettingsModel {
    enum Tab {
        case pad, shapes, general
    }

    let file: ConfigFile
    var tab = Tab.pad
    /// The part of the pad that the inspector edits.
    var selection: PadGeometry.Zone?
    /// Why the last write failed.
    var failure: String?
    var notice: Notice?
    private var chosenApp: String?
    private var history = EditHistory()

    public init(file: ConfigFile) {
        self.file = file
    }

    var config: Config { file.config }

    /// Bundle ID of the edited layout. `nil` is Everything, also after an edit by hand removed the app.
    var app: String? {
        get { config.apps.contains { $0.app == chosenApp } ? chosenApp : nil }
        set {
            chosenApp = newValue
            selection = nil
        }
    }

    var isReadOnly: Bool { file.error != nil }

    /// The edit that an undo takes back. `nil` when the file holds something else, such as a change by hand.
    var undoableEdit: Edit? { isReadOnly ? nil : history.undoable(in: config) }
    var redoableEdit: Edit? { isReadOnly ? nil : history.redoable(in: config) }

    /// `name` completes "Undo …" in the menu. `end` is what the window shows after the edit, if that is another place.
    /// `notice` tells about an edit that takes something away. `isTyping` joins the edit with the one before it when
    /// both have the same name and place.
    func edit(
        _ name: String,
        endingAt end: Edit.Place? = nil,
        notice: String? = nil,
        isTyping: Bool = false,
        _ change: (inout Config) -> Void
    ) {
        report {
            if try save(name, endingAt: end ?? place, isTyping: isTyping, change), let notice {
                self.notice = Notice(text: notice, offersUndo: true)
            }
        }
    }

    /// Asks the user something, such as in a file panel, and passes on the answer. The config can change while the
    /// question is open. The answer then belongs to a part that may be gone or be another one, so it is refused.
    func ask<Answer>(_ question: () -> Answer?, then use: (Answer) -> Void) {
        let asked = config
        guard let answer = question() else { return }
        if config == asked {
            use(answer)
        } else {
            report { throw ConfigFile.ChangedOutside() }
        }
    }

    /// Throws when the shape was not saved, so that the caller keeps the samples.
    func teach(_ name: String, _ samples: [Stroke]) throws {
        notice = nil
        try save("Teach \(name)", endingAt: place) { $0.shapes[name] = Shape(samples: samples) }
    }

    func undo() {
        guard let edit = undoableEdit else { return }
        report {
            try file.replace(edit.after, with: edit.before)
            history.stepBack()
            show(edit.start)
        }
    }

    func redo() {
        guard let edit = redoableEdit else { return }
        report {
            try file.replace(edit.before, with: edit.after)
            history.stepForward()
            show(edit.end)
        }
    }

    func restoreLastGood() {
        report { try file.restoreLastGood() }
    }

    private var place: Edit.Place { Edit.Place(tab: tab, app: app, selection: selection) }

    private func show(_ place: Edit.Place) {
        tab = place.tab
        app = place.app
        selection = place.selection
    }

    /// Returns whether the config is another one afterwards.
    @discardableResult
    private func save(
        _ name: String, endingAt end: Edit.Place, isTyping: Bool = false, _ change: (inout Config) -> Void
    ) throws -> Bool {
        var after = config
        change(&after)
        let edit = Edit(name: name, before: config, after: after, start: place, end: end)
        try file.replace(edit.before, with: after)
        show(end)
        guard edit.before != after else { return false }
        history.record(edit, isTyping: isTyping)
        return true
    }

    /// Tells the user why a write did not happen.
    private func report(_ write: () throws -> Void) {
        notice = nil
        do {
            try write()
        } catch let error as ConfigFile.ChangedOutside {
            notice = Notice(text: error.localizedDescription)
        } catch {
            failure = error.localizedDescription
        }
    }
}

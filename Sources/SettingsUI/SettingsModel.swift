import ConfigStore
import Observation
import PadModel

/// What the settings window shows, and the one way it writes the config.
@Observable
public final class SettingsModel {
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
            part = nil
        }
    }

    var isReadOnly: Bool { file.error != nil }

    /// The edit that an undo takes back. `nil` when the file holds something else, such as a change by hand.
    var undoableEdit: Edit? { isReadOnly ? nil : history.undoable(in: config) }
    var redoableEdit: Edit? { isReadOnly ? nil : history.redoable(in: config) }

    /// `name` completes "Undo …" in the menu. `notice` tells about an edit that takes something away.
    /// `isTyping` joins the edit with the one before it when both have the same name and place.
    func edit(
        _ name: String = "Change Settings",
        notice: String? = nil,
        isTyping: Bool = false,
        _ change: (inout Config) -> Void
    ) {
        self.notice = nil
        let place = Edit.Place(tab: tab, app: app, part: part)
        var before = config
        let isSaved = attempt {
            try file.edit { config in
                before = config
                change(&config)
            }
        }
        guard isSaved, before != config else { return }
        history.record(Edit(name: name, place: place, before: before, after: config), isTyping: isTyping)
        self.notice = notice.map { Notice(text: $0, offersUndo: true) }
    }

    func undo() {
        guard let edit = undoableEdit, replace(edit.after, with: edit.before) else { return }
        history.stepBack()
        show(edit.place)
        part = edit.place.part
    }

    func redo() {
        guard let edit = redoableEdit, replace(edit.before, with: edit.after) else { return }
        history.stepForward()
        show(edit.place)
    }

    func restoreLastGood() {
        attempt { try file.restoreLastGood() }
    }

    private func show(_ place: Edit.Place) {
        tab = place.tab
        app = place.app
    }

    /// The file can hold a change by hand that has not been reported. Such a change stays.
    private func replace(_ expected: Config, with next: Config) -> Bool {
        notice = nil
        var isExpected = false
        let isSaved = attempt {
            try file.edit { config in
                isExpected = config == expected
                if isExpected { config = next }
            }
        }
        if isSaved, !isExpected {
            notice = Notice(text: "The config file was changed outside this window, so it stays as it is.")
        }
        return isSaved && isExpected
    }

    @discardableResult
    private func attempt(_ write: () throws -> Void) -> Bool {
        do {
            try write()
            return true
        } catch {
            failure = error.localizedDescription
            return false
        }
    }
}

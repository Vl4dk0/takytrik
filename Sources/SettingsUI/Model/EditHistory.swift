import PadModel

/// The edits of the settings window. A step is available only while the config is the one that the step left.
struct EditHistory {
    private var done: [Edit] = []
    private var undone: [Edit] = []

    func undoable(in config: Config) -> Edit? {
        done.last.flatMap { $0.after == config ? $0 : nil }
    }

    func redoable(in config: Config) -> Edit? {
        undone.last.flatMap { $0.before == config ? $0 : nil }
    }

    mutating func record(_ edit: Edit, isTyping: Bool) {
        undone = []
        // A change by hand lies between, and no earlier step can go past it.
        if let last = done.last, last.after != edit.before { done = [] }
        if isTyping, let last = done.last, last.name == edit.name, last.start == edit.start {
            done[done.count - 1] = Edit(
                name: last.name, before: last.before, after: edit.after, start: last.start, end: edit.end)
        } else {
            done.append(edit)
        }
    }

    mutating func stepBack() {
        undone.append(done.removeLast())
    }

    mutating func stepForward() {
        done.append(undone.removeLast())
    }
}

/// One change of the config, with the places in the window before and after it.
struct Edit {
    struct Place: Hashable {
        let tab: SettingsModel.Tab
        let app: String?
        let selection: PadGeometry.Zone?
    }

    let name: String
    let before: Config
    let after: Config
    let start: Place
    let end: Place
}

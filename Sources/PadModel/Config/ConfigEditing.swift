/// The changes the settings window makes. `app` is a bundle ID, and `nil` is Everything.
extension Config {
    public mutating func updateLayout(for app: String?, _ change: (inout Layout) -> Void) {
        if let index = apps.firstIndex(where: { $0.app == app }) {
            change(&apps[index].layout)
        } else if app == nil {
            change(&everything)
        }
    }

    public mutating func addApp(_ bundleID: String) {
        if !apps.contains(where: { $0.app == bundleID }) {
            apps.append(AppLayout(app: bundleID))
        }
    }

    public mutating func removeApp(_ bundleID: String) {
        apps.removeAll { $0.app == bundleID }
    }

    /// Gives the layout its own row, as a changed copy of the row it shows.
    public mutating func updateRow(for app: String?, _ change: (inout [PadButton]) -> Void) {
        var row = resolved(for: app).buttons
        change(&row)
        if row.count > Layout.maxSizedButtons {
            for index in row.indices {
                row[index].width = nil
            }
        }
        updateLayout(for: app) { $0.buttons = row }
    }

    /// `nil` turns the shape off. Everything has nothing to switch off, so it drops the name.
    public mutating func setShapeAction(_ action: Action?, named name: String, for app: String?) {
        let slot: Slot<Action> = action.map(Slot.set) ?? (app == nil ? .inherit : .off)
        updateLayout(for: app) { $0[shape: name] = slot }
    }

    /// Moves the samples and every action to the new name. A name that a shape has is not taken over.
    public mutating func renameShape(_ name: String, to newName: String) {
        guard let shape = shapes[name], shapes[newName] == nil else { return }
        shapes[newName] = shape
        shapes[name] = nil
        everything.renameShape(name, to: newName)
        for index in apps.indices {
            apps[index].layout.renameShape(name, to: newName)
        }
    }

    /// A layout must not name a shape that does not exist.
    public mutating func removeShape(_ name: String) {
        shapes[name] = nil
        everything[shape: name] = .inherit
        for index in apps.indices {
            apps[index].layout[shape: name] = .inherit
        }
    }
}

extension Layout {
    fileprivate mutating func renameShape(_ name: String, to newName: String) {
        self[shape: newName] = self[shape: name]
        self[shape: name] = .inherit
    }
}

extension [PadButton] {
    public mutating func move(from source: Int, to target: Int) {
        insert(remove(at: source), at: target)
    }
}

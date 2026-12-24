import PadModel

/// The changes the settings window makes. `app` is a bundle ID, and `nil` is Everything.
extension Config {
    func layout(for app: String?) -> Layout {
        apps.first { $0.app == app }?.layout ?? everything
    }

    mutating func updateLayout(for app: String?, _ change: (inout Layout) -> Void) {
        if let index = apps.firstIndex(where: { $0.app == app }) {
            change(&apps[index].layout)
        } else if app == nil {
            change(&everything)
        }
    }

    mutating func addApp(_ bundleID: String) {
        if !apps.contains(where: { $0.app == bundleID }) {
            apps.append(AppLayout(app: bundleID))
        }
    }

    mutating func removeApp(_ bundleID: String) {
        apps.removeAll { $0.app == bundleID }
    }

    /// The row that the layout shows, its own or the one of Everything.
    func row(for app: String?) -> [PadButton] {
        layout(for: app).buttons ?? everything.buttons ?? []
    }

    /// Gives the layout its own row, as a changed copy of the row it shows.
    mutating func updateRow(for app: String?, _ change: (inout [PadButton]) -> Void) {
        var row = row(for: app)
        change(&row)
        if row.count > Layout.maxSizedButtons {
            for index in row.indices {
                row[index].width = nil
            }
        }
        updateLayout(for: app) { $0.buttons = row }
    }

    /// Copies what Everything does into the app layout, so that it can differ.
    mutating func overrideSlider(_ edge: PadModel.Edge, for app: String) {
        let base: Slot<PadModel.Slider> =
            if case .set(let slider) = everything[edge] { .set(slider) } else { .off }
        updateLayout(for: app) { $0[edge] = base }
    }

    mutating func overrideShape(_ name: String, for app: String) {
        let base: Slot<Action> =
            if case .set(let action) = everything[shape: name] { .set(action) } else { .off }
        updateLayout(for: app) { $0[shape: name] = base }
    }

    /// `nil` turns the shape off. Everything has nothing to switch off, so it drops the name.
    mutating func setShapeAction(_ action: Action?, named name: String, for app: String?) {
        let slot: Slot<Action> = action.map(Slot.set) ?? (app == nil ? .inherit : .off)
        updateLayout(for: app) { $0[shape: name] = slot }
    }

    /// A layout must not name a shape that does not exist.
    mutating func removeShape(_ name: String) {
        shapes[name] = nil
        everything[shape: name] = .inherit
        for index in apps.indices {
            apps[index].layout[shape: name] = .inherit
        }
    }
}

import PadModel

/// The edits of the Pad tab. Each one changes a single part of the chosen layout.
extension SettingsModel {
    func addButton(_ action: Action) {
        let index = config.resolved(for: app).buttons.count
        edit("Add \(action.label)", endingAt: padTab(selecting: .button(index))) {
            $0.updateRow(for: app) { $0.append(PadButton(action)) }
        }
    }

    func changeButton(
        _ index: Int, _ property: String, isTyping: Bool = false, _ change: (inout PadButton) -> Void
    ) {
        edit("Change \(property)", isTyping: isTyping) { $0.updateRow(for: app) { change(&$0[index]) } }
    }

    func moveButton(from source: Int, to target: Int) {
        let label = config.resolved(for: app).buttons[source].label
        edit("Move \(label)", endingAt: padTab(selecting: .button(target))) {
            $0.updateRow(for: app) { $0.move(from: source, to: target) }
        }
    }

    func removeButton(_ index: Int) {
        let label = config.resolved(for: app).buttons[index].label
        edit("Remove \(label)", endingAt: padTab(), notice: "Removed \(label).") {
            $0.updateRow(for: app) { $0.remove(at: index) }
        }
    }

    func setSlider(_ edge: PadModel.Edge, _ slider: PadModel.Slider, isTyping: Bool = false) {
        edit("Change \(edge.title)", endingAt: padTab(selecting: .slider(edge)), isTyping: isTyping) {
            $0.updateLayout(for: app) { $0[edge] = .set(slider) }
        }
    }

    func removeSlider(_ edge: PadModel.Edge) {
        edit("Remove \(edge.title)", endingAt: padTab(), notice: "Removed the \(edge.title.lowercased()).") {
            $0.updateLayout(for: app) { $0[edge] = .off }
        }
    }

    /// Removes the selected button or slider. The drawing area always stays.
    func removeSelection() {
        let layout = config.resolved(for: app)
        switch selection {
        case .button(let index) where index < layout.buttons.count: removeButton(index)
        case .slider(let edge) where layout.sliders[edge] != nil: removeSlider(edge)
        default: break
        }
    }

    func useButtonsOfEverything() {
        edit(
            "Use the Buttons of Everything", endingAt: padTab(), notice: "The buttons come from Everything."
        ) {
            $0.updateLayout(for: app) { $0.buttons = nil }
        }
    }

    func useSliderOfEverything(_ edge: PadModel.Edge) {
        edit(
            "Use the Slider of Everything", endingAt: padTab(),
            notice: "The \(edge.title.lowercased()) comes from Everything."
        ) {
            $0.updateLayout(for: app) { $0[edge] = .inherit }
        }
    }

    func addApp(_ app: AppInfo) {
        edit("Add \(app.name)", endingAt: Edit.Place(tab: .pad, app: app.id, selection: nil)) { $0.addApp(app.id) }
    }

    func removeApp(_ app: AppInfo) {
        edit("Remove \(app.name)", notice: "Removed the layout of \(app.name).") { $0.removeApp(app.id) }
    }

    /// The chosen layout, with another part selected or none.
    private func padTab(selecting zone: PadGeometry.Zone? = nil) -> Edit.Place {
        Edit.Place(tab: .pad, app: app, selection: zone)
    }
}

extension PadModel.Edge {
    var title: String { "\(rawValue.capitalized) Slider" }
}

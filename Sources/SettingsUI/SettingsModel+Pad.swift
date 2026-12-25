import PadModel

/// The edits of the Pad tab. Each one changes a single part of the chosen layout.
extension SettingsModel {
    func select(_ zone: PadGeometry.Zone) {
        part =
            switch zone {
            case .button(let index): .button(index)
            case .slider(let edge): .slider(edge)
            case .middle: .shapes
            }
    }

    var selectedZone: PadGeometry.Zone? {
        switch part {
        case .button(let index): .button(index)
        case .slider(let edge): .slider(edge)
        case .shapes: .middle
        case nil: nil
        }
    }

    func addButton(_ action: Action) {
        let app = app
        let index = config.resolved(for: app).buttons.count
        edit("Add \(action.label)") { $0.updateRow(for: app) { $0.append(PadButton(action)) } }
        part = .button(index)
    }

    func changeButton(
        _ index: Int, _ property: String, isTyping: Bool = false, _ change: (inout PadButton) -> Void
    ) {
        edit("Change \(property)", isTyping: isTyping) { $0.updateRow(for: app) { change(&$0[index]) } }
    }

    func moveButton(from source: Int, to target: Int) {
        let app = app
        edit("Move \(config.resolved(for: app).buttons[source].label)") {
            $0.updateRow(for: app) { $0.move(from: source, to: target) }
        }
        part = .button(target)
    }

    func removeButton(_ index: Int) {
        let app = app
        let label = config.resolved(for: app).buttons[index].label
        edit("Remove \(label)", notice: "Removed \(label).") { $0.updateRow(for: app) { $0.remove(at: index) } }
        part = nil
    }

    func setSlider(_ edge: PadModel.Edge, _ slider: PadModel.Slider, isTyping: Bool = false) {
        let app = app
        edit("Change \(edge.title)", isTyping: isTyping) { $0.updateLayout(for: app) { $0[edge] = .set(slider) } }
        part = .slider(edge)
    }

    func removeSlider(_ edge: PadModel.Edge) {
        let app = app
        let title = edge.title
        edit("Remove \(title)", notice: "Removed the \(title.lowercased()).") {
            $0.updateLayout(for: app) { $0[edge] = .off }
        }
        part = nil
    }

    /// Removes the selected button or slider. The drawing area always stays.
    func removeSelection() {
        switch part {
        case .button(let index) where index < config.resolved(for: app).buttons.count: removeButton(index)
        case .slider(let edge) where config.resolved(for: app).sliders[edge] != nil: removeSlider(edge)
        default: break
        }
    }

    func useButtonsOfEverything() {
        let app = app
        edit("Use the Buttons of Everything", notice: "The buttons come from Everything.") {
            $0.updateLayout(for: app) { $0.buttons = nil }
        }
        part = nil
    }

    func useSliderOfEverything(_ edge: PadModel.Edge) {
        let app = app
        edit("Use the Slider of Everything", notice: "The \(edge.title.lowercased()) comes from Everything.") {
            $0.updateLayout(for: app) { $0[edge] = .inherit }
        }
        part = nil
    }

    func removeApp(_ app: AppInfo) {
        edit("Remove \(app.name)", notice: "Removed the layout of \(app.name).") { $0.removeApp(app.id) }
    }
}

extension PadModel.Edge {
    var title: String { "\(rawValue.capitalized) Slider" }
}

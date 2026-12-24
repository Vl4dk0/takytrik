import PadModel
import SwiftUI

/// Chooses what a shape does in a layout: an action, nothing, or in an app the same as in Everything.
struct ShapeActionField: View {
    let model: SettingsModel
    let shape: String
    /// Bundle ID of the layout, or `nil` for Everything.
    let app: String?

    var body: some View {
        let layout = model.config.resolved(for: app)
        ActionField(action: layout.shapes.first { $0.name == shape }?.action, options: options) { set($0) }
    }

    private var options: [ActionOption] {
        let own = model.config.layout(for: app)[shape: shape]
        let isInherited = app != nil && own == .inherit
        let isOff = if case .set = own { false } else { !isInherited }
        var options = [ActionOption(label: "No Action", icon: "nosign", isCurrent: isOff) { set(nil) }]
        if app != nil {
            let base = model.config.resolved(for: nil).shapes.first { $0.name == shape }?.action
            options.append(
                ActionOption(
                    label: "Same as Everything (\(base?.label ?? "No Action"))",
                    icon: "square.grid.2x2",
                    isCurrent: isInherited,
                    choose: inherit
                )
            )
        }
        return options
    }

    private func set(_ action: Action?) {
        model.edit("Change \(shape)") { $0.setShapeAction(action, named: shape, for: app) }
    }

    private func inherit() {
        model.edit("Change \(shape)") { $0.updateLayout(for: app) { $0[shape: shape] = .inherit } }
    }
}

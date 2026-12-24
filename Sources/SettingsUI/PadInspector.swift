import SwiftUI

struct PadInspector: View {
    let model: SettingsModel

    var body: some View {
        switch model.part {
        case .button(let index) where index < model.config.row(for: model.app).count:
            ButtonInspector(model: model, index: index)
                .id("\(model.app ?? "") \(index)")
        case .slider(let edge):
            SliderInspector(model: model, edge: edge)
                .id("\(model.app ?? "") \(edge.rawValue)")
        case .shapes:
            ShapesInspector(model: model)
        default:
            Text("Click a part of the pad to change it.")
                .foregroundStyle(.secondary)
        }
    }
}

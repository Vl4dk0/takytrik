import SwiftUI

struct PadInspector: View {
    let model: SettingsModel

    var body: some View {
        let app = model.app
        let layout = model.config.resolved(for: app)
        Form {
            switch model.selection {
            case .button(let index) where index < layout.buttons.count:
                ButtonInspector(model: model, index: index, row: layout.buttons)
                    .id("\(app ?? "") \(index)")
            case .slider(let edge):
                if let slider = layout.sliders[edge] {
                    SliderInspector(model: model, edge: edge, slider: slider)
                        .id("\(app ?? "") \(edge.rawValue)")
                } else {
                    LayoutInspector(model: model)
                }
            case .middle:
                ShapesInspector(model: model)
            default:
                LayoutInspector(model: model)
            }
        }
        .formStyle(.grouped)
        .scrollContentBackground(.hidden)
        .contentMargins(.top, 0, for: .scrollContent)
    }
}

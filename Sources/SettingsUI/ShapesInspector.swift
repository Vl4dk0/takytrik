import PadModel
import SwiftUI

/// What each shape does in the edited layout.
struct ShapesInspector: View {
    let model: SettingsModel

    var body: some View {
        let layout = model.config.resolved(for: model.app)
        VStack(alignment: .leading, spacing: 12) {
            Text("Shapes").font(.headline)
            if layout.shapes.isEmpty {
                Text("No shapes are taught.").foregroundStyle(.secondary)
            }
            ForEach(layout.shapes, id: \.name) { shape in
                ShapeActionRow(model: model, shape: shape)
                Divider()
            }
            Button("Teach a Shape", systemImage: "scribble") { model.tab = .shapes }
        }
    }
}

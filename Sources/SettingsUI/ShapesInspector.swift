import SwiftUI

/// What each shape does in the edited layout.
struct ShapesInspector: View {
    let model: SettingsModel

    var body: some View {
        let shapes = model.config.resolved(for: model.app).shapes
        Section("Shapes") {
            Text(shapes.isEmpty ? "No shapes are taught." : "Draw a shape in the middle of the pad to run its action.")
                .foregroundStyle(.secondary)
            ForEach(shapes, id: \.name) { shape in
                ShapeActionRow(model: model, shape: shape)
            }
            Button("Teach a Shape", systemImage: "scribble") { model.tab = .shapes }
        }
    }
}

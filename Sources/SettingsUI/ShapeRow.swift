import PadModel
import SwiftUI

/// A taught shape in the Shapes tab, with what it does in Everything.
struct ShapeRow: View {
    let model: SettingsModel
    let shape: ResolvedShape
    let addExamples: () -> Void
    let startOver: () -> Void
    let delete: () -> Void

    /// The name in the text field. `nil` while the name is not edited.
    @State private var draft: String?

    var body: some View {
        HStack(spacing: 16) {
            ShapePreview(samples: Array(shape.samples.prefix(1)))
                .frame(width: 72, height: 52)
            ShapeNameField(model: model, shape: shape.name, draft: $draft)
                .frame(width: 180, alignment: .leading)
            Text("In Everything").foregroundStyle(.secondary)
            ShapeActionField(model: model, shape: shape.name, app: nil)
            Spacer()
            Button("Add Examples", action: addExamples)
                .help("Keeps the examples of this shape and adds more")
            Button("Start Over", action: startOver)
                .help("Replaces all examples of this shape with new ones")
            Button("Delete", systemImage: "trash", role: .destructive, action: delete)
                .labelStyle(.iconOnly)
        }
        .padding(.vertical, 4)
        .contentShape(.rect)
        .contextMenu {
            Button("Rename", systemImage: "pencil") { draft = shape.name }
        }
    }
}

import PadModel
import SwiftUI

struct ShapesTab: View {
    let model: SettingsModel
    let teacher: ShapeTeacher

    @State private var lesson: Lesson?
    @State private var removal: String?

    var body: some View {
        VStack(alignment: .leading) {
            List(model.config.resolved(for: nil).shapes, id: \.name) { shape in
                ShapeRow(
                    model: model,
                    shape: shape,
                    addExamples: { lesson = .addExamples(shape.name) },
                    startOver: { lesson = .startOver(shape.name) },
                    delete: { removal = shape.name }
                )
            }
            Button("New Shape", systemImage: "plus") { lesson = .newShape }
        }
        .padding()
        // Before the sheet, which stays usable when the file breaks while it is open.
        .disabled(model.isReadOnly)
        .sheet(item: $lesson) { lesson in
            TeachSheet(model: model, teacher: teacher, lesson: lesson)
        }
        .confirmationDialog("Delete the shape \(removal ?? "")?", isPresented: $removal.isPresent, presenting: removal)
        {
            name in
            Button("Delete Shape", role: .destructive) {
                model.edit("Delete \(name)", notice: "Deleted \(name).") { $0.removeShape(name) }
            }
        } message: { _ in
            Text("Its actions in all layouts are removed too.")
        }
    }
}

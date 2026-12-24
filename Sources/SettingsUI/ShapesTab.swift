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
                HStack(spacing: 16) {
                    ShapePreview(samples: Array(shape.samples.prefix(1)))
                        .frame(width: 72, height: 52)
                    Text(shape.name)
                        .bold()
                        .frame(width: 140, alignment: .leading)
                    Text("In Everything").foregroundStyle(.secondary)
                    ActionField(action: shape.action) { action in
                        model.edit { $0.setShapeAction(action, named: shape.name, for: nil) }
                    }
                    Spacer()
                    Button("Teach Again") { lesson = Lesson(replacing: shape.name) }
                    Button("Delete", systemImage: "trash", role: .destructive) { removal = shape.name }
                        .labelStyle(.iconOnly)
                }
                .padding(.vertical, 4)
            }
            Button("New Shape", systemImage: "plus") { lesson = Lesson(replacing: nil) }
        }
        .padding()
        .sheet(item: $lesson) { lesson in
            TeachSheet(model: model, teacher: teacher, replacing: lesson.replacing)
        }
        .confirmationDialog("Delete the shape \(removal ?? "")?", isPresented: $removal.isPresent, presenting: removal)
        {
            name in
            Button("Delete Shape", role: .destructive) {
                model.edit { $0.removeShape(name) }
            }
        } message: { _ in
            Text("Its actions in all layouts are removed too.")
        }
    }
}

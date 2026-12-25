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

/// The name of a shape, edited in place. Return or leaving the field saves it, and Escape drops the edit.
struct ShapeNameField: View {
    let model: SettingsModel
    let shape: String
    @Binding var draft: String?

    @FocusState private var isFocused: Bool
    @State private var isHovered = false

    var body: some View {
        if let draft {
            VStack(alignment: .leading, spacing: 2) {
                TextField("Name", text: $draft.fieldText)
                    .textFieldStyle(.roundedBorder)
                    .focused($isFocused)
                    .onAppear { isFocused = true }
                    .onChange(of: isFocused) { if !isFocused { save() } }
                    // Return ends the editing, also of a name that is refused.
                    .onSubmit { if isTaken(draft) { isFocused = true } else { save() } }
                    .onExitCommand { self.draft = nil }
                    .modifier(ClickAwayEndsEditing())
                if isTaken(draft) {
                    Text("A shape with this name exists.")
                        .font(.caption)
                        .foregroundStyle(.red)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        } else {
            Button {
                draft = shape
            } label: {
                HStack {
                    Text(shape).bold()
                    Image(systemName: "pencil")
                        .foregroundStyle(.secondary)
                        .opacity(isHovered ? 1 : 0)
                        .accessibilityHidden(true)
                }
                .padding(4)
                .background(isHovered ? AnyShapeStyle(.quaternary) : AnyShapeStyle(.clear), in: .rect(cornerRadius: 6))
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .onHover { isHovered = $0 }
            .help("Rename")
            .accessibilityHint("Renames the shape")
        }
    }

    private func isTaken(_ text: String) -> Bool {
        let name = text.trimmingCharacters(in: .whitespaces)
        return name != shape && model.config.shapes[name] != nil
    }

    /// A taken name stays in the field with its message. An empty one keeps the name of the shape.
    private func save() {
        guard let name = draft?.trimmingCharacters(in: .whitespaces), !isTaken(name) else { return }
        draft = nil
        guard !name.isEmpty, name != shape else { return }
        model.edit("Rename \(shape)") { $0.renameShape(shape, to: name) }
    }
}

/// Strokes scaled together into the view, with a dot where the first one starts.
struct ShapePreview: View {
    let samples: [Stroke]

    var body: some View {
        Canvas { context, size in
            let points = samples.flatMap(\.points)
            guard let first = points.first else { return }
            let bounds = points.reduce(CGRect(origin: first, size: .zero)) {
                $0.union(CGRect(origin: $1, size: .zero))
            }
            let inset = 4.0
            // A straight swipe has no width or height.
            let scale = min(
                (size.width - 2 * inset) / max(bounds.width, 1),
                (size.height - 2 * inset) / max(bounds.height, 1)
            )
            func place(_ point: CGPoint) -> CGPoint {
                CGPoint(
                    x: size.width / 2 + (point.x - bounds.midX) * scale,
                    y: size.height / 2 - (point.y - bounds.midY) * scale
                )
            }
            for sample in samples {
                var path = Path()
                path.addLines(sample.points.map(place))
                context.stroke(
                    path,
                    with: .color(.accentColor),
                    style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round)
                )
            }
            let start = place(first)
            context.fill(
                Path(ellipseIn: CGRect(x: start.x - 3, y: start.y - 3, width: 6, height: 6)), with: .color(.primary))
        }
        .accessibilityHidden(true)
    }
}

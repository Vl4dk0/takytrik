import SwiftUI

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

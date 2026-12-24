import PadModel
import SwiftUI

struct TeachSheet: View {
    let model: SettingsModel
    let teacher: ShapeTeacher
    let replacing: String?

    @Environment(\.dismiss) private var dismiss
    /// Of the sheet, which is a window of its own and takes the keyboard from the settings window.
    @Environment(\.controlActiveState) private var windowState
    @State private var name = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let replacing {
                Text("Teach \(replacing) Again").font(.headline)
            } else {
                Text("New Shape").font(.headline)
                TextField("Name", text: $name)
                if isTaken {
                    Text("A shape with this name exists.").foregroundStyle(.red)
                }
            }
            Text("Hold \(keys) and draw the shape \(Shape.sampleCount) times in the middle of the trackpad.")
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            TeachCanvas(samples: teacher.samples, stroke: teacher.stroke, pad: teacher.pad)
                .aspectRatio(teacher.pad.width / teacher.pad.height, contentMode: .fit)
            HStack {
                ForEach(0..<Shape.sampleCount, id: \.self) { index in
                    Image(systemName: index < teacher.samples.count ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(index < teacher.samples.count ? .green : .secondary)
                        .accessibilityHidden(true)
                }
                Text("\(teacher.samples.count) of \(Shape.sampleCount)")
                Spacer()
                Button("Redo Last", action: teacher.removeLast)
                    .disabled(teacher.samples.isEmpty)
            }
            if teacher.wasRejected {
                Label(
                    teacher.samples.isEmpty
                        ? "That drawing is too small. Draw it again."
                        : "That drawing is not like the others. Draw it again.",
                    systemImage: "arrow.counterclockwise"
                )
                .foregroundStyle(.red)
            }
            if let similar = teacher.similarShape {
                Label(
                    "Too close to \(similar). The two shapes can be taken for each other.",
                    systemImage: "exclamationmark.triangle.fill"
                )
                .foregroundStyle(.orange)
            }
            HStack {
                Spacer()
                Button("Cancel", role: .cancel) { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button("Save", action: save)
                    .keyboardShortcut(.defaultAction)
                    .disabled(finalName.isEmpty || isTaken || teacher.samples.count < Shape.sampleCount)
            }
        }
        .padding()
        .frame(width: 440)
        .onAppear { teacher.start(replacing: replacing, among: model.config.shapes) }
        .onChange(of: windowState, initial: true) { teacher.isTeaching = windowState == .key }
        .onDisappear { teacher.isTeaching = false }
    }

    private var finalName: String { replacing ?? name.trimmingCharacters(in: .whitespaces) }

    private var isTaken: Bool { replacing == nil && model.config.shapes[finalName] != nil }

    private var keys: String {
        HoldKey.allCases.filter(model.config.key.contains).map(\.label).joined(separator: " + ")
    }

    private func save() {
        model.edit { $0.shapes[finalName] = Shape(samples: teacher.samples) }
        dismiss()
    }
}

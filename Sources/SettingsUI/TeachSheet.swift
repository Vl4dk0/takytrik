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
            Text(
                "Hold \(model.config.key.label) and draw the shape \(Shape.sampleCount) times "
                    + "with one finger. Later, start it in the middle of the trackpad."
            )
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
            TeachCanvas(samples: teacher.samples, stroke: teacher.stroke, pad: teacher.pad)
                .aspectRatio(teacher.pad.width / teacher.pad.height, contentMode: .fit)
                .overlay {
                    if let pause {
                        Text(pause)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .padding()
                    }
                }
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
            if let refusal = teacher.refusal {
                Label(explanation(of: refusal), systemImage: "arrow.counterclockwise")
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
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

    /// Why the pad takes no drawing at this moment.
    private var pause: String? {
        if !teacher.isPadReady {
            "The app gets no input from the trackpad. Its menu bar menu says why."
        } else if !teacher.isTeaching {
            "Paused while another window is in front."
        } else {
            nil
        }
    }

    private func explanation(of refusal: ShapeTeacher.Refusal) -> String {
        let key = model.config.key.label
        return switch refusal {
        case .nothingDrawn:
            "No drawing arrived. Hold \(key) first, then draw with one finger without pressing the trackpad down."
        case .cutShort:
            "That drawing was too short or was stopped. Lift the finger within 5 seconds, before you let go of \(key)."
        case .tooSmall: "That drawing is too small. Draw it again."
        case .different: "That drawing is not like the others. Draw it again."
        }
    }

    private var isTaken: Bool { replacing == nil && model.config.shapes[finalName] != nil }

    private func save() {
        model.edit { $0.shapes[finalName] = Shape(samples: teacher.samples) }
        dismiss()
    }
}

import PadModel
import PadViews
import SwiftUI

struct TeachSheet: View {
    let model: SettingsModel
    let teacher: ShapeTeacher
    let lesson: Lesson

    @Environment(\.dismiss) private var dismiss
    /// Of the sheet, which is a window of its own and takes the keyboard from the settings window.
    @Environment(\.controlActiveState) private var windowState
    @State private var name = ""
    /// Why the last Save failed.
    @State private var failure: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title).font(.headline)
            if lesson.shape == nil {
                TextField("Name", text: $name)
                if isTaken {
                    Text("A shape with this name exists.").foregroundStyle(.red)
                }
            }
            Text(instructions)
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
                progress
                Spacer()
                Button("Redo Last", action: teacher.removeLast)
                    .disabled(!teacher.canRemoveLast)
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
            if let failure {
                Label("The shape was not saved. \(failure)", systemImage: "xmark.octagon.fill")
                    .foregroundStyle(.red)
                    .lineLimit(6)
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack {
                Spacer()
                Button("Cancel", role: .cancel) { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button("Save", action: save)
                    .keyboardShortcut(.defaultAction)
                    .disabled(finalName.isEmpty || isTaken || teacher.samples.count < Shape.minSampleCount)
            }
        }
        .padding()
        .frame(width: 440)
        .onAppear { teacher.start(lesson, among: model.config.shapes) }
        .onChange(of: windowState, initial: true) { teacher.isTeaching = windowState == .key }
        .onDisappear { teacher.isTeaching = false }
    }

    private var finalName: String { lesson.shape ?? name.trimmingCharacters(in: .whitespaces) }

    private var title: String {
        switch lesson {
        case .newShape: "New Shape"
        case .startOver(let name): "Teach \(name) From the Start"
        case .addExamples(let name): "Add Examples to \(name)"
        }
    }

    private var instructions: String {
        let key = model.config.key.label
        let minimum = Shape.minSampleCount
        return switch lesson {
        case .newShape:
            "Hold \(key) and draw the shape at least \(minimum) times with one finger. "
                + "Later, start it in the middle of the trackpad."
        case .startOver:
            "Hold \(key) and draw the shape at least \(minimum) times with one finger. "
                + "Save replaces all the examples it has."
        case .addExamples:
            "Hold \(key) and draw the shape with one finger. The examples it has stay."
        }
    }

    @ViewBuilder
    private var progress: some View {
        let count = teacher.samples.count
        if count < Shape.minSampleCount {
            ForEach(0..<Shape.minSampleCount, id: \.self) { index in
                Image(systemName: index < count ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(index < count ? .green : .secondary)
                    .accessibilityHidden(true)
            }
            Text("\(count) of \(Shape.minSampleCount)")
        } else {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(.green)
                .accessibilityHidden(true)
            Text("\(count) examples. Ready to save, or draw more to make it more reliable.")
                .fixedSize(horizontal: false, vertical: true)
        }
    }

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

    private var isTaken: Bool { lesson.shape == nil && model.config.shapes[finalName] != nil }

    private func save() {
        do {
            try model.teach(finalName, teacher.samples)
            dismiss()
        } catch {
            failure = error.localizedDescription
        }
    }
}

/// The pad during teaching: the collected samples faint, the stroke under the finger bright.
struct TeachCanvas: View {
    let samples: [Stroke]
    let stroke: [CGPoint]
    /// Size in millimetres.
    let pad: CGSize

    var body: some View {
        Canvas { context, size in
            func path(_ points: [CGPoint]) -> Path {
                StrokeShape(points: points, pad: pad).path(in: CGRect(origin: .zero, size: size))
            }
            let style = StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round)
            // One layer, so that many samples on top of each other stay as faint as one.
            var faint = context
            faint.opacity = 0.3
            faint.drawLayer { layer in
                for sample in samples {
                    layer.stroke(path(sample.points), with: .color(.gray), style: style)
                }
            }
            context.stroke(path(stroke), with: .color(.accentColor), style: style)
        }
        .background(.quaternary, in: .rect(cornerRadius: 16))
        .accessibilityLabel("Drawing area")
    }
}

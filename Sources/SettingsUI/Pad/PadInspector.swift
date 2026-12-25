import PadModel
import SwiftUI

struct PadInspector: View {
    let model: SettingsModel

    var body: some View {
        let app = model.app
        let layout = model.config.resolved(for: app)
        Form {
            switch model.selection {
            case .button(let index) where index < layout.buttons.count:
                ButtonInspector(model: model, index: index, row: layout.buttons)
                    .id("\(app ?? "") \(index)")
            case .slider(let edge):
                if let slider = layout.sliders[edge] {
                    SliderInspector(model: model, edge: edge, slider: slider)
                        .id("\(app ?? "") \(edge.rawValue)")
                } else {
                    LayoutInspector(model: model)
                }
            case .middle:
                ShapesInspector(model: model)
            default:
                LayoutInspector(model: model)
            }
        }
        .formStyle(.grouped)
        .scrollContentBackground(.hidden)
        .contentMargins(.top, 0, for: .scrollContent)
    }
}

/// Stands in the inspector while no part is selected: what the layout is for, and the end of an app layout.
struct LayoutInspector: View {
    let model: SettingsModel

    var body: some View {
        if let app = model.app.map(AppInfo.init) {
            Section {
                Text("Click a part of the pad to change it. The change applies only while \(app.name) is in front.")
            } header: {
                Text(app.name)
            }
            Section {
                Button("Remove \(app.name)", systemImage: "trash", role: .destructive) { model.removeApp(app) }
            } footer: {
                Text("Deletes this layout. \(app.name) then works like every other app.")
            }
        } else {
            Section("Everything") {
                Text("Click a part of the pad to change it. Drag a button to move it.")
            }
        }
    }
}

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

struct ShapeActionRow: View {
    let model: SettingsModel
    let shape: ResolvedShape

    var body: some View {
        HStack {
            ShapePreview(samples: Array(shape.samples.prefix(1)))
                .frame(width: 32, height: 26)
            Text(shape.name)
            if model.config.inheritsShape(shape.name, for: model.app) {
                EverythingIcon(size: 14).help("From Everything")
            }
            Spacer()
            ShapeActionField(model: model, shape: shape.name, app: model.app)
        }
    }
}

/// Tells that the selected part comes from Everything, and what an edit does.
struct InheritedRow: View {
    let app: String
    /// What the app gets a copy of, such as "these buttons".
    let copied: String

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            EverythingIcon(size: 14).alignmentGuide(.firstTextBaseline) { $0[.bottom] - 2 }
            Text("From Everything. An edit gives \(app) its own copy of \(copied).")
        }
        .font(.callout)
        .foregroundStyle(.secondary)
    }
}

/// Gives up a part of an app layout for the one of Everything, and says what that replaces.
struct UseEverythingSection: View {
    let title: String
    let consequence: String
    let action: () -> Void

    var body: some View {
        Section {
            Button(action: action) {
                HStack {
                    EverythingIcon(size: 14)
                    Text(title)
                }
            }
        } footer: {
            Text(consequence)
        }
    }
}

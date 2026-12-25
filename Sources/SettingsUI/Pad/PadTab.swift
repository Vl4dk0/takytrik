import PadModel
import SwiftUI

struct PadTab: View {
    let model: SettingsModel

    var body: some View {
        VStack(spacing: 12) {
            AppRow(model: model)
            HStack(alignment: .top, spacing: 12) {
                PadEditor(model: model)
                Divider()
                PadInspector(model: model)
                    .frame(width: 310)
            }
        }
        .padding()
    }
}

/// The pad with the commands that add parts to it.
struct PadEditor: View {
    let model: SettingsModel

    @State private var isAddingButton = false

    var body: some View {
        let app = model.app
        let own = model.config.layout(for: app)
        let layout = model.config.resolved(for: app)
        let freeEdges = PadModel.Edge.allCases.filter { layout.sliders[$0] == nil }
        VStack(alignment: .leading, spacing: 10) {
            PadCanvas(model: model)
                .id(app)
            OriginCaption(model: model)
            HStack {
                if layout.buttons.count < Layout.maxButtons {
                    Button("Add Button", systemImage: "plus") { isAddingButton = true }
                        .popover(isPresented: $isAddingButton) {
                            ActionPicker(current: nil) { action in
                                isAddingButton = false
                                model.addButton(action)
                            }
                        }
                }
                if !freeEdges.isEmpty {
                    Menu("Add Slider", systemImage: "slider.horizontal.3") {
                        ForEach(freeEdges, id: \.self) { edge in
                            Menu(edge.rawValue.capitalized) {
                                SliderMenu(model: model, edge: edge)
                            }
                        }
                    }
                    .fixedSize()
                }
                // An empty row has no part to click, so its way back is here.
                if app != nil, own.buttons == [] {
                    Button("Use the Buttons of Everything", action: model.useButtonsOfEverything)
                }
                Spacer()
                Button("Undo", systemImage: "arrow.uturn.backward", action: model.undo)
                    .disabled(model.undoableEdit == nil)
                    .help(model.undoableEdit.map { "Undo \($0.name)" } ?? "Nothing to undo")
                    .labelStyle(.iconOnly)
                Button("Redo", systemImage: "arrow.uturn.forward", action: model.redo)
                    .disabled(model.redoableEdit == nil)
                    .help(model.redoableEdit.map { "Redo \($0.name)" } ?? "Nothing to redo")
                    .labelStyle(.iconOnly)
            }
            Spacer(minLength: 0)
        }
    }
}

/// What an edge without a slider can get.
struct SliderMenu: View {
    let model: SettingsModel
    let edge: PadModel.Edge

    var body: some View {
        if model.app != nil, let slider = model.config.resolved(for: nil).sliders[edge] {
            Button("From Everything: \(slider.label)") { model.useSliderOfEverything(edge) }
            Divider()
        }
        ForEach(NamedSlider.allCases, id: \.self) { slider in
            Button(slider.label, systemImage: slider.icon) { model.setSlider(edge, .named(slider)) }
        }
        Divider()
        Button("Two Actions of Your Own", systemImage: "slider.horizontal.3") {
            model.setSlider(edge, SliderChoice.custom.slider)
        }
    }
}

/// Names the parts of an app layout that come from Everything.
struct OriginCaption: View {
    let model: SettingsModel

    var body: some View {
        HStack(spacing: 6) {
            if !names.isEmpty { EverythingIcon(size: 14) }
            Text(text)
        }
        .font(.callout)
        .foregroundStyle(.secondary)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var text: String {
        guard let app = model.app.map(AppInfo.init) else {
            return "Works in every app. An app can have its own version of any part."
        }
        if names.isEmpty { return "Every part belongs to \(app.name)." }
        return "From Everything: \(names.formatted(.list(type: .and)))."
    }

    private var names: [String] {
        let zones = model.config.inheritedZones(for: model.app)
        var names: [String] = []
        if zones.contains(.button(0)) { names.append("buttons") }
        names += PadModel.Edge.allCases.filter { zones.contains(.slider($0)) }.map { $0.title.lowercased() }
        if zones.contains(.middle) { names.append("shapes") }
        return names
    }
}

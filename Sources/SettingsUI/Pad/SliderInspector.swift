import PadModel
import SwiftUI

struct SliderInspector: View {
    let model: SettingsModel
    let edge: PadModel.Edge
    let slider: PadModel.Slider

    var body: some View {
        let app = model.app.map(AppInfo.init)
        let isInherited = model.config.inheritedZones(for: model.app).contains(.slider(edge))
        Section(edge.title) {
            if isInherited, let app { InheritedRow(app: app.name, copied: "this slider") }
            Picker(
                "Controls",
                selection: Binding {
                    SliderChoice(slider)
                } set: { choice in
                    model.setSlider(edge, choice.slider)
                }
            ) {
                ForEach(NamedSlider.allCases, id: \.self) { named in
                    Label(named.label, systemImage: named.icon).tag(SliderChoice.named(named))
                }
                Divider()
                Label("Two actions of your own", systemImage: "slider.horizontal.3").tag(SliderChoice.custom)
            }
            if case .custom(let custom) = slider {
                CustomSliderFields(slider: custom) { model.setSlider(edge, .custom($0), isTyping: $1) }
            }
            Button("Remove \(edge.title)", systemImage: "trash", role: .destructive) { model.removeSlider(edge) }
        }
        if let app, !isInherited {
            UseEverythingSection(
                title: "Use the Slider of Everything",
                consequence: "Replaces \(slider.label) of \(app.name) with \(sliderOfEverything).",
                action: { model.useSliderOfEverything(edge) }
            )
        }
    }

    private var sliderOfEverything: String {
        model.config.resolved(for: nil).sliders[edge]?.label ?? "no slider"
    }
}

/// The entries of the slider menu.
enum SliderChoice: Hashable {
    case named(NamedSlider)
    case custom

    init(_ slider: PadModel.Slider) {
        switch slider {
        case .named(let slider): self = .named(slider)
        case .custom: self = .custom
        }
    }

    var slider: PadModel.Slider {
        switch self {
        case .named(let slider): .named(slider)
        case .custom: .custom(CustomSlider(decrease: .named(.previousTrack), increase: .named(.nextTrack)))
        }
    }
}

struct CustomSliderFields: View {
    let slider: CustomSlider
    /// The flag tells that the change is typed text.
    let save: (CustomSlider, Bool) -> Void

    var body: some View {
        LabeledContent("Down or left") {
            ActionField(action: slider.decrease) { action in change { $0.decrease = action } }
        }
        LabeledContent("Up or right") {
            ActionField(action: slider.increase) { action in change { $0.increase = action } }
        }
        LabelField(label: slider.label, automatic: PadModel.Slider.custom(slider).label) { label in
            change(isTyping: true) { $0.label = label }
        }
        LabeledContent("Icon") {
            IconField(icon: slider.icon, automatic: "slider.horizontal.3") { icon in change { $0.icon = icon } }
        }
    }

    private func change(isTyping: Bool = false, _ change: (inout CustomSlider) -> Void) {
        var copy = slider
        change(&copy)
        save(copy, isTyping)
    }
}

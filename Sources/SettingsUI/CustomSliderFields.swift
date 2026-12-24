import PadModel
import SwiftUI

struct CustomSliderFields: View {
    let slider: CustomSlider
    let save: (CustomSlider) -> Void

    var body: some View {
        LabeledContent("Down or left") {
            ActionField(action: slider.decrease) { action in change { $0.decrease = action } }
        }
        LabeledContent("Up or right") {
            ActionField(action: slider.increase) { action in change { $0.increase = action } }
        }
        LabeledContent("Label") {
            TextField(
                "Label",
                text: Binding {
                    slider.label ?? ""
                } set: { label in
                    change { $0.label = label.isEmpty ? nil : label }
                },
                prompt: Text(PadModel.Slider.custom(slider).label)
            )
            .labelsHidden()
        }
        LabeledContent("Icon") {
            IconField(icon: slider.icon, automatic: "slider.horizontal.3") { icon in change { $0.icon = icon } }
        }
    }

    private func change(_ change: (inout CustomSlider) -> Void) {
        var copy = slider
        change(&copy)
        save(copy)
    }
}

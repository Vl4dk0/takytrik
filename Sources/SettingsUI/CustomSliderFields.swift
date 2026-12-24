import PadModel
import SwiftUI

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
        TextField(
            "Label",
            text: Binding {
                slider.label ?? ""
            } set: { label in
                // A field also reports its text when it only gets or loses the keyboard.
                guard label != slider.label ?? "" else { return }
                change(isTyping: true) { $0.label = label.isEmpty ? nil : label }
            },
            prompt: Text(PadModel.Slider.custom(slider).label)
        )
        .textFieldStyle(.roundedBorder)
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

import SwiftUI

/// The label of a button or a slider. An empty field leaves the label to the action.
struct LabelField: View {
    let label: String?
    let automatic: String
    let change: (String?) -> Void

    var body: some View {
        TextField(
            "Label",
            text: Binding {
                label ?? ""
            } set: { text in
                // A field also reports its text when it only gets or loses the keyboard.
                guard text != label ?? "" else { return }
                change(text.isEmpty ? nil : text)
            },
            prompt: Text(automatic)
        )
        .textFieldStyle(.roundedBorder)
    }
}

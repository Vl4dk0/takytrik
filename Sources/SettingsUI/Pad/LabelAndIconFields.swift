import AppKit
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

/// Chooses an SF Symbol, or leaves the icon to the action.
struct IconField: View {
    private static let symbols = [
        "star", "heart", "house", "folder", "doc", "globe", "envelope", "message",
        "calendar", "clock", "bell", "bookmark", "flag", "tag", "pin", "trash",
        "gear", "terminal", "keyboard", "camera", "photo", "video", "music.note", "mic",
        "play.fill", "pause.fill", "magnifyingglass", "plus", "minus", "xmark", "checkmark", "square.grid.2x2",
        "arrow.up", "arrow.down", "arrow.left", "arrow.right", "arrow.clockwise", "arrow.up.and.down",
        "arrow.left.and.right", "bolt",
    ]

    let icon: String?
    let automatic: String
    let choose: (String?) -> Void

    @State private var isPicking = false
    @State private var name = ""

    var body: some View {
        Button {
            name = icon ?? ""
            isPicking = true
        } label: {
            Label(icon ?? "Automatic", systemImage: icon ?? automatic).lineLimit(1)
        }
        .popover(isPresented: $isPicking) {
            VStack(spacing: 10) {
                LazyVGrid(columns: Array(repeating: GridItem(.fixed(30)), count: 8)) {
                    ForEach(Self.symbols, id: \.self) { symbol in
                        Button(symbol, systemImage: symbol) { pick(symbol) }
                            .labelStyle(.iconOnly)
                            .buttonStyle(.plain)
                            .frame(width: 30, height: 30)
                    }
                }
                TextField("SF Symbol name", text: $name)
                    .onSubmit { if isSymbol { pick(name) } }
                HStack {
                    Button("Automatic") { pick(nil) }
                    Spacer()
                    Button("Use Name") { pick(name) }
                        .disabled(!isSymbol)
                }
            }
            .padding()
            .frame(width: 310)
        }
    }

    private var isSymbol: Bool {
        NSImage(systemSymbolName: name, accessibilityDescription: nil) != nil
    }

    private func pick(_ symbol: String?) {
        choose(symbol)
        isPicking = false
    }
}

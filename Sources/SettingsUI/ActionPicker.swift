import PadModel
import SwiftUI

/// The action catalogue with search, and a page for each action that needs a value.
struct ActionPicker: View {
    let current: Action?
    let choose: (Action) -> Void

    @State private var search = ""
    @State private var kind: ActionKind?
    @FocusState private var isSearching: Bool

    var body: some View {
        Group {
            if let kind {
                VStack(alignment: .leading, spacing: 12) {
                    Button("All Actions", systemImage: "chevron.left") { self.kind = nil }
                        .buttonStyle(.plain)
                    Text(kind.rawValue).font(.headline)
                    ActionDetail(kind: kind, current: current, choose: choose)
                    Spacer(minLength: 0)
                }
                .padding()
            } else {
                catalogue
            }
        }
        .frame(width: 280, height: 400)
    }

    private var catalogue: some View {
        VStack(spacing: 0) {
            TextField("Search", text: $search)
                .textFieldStyle(.roundedBorder)
                .focused($isSearching)
                .padding(10)
            List {
                ForEach(ActionGroup.allCases, id: \.self) { group in
                    let actions = group.actions.filter { matches($0.label) }
                    if !actions.isEmpty {
                        Section(group.rawValue) {
                            ForEach(actions, id: \.self) { action in
                                row(action.label, icon: action.icon, isCurrent: current == .named(action)) {
                                    choose(.named(action))
                                }
                            }
                        }
                    }
                }
                let kinds = ActionKind.allCases.filter { matches($0.rawValue) }
                if !kinds.isEmpty {
                    Section("Anything Else") {
                        ForEach(kinds, id: \.self) { kind in
                            row("\(kind.rawValue)…", icon: kind.icon, isCurrent: false) { self.kind = kind }
                        }
                    }
                }
            }
        }
        .onAppear { isSearching = true }
    }

    private func matches(_ label: String) -> Bool {
        search.isEmpty || label.localizedStandardContains(search)
    }

    private func row(_ label: String, icon: String, isCurrent: Bool, select: @escaping () -> Void) -> some View {
        Button(action: select) {
            HStack {
                Label(label, systemImage: icon)
                Spacer()
                if isCurrent {
                    Image(systemName: "checkmark").accessibilityLabel("Selected")
                }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}

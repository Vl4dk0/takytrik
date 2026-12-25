import PadModel
import SwiftUI

/// Shows an action and opens the picker to change it.
struct ActionField: View {
    let action: Action?
    var options: [ActionOption] = []
    let choose: (Action) -> Void

    @State private var isPicking = false

    var body: some View {
        Button {
            isPicking = true
        } label: {
            Label(action?.label ?? "No Action", systemImage: action?.icon ?? "nosign")
                .lineLimit(1)
        }
        .popover(isPresented: $isPicking) {
            ActionPicker(current: action, options: pickerOptions) { action in
                choose(action)
                isPicking = false
            }
        }
    }

    /// The options, which also close the picker.
    private var pickerOptions: [ActionOption] {
        options.map { option in
            ActionOption(label: option.label, icon: option.icon, isCurrent: option.isCurrent) {
                option.choose()
                isPicking = false
            }
        }
    }
}

/// The action catalogue with search, and a page for each action that needs a value.
struct ActionPicker: View {
    let current: Action?
    /// Stand before the actions. The mark of the current choice is on one of them or on an action.
    var options: [ActionOption] = []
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
                ForEach(options.filter { matches($0.label) }) { option in
                    row(option.label, icon: option.icon, isCurrent: option.isCurrent, select: option.choose)
                }
                ForEach(ActionGroup.allCases, id: \.self) { group in
                    let actions = group.actions.filter { matches($0.label) }
                    if !actions.isEmpty {
                        Section(group.rawValue) {
                            ForEach(actions, id: \.self) { action in
                                row(action.label, icon: action.icon, isCurrent: isCurrent(action)) {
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

    /// An action that an option brings along, such as the one of Everything, is not marked a second time.
    private func isCurrent(_ action: NamedAction) -> Bool {
        current == .named(action) && !options.contains(where: \.isCurrent)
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

/// A choice in the action picker beside the actions themselves, such as no action at all.
struct ActionOption: Identifiable {
    let label: String
    let icon: String
    let isCurrent: Bool
    let choose: () -> Void

    var id: String { label }
}

/// A choice in the action picker beside the actions themselves, such as no action at all.
struct ActionOption: Identifiable {
    let label: String
    let icon: String
    let isCurrent: Bool
    let choose: () -> Void

    var id: String { label }
}

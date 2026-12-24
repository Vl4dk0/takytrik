/// Sections of the action catalogue, in display order.
public enum ActionGroup: String, Sendable, Hashable, CaseIterable {
    case music = "Music and Sound"
    case screen = "Screen"
    case mac = "Your Mac"
    case editing = "Editing"
    case tabsAndWindows = "Tabs and Windows"

    public var actions: [NamedAction] { NamedAction.allCases.filter { $0.group == self } }
}

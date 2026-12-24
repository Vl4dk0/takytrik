/// The actions that need a value of the user.
enum ActionKind: String, CaseIterable {
    case keys = "Keyboard Shortcut"
    case text = "Text"
    case shortcut = "Run a Shortcut"
    case app = "Open an App"
    case file = "Open a File"
    case folder = "Open a Folder"
    case link = "Open a Link"

    var icon: String {
        switch self {
        case .keys: "keyboard"
        case .text: "character.cursor.ibeam"
        case .shortcut: "square.2.layers.3d"
        case .app: "app"
        case .file: "doc"
        case .folder: "folder"
        case .link: "link"
        }
    }
}

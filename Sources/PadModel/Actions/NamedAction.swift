/// An action that needs no value. The raw value is its name in the config file.
public enum NamedAction: String, Sendable, Hashable, CaseIterable {
    case playPause = "media.playPause"
    case nextTrack = "media.next"
    case previousTrack = "media.previous"
    case mute = "media.mute"

    case sleepDisplay = "screen.sleep"
    case lockScreen = "screen.lock"
    case screenshot = "screen.screenshot"
    case screenshotArea = "screen.screenshotArea"
    case screenshotTools = "screen.screenshotTools"

    case missionControl = "mac.missionControl"
    case appWindows = "mac.appWindows"
    case showDesktop = "mac.showDesktop"
    case raycast = "mac.raycast"

    case copy = "edit.copy"
    case paste = "edit.paste"
    case cut = "edit.cut"
    case undo = "edit.undo"
    case redo = "edit.redo"
    case selectAll = "edit.selectAll"

    case newTab = "tab.new"
    case closeTab = "tab.close"
    case nextTab = "tab.next"
    case reopenTab = "tab.reopen"
    case back = "page.back"
    case forward = "page.forward"
    case reload = "page.reload"
    case minimize = "window.minimize"
    case fullScreen = "window.fullScreen"
    case lastApp = "app.last"

    private var facts: (label: String, icon: String, group: ActionGroup) {
        switch self {
        case .playPause: ("Play/Pause", "playpause.fill", .music)
        case .nextTrack: ("Next", "forward.fill", .music)
        case .previousTrack: ("Previous", "backward.fill", .music)
        case .mute: ("Mute", "speaker.slash.fill", .music)
        case .sleepDisplay: ("Sleep Display", "moon.fill", .screen)
        case .lockScreen: ("Lock Screen", "lock", .screen)
        case .screenshot: ("Screenshot", "camera.viewfinder", .screen)
        case .screenshotArea: ("Screenshot Area", "rectangle.dashed", .screen)
        case .screenshotTools: ("Screenshot Tools", "dot.viewfinder", .screen)
        case .missionControl: ("Mission Control", "rectangle.3.group", .mac)
        case .appWindows: ("App Windows", "macwindow.on.rectangle", .mac)
        case .showDesktop: ("Show Desktop", "menubar.dock.rectangle", .mac)
        case .raycast: ("Raycast", "magnifyingglass", .mac)
        case .copy: ("Copy", "square.on.square", .editing)
        case .paste: ("Paste", "list.clipboard", .editing)
        case .cut: ("Cut", "scissors", .editing)
        case .undo: ("Undo", "arrow.uturn.backward", .editing)
        case .redo: ("Redo", "arrow.uturn.forward", .editing)
        case .selectAll: ("Select All", "checklist", .editing)
        case .newTab: ("New Tab", "plus", .tabsAndWindows)
        case .closeTab: ("Close Tab", "xmark", .tabsAndWindows)
        case .nextTab: ("Next Tab", "rectangle.stack", .tabsAndWindows)
        case .reopenTab: ("Reopen", "arrow.uturn.left", .tabsAndWindows)
        case .back: ("Back", "chevron.left", .tabsAndWindows)
        case .forward: ("Forward", "chevron.right", .tabsAndWindows)
        case .reload: ("Reload", "arrow.clockwise", .tabsAndWindows)
        case .minimize: ("Minimize", "minus", .tabsAndWindows)
        case .fullScreen: ("Full Screen", "arrow.up.left.and.arrow.down.right", .tabsAndWindows)
        case .lastApp: ("Switch to Last App", "arrow.left.arrow.right", .tabsAndWindows)
        }
    }

    public var label: String { facts.label }
    /// SF Symbol name.
    public var icon: String { facts.icon }
    public var group: ActionGroup { facts.group }

    /// Whether the indicator would be in its picture.
    public var isScreenshot: Bool {
        switch self {
        case .screenshot, .screenshotArea, .screenshotTools: true
        default: false
        }
    }
}

/// Sections of the action catalogue, in display order.
public enum ActionGroup: String, Sendable, Hashable, CaseIterable {
    case music = "Music and Sound"
    case screen = "Screen"
    case mac = "Your Mac"
    case editing = "Editing"
    case tabsAndWindows = "Tabs and Windows"

    public var actions: [NamedAction] { NamedAction.allCases.filter { $0.group == self } }
}

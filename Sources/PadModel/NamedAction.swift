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
    case spotlight = "mac.spotlight"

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

    public var label: String {
        switch self {
        case .playPause: "Play/Pause"
        case .nextTrack: "Next"
        case .previousTrack: "Previous"
        case .mute: "Mute"
        case .sleepDisplay: "Sleep Display"
        case .lockScreen: "Lock Screen"
        case .screenshot: "Screenshot"
        case .screenshotArea: "Screenshot Area"
        case .screenshotTools: "Screenshot Tools"
        case .missionControl: "Mission Control"
        case .appWindows: "App Windows"
        case .showDesktop: "Show Desktop"
        case .spotlight: "Spotlight"
        case .copy: "Copy"
        case .paste: "Paste"
        case .cut: "Cut"
        case .undo: "Undo"
        case .redo: "Redo"
        case .selectAll: "Select All"
        case .newTab: "New Tab"
        case .closeTab: "Close Tab"
        case .nextTab: "Next Tab"
        case .reopenTab: "Reopen"
        case .back: "Back"
        case .forward: "Forward"
        case .reload: "Reload"
        case .minimize: "Minimize"
        case .fullScreen: "Full Screen"
        case .lastApp: "Switch to Last App"
        }
    }

    /// SF Symbol name.
    public var icon: String {
        switch self {
        case .playPause: "playpause.fill"
        case .nextTrack: "forward.fill"
        case .previousTrack: "backward.fill"
        case .mute: "speaker.slash.fill"
        case .sleepDisplay: "moon.fill"
        case .lockScreen: "lock"
        case .screenshot: "camera.viewfinder"
        case .screenshotArea: "rectangle.dashed"
        case .screenshotTools: "dot.viewfinder"
        case .missionControl: "rectangle.3.group"
        case .appWindows: "macwindow.on.rectangle"
        case .showDesktop: "menubar.dock.rectangle"
        case .spotlight: "magnifyingglass"
        case .copy: "square.on.square"
        case .paste: "list.clipboard"
        case .cut: "scissors"
        case .undo: "arrow.uturn.backward"
        case .redo: "arrow.uturn.forward"
        case .selectAll: "checklist"
        case .newTab: "plus"
        case .closeTab: "xmark"
        case .nextTab: "rectangle.stack"
        case .reopenTab: "arrow.uturn.left"
        case .back: "chevron.left"
        case .forward: "chevron.right"
        case .reload: "arrow.clockwise"
        case .minimize: "minus"
        case .fullScreen: "arrow.up.left.and.arrow.down.right"
        case .lastApp: "arrow.left.arrow.right"
        }
    }

    /// Whether the indicator would be in its picture.
    public var isScreenshot: Bool {
        switch self {
        case .screenshot, .screenshotArea, .screenshotTools: true
        default: false
        }
    }

    public var group: ActionGroup {
        switch self {
        case .playPause, .nextTrack, .previousTrack, .mute: .music
        case .sleepDisplay, .lockScreen, .screenshot, .screenshotArea, .screenshotTools: .screen
        case .missionControl, .appWindows, .showDesktop, .spotlight: .mac
        case .copy, .paste, .cut, .undo, .redo, .selectAll: .editing
        case .newTab, .closeTab, .nextTab, .reopenTab, .back, .forward, .reload, .minimize, .fullScreen, .lastApp:
            .tabsAndWindows
        }
    }
}

/// A slider that needs no value. The raw value is its name in the config file.
public enum NamedSlider: String, Sendable, Hashable, CaseIterable {
    case volume, brightness, keyboardBrightness, scroll, zoom, switchApps, switchTabs, switchDesktops, undoRedo

    public var label: String {
        switch self {
        case .volume: "Volume"
        case .brightness: "Brightness"
        case .keyboardBrightness: "Keyboard Brightness"
        case .scroll: "Scroll"
        case .zoom: "Zoom"
        case .switchApps: "Switch Apps"
        case .switchTabs: "Switch Tabs"
        case .switchDesktops: "Switch Desktops"
        case .undoRedo: "Undo and Redo"
        }
    }

    /// SF Symbol name.
    public var icon: String {
        switch self {
        case .volume: "speaker.wave.2.fill"
        case .brightness: "sun.max.fill"
        case .keyboardBrightness: "keyboard"
        case .scroll: "arrow.up.and.down"
        case .zoom: "plus.magnifyingglass"
        case .switchApps: "app"
        case .switchTabs: "rectangle.stack"
        case .switchDesktops: "display"
        case .undoRedo: "arrow.uturn.backward"
        }
    }
}

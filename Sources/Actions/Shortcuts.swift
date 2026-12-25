import CoreGraphics
import PadModel

/// Turns shortcuts and named actions into key codes for the layouts in use.
enum Shortcuts {
    static func chord(for stroke: KeyStroke, in layouts: [KeyboardLayout]) -> Chord? {
        switch stroke.key {
        case .special(let key):
            return Chord(code: key.keyCode, modifiers: stroke.modifiers)
        case .character(let character):
            for layout in layouts {
                if let key = layout.key(for: character, command: stroke.modifiers.contains(.cmd)) {
                    return Chord(
                        code: key.code,
                        modifiers: key.shift ? stroke.modifiers.union([.shift]) : stroke.modifiers)
                }
            }
            return nil
        }
    }

    /// The app shortcut behind a named action, or `nil` when the action works without one.
    static func stroke(for action: NamedAction) -> KeyStroke? {
        switch action {
        case .copy: command("c")
        case .paste: command("v")
        case .cut: command("x")
        case .undo: command("z")
        case .redo: KeyStroke([.cmd, .shift], .character("z"))
        case .selectAll: command("a")
        case .newTab: command("t")
        case .closeTab: command("w")
        case .nextTab: KeyStroke([.ctrl], .special(.tab))
        case .reopenTab: KeyStroke([.cmd, .shift], .character("t"))
        case .back: command("[")
        case .forward: command("]")
        case .reload: command("r")
        case .playPause, .nextTrack, .previousTrack, .mute, .sleepDisplay, .lockScreen, .screenshot,
            .screenshotArea, .screenshotTools, .missionControl, .appWindows, .showDesktop, .raycast, .minimize,
            .fullScreen, .lastApp:
            nil
        }
    }

    /// US layouts type `+` with Shift and zoom in on `=`. Others have a `+` key of their own.
    static func zoom(in larger: Bool, layouts: [KeyboardLayout]) -> KeyStroke {
        guard larger else { return command("-") }
        let isPlain = layouts.first?.key(for: "+", command: true)?.shift == false
        return command(isPlain ? "+" : "=")
    }

    private static func command(_ character: Character) -> KeyStroke {
        KeyStroke([.cmd], .character(character))
    }
}

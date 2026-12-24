import CoreGraphics
import PadModel

/// Turns shortcuts and named actions into key codes for the layouts in use.
enum Shortcuts {
    static func chord(for stroke: KeyStroke, in layouts: [KeyboardLayout]) -> Chord? {
        switch stroke.key {
        case .special(let key):
            return Chord(code: key.code, modifiers: stroke.modifiers)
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
    static func stroke(for action: NamedAction, in layouts: [KeyboardLayout]) -> KeyStroke? {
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
        // Some layouts, such as Slovak, have no bracket keys. Browsers also take the arrows.
        case .back: isUnshifted("[", in: layouts) ? command("[") : KeyStroke([.cmd], .special(.left))
        case .forward: isUnshifted("]", in: layouts) ? command("]") : KeyStroke([.cmd], .special(.right))
        case .reload: command("r")
        case .playPause, .nextTrack, .previousTrack, .mute, .sleepDisplay, .lockScreen, .screenshot,
            .screenshotArea, .screenshotTools, .missionControl, .appWindows, .showDesktop, .spotlight, .minimize,
            .fullScreen, .lastApp:
            nil
        }
    }

    /// US layouts type `+` with Shift and zoom in on `=`. Others have a `+` key of their own.
    static func zoom(in larger: Bool, layouts: [KeyboardLayout]) -> KeyStroke {
        guard larger else { return command("-") }
        return command(isUnshifted("+", in: layouts) ? "+" : "=")
    }

    private static func command(_ character: Character) -> KeyStroke {
        KeyStroke([.cmd], .character(character))
    }

    private static func isUnshifted(_ character: Character, in layouts: [KeyboardLayout]) -> Bool {
        layouts.first?.key(for: character, command: true)?.shift == false
    }
}

extension SpecialKey {
    var code: CGKeyCode {
        switch self {
        case .left: 123
        case .right: 124
        case .down: 125
        case .up: 126
        case .return: 36
        case .tab: 48
        case .space: 49
        case .delete: 51
        case .forwardDelete: 117
        case .escape: 53
        case .home: 115
        case .end: 119
        case .pageUp: 116
        case .pageDown: 121
        case .f1: 122
        case .f2: 120
        case .f3: 99
        case .f4: 118
        case .f5: 96
        case .f6: 97
        case .f7: 98
        case .f8: 100
        case .f9: 101
        case .f10: 109
        case .f11: 103
        case .f12: 111
        case .f13: 105
        case .f14: 107
        case .f15: 113
        case .f16: 106
        case .f17: 64
        case .f18: 79
        case .f19: 80
        case .f20: 90
        }
    }
}

import PadModel
import Testing

@testable import SettingsUI

@Test func recordedKeysBecomeShortcuts() {
    let shortcut = KeyStroke(keyCode: 17, character: "t", flags: [.command, .shift])
    #expect(shortcut == KeyStroke([.cmd, .shift], .character("t")))
    let arrow = KeyStroke(keyCode: 126, character: nil, flags: [.command, .function, .numericPad])
    #expect(arrow == KeyStroke([.cmd], .special(.up)))
}

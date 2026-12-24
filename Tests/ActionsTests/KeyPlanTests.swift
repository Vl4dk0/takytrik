import CoreGraphics
import PadModel
import Testing

@testable import Actions

private let held = ModifierKey.rightCommand

@Test func aShortcutLiftsTheHeldKeyAndPutsItBack() {
    let control = ModifierKey.leftControl
    let arrow = control.flags.union([.maskSecondaryFn, .maskNumericPad])
    #expect(
        KeyPlan.chord(Chord(code: 123, modifiers: [.ctrl, .fn]), holding: [held]) == [
            .modifier(held.code, flags: []),
            .modifier(control.code, flags: control.flags),
            .key(123, down: true, flags: arrow),
            .key(123, down: false, flags: arrow),
            .modifier(control.code, flags: []),
            .modifier(held.code, flags: held.flags),
        ])
}

@Test func aShortcutThatUsesTheHeldModifierLeavesItDown() {
    #expect(KeyPlan.chord(Chord(code: 8, modifiers: [.cmd]), holding: [held]) == KeyPlan.tap(8, flags: held.flags))
}

@Test func theAppSwitcherCommitsAndKeepsTheHeldKeyDown() {
    var switcher = AppSwitcher()
    #expect(switcher.step(forward: true, holding: [held]) == KeyPlan.tap(48, flags: held.flags))
    #expect(
        switcher.commit(holding: [held]) == [
            .modifier(held.code, flags: []), .modifier(held.code, flags: held.flags),
        ])

    // Without a held Command the switcher presses one and releases it.
    let command = ModifierKey.leftCommand
    #expect(switcher.step(forward: true, holding: []).first == .modifier(command.code, flags: command.flags))
    #expect(switcher.commit(holding: []) == [.modifier(command.code, flags: [])])
    #expect(switcher.commit(holding: []) == [])
}

@Test func shortcutsFollowTheKeyboardLayout() {
    let us = layout(plain: [6: "z", 24: "=", 33: "["], shifted: [24: "+"])
    let slovak = layout(plain: [16: "z", 18: "+"], shifted: [:])
    func chord(_ action: NamedAction, _ layout: KeyboardLayout) -> Chord? {
        Shortcuts.stroke(for: action, in: [layout]).flatMap { Shortcuts.chord(for: $0, in: [layout]) }
    }

    #expect(chord(.undo, us) == Chord(code: 6, modifiers: [.cmd]))
    #expect(chord(.undo, slovak) == Chord(code: 16, modifiers: [.cmd]))
    #expect(chord(.back, us) == Chord(code: 33, modifiers: [.cmd]))
    #expect(chord(.back, slovak) == Chord(code: 123, modifiers: [.cmd]))
    #expect(Shortcuts.chord(for: Shortcuts.zoom(in: true, layouts: [us]), in: [us])?.code == 24)
    #expect(Shortcuts.chord(for: Shortcuts.zoom(in: true, layouts: [slovak]), in: [slovak])?.code == 18)
}

private func layout(plain: [CGKeyCode: Character], shifted: [CGKeyCode: Character]) -> KeyboardLayout {
    KeyboardLayout(characters: [
        .init(command: true, shift: false): plain,
        .init(command: true, shift: true): shifted,
    ])
}

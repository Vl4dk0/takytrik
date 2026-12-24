import CoreGraphics
import PadModel
import Synchronization
import Testing

@testable import Actions

private let held = ModifierKey.rightCommand

@Test func aShortcutLiftsTheHeldKeyAndPutsItBack() {
    let control = ModifierKey.leftControl
    let arrow = control.flags.union([.maskSecondaryFn, .maskNumericPad])
    let plan = KeyPlan.chord(Chord(code: 123, modifiers: [.ctrl, .fn]), holding: [held])
    #expect(
        plan.events == [
            .modifier(held.code, flags: []),
            .modifier(control.code, flags: control.flags),
            .key(123, down: true, flags: arrow),
            .key(123, down: false, flags: arrow),
            .modifier(control.code, flags: []),
        ])
    #expect(plan.restoring(down: [held.key], of: [held]) == [.modifier(held.code, flags: held.flags)])
    #expect(plan.restoring(down: [], of: [held]) == [])
}

/// The hand lets go at every moment of an action. The keyboard reports it at every later moment, and the key tap too or
/// not at all. The key must end up.
@Test(arguments: [Chord(code: 123, modifiers: [.ctrl]), Chord(code: 8, modifiers: [.cmd])])
func aReleaseDuringAnActionNeverLeavesTheKeyDown(chord: Chord) {
    let stepCount = 5
    for release in 0...stepCount {
        for (report, tapReport) in (release...stepCount).flatMap({ report in
            (release...stepCount + 1).map { (report, $0) }
        }) {
            let isDown = Mutex(true)
            func post(_ events: [KeyEvent]) {
                for case .modifier(held.code, let flags) in events { isDown.withLock { $0 = !flags.isEmpty } }
                for case .key(_, _, let flags) in events where flags.contains(held.flags) {
                    isDown.withLock { $0 = true }
                }
            }
            let keys = PhysicalKeys { lifted, _ in if lifted.contains(held.key) { isDown.withLock { $0 = false } } }
            keys.tapSaw(held.key, isDown: true)
            keys.hardwareSaw(held.key, isDown: true)
            func pause(_ step: Int) {
                if step == release { isDown.withLock { $0 = false } }
                if step == report { keys.hardwareSaw(held.key, isDown: false) }
                if step == tapReport { keys.tapSaw(held.key, isDown: false) }
            }

            pause(0)
            keys.beginUse(of: [held.key])
            pause(1)
            let plan = KeyPlan.chord(chord, holding: [held])
            post(plan.events)
            pause(2)
            let down = keys.areDown([held.key])
            pause(3)
            post(plan.restoring(down: down, of: [held]))
            pause(4)
            keys.endUse(of: [held.key])
            pause(5)
            #expect(!isDown.withLock { $0 }, "released at \(release), reported at \(report) and \(tapReport)")
        }
    }
}

@Test func aKeyIsDownOnlyWhileBothSourcesSaySo() {
    let lifted = Mutex<Set<HoldKey>>([])
    let keys = PhysicalKeys { stale, _ in lifted.withLock { $0.formUnion(stale) } }
    keys.tapSaw(.rightCommand, isDown: true)
    #expect(keys.areDown([.rightCommand]).isEmpty)
    keys.hardwareSaw(.rightCommand, isDown: true)
    #expect(keys.areDown([.rightCommand]) == [.rightCommand])
    keys.beginUse(of: [.rightCommand])
    keys.endUse(of: [.rightCommand])
    #expect(lifted.withLock { $0 }.isEmpty)
    keys.forget()
    #expect(lifted.withLock { $0 } == [.rightCommand])
    #expect(keys.areDown([.rightCommand]).isEmpty)
}

@Test func aShortcutThatUsesTheHeldModifierLeavesItDown() {
    #expect(
        KeyPlan.chord(Chord(code: 8, modifiers: [.cmd]), holding: [held]).events == KeyPlan.tap(8, flags: held.flags))
}

@Test func theAppSwitcherCommitsAndKeepsTheHeldKeyDown() {
    var switcher = AppSwitcher()
    #expect(switcher.step(forward: true, holding: [held]).events == KeyPlan.tap(48, flags: held.flags))
    #expect(switcher.commit(holding: [held]) == KeyPlan(events: [.modifier(held.code, flags: [])], lifted: [held]))

    // Without a held Command the switcher presses one and releases it.
    let command = ModifierKey.leftCommand
    #expect(switcher.step(forward: true, holding: []).events.first == .modifier(command.code, flags: command.flags))
    #expect(switcher.ownKey == command)
    #expect(switcher.commit(holding: []).events == [.modifier(command.code, flags: [])])
    #expect(switcher.commit(holding: []).events == [])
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

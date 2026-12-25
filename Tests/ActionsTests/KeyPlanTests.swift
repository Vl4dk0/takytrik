import CoreGraphics
import PadModel
import Synchronization
import Testing

@testable import Actions

private let commands = [HoldKey.leftCommand, .rightCommand]

@Test(arguments: commands) func aShortcutLiftsTheHeldKeyAndPutsItBack(held: HoldKey) {
    let control = HoldKey.leftControl
    let arrow = control.flags.union([.maskSecondaryFn, .maskNumericPad])
    let plan = KeyPlan.chord(Chord(code: 123, modifiers: [.ctrl, .fn]), holding: [held])
    #expect(
        plan.events == [
            .modifier(held.keyCode, flags: []),
            .modifier(control.keyCode, flags: control.flags),
            .key(123, down: true, flags: arrow),
            .key(123, down: false, flags: arrow),
            .modifier(control.keyCode, flags: []),
        ])
    #expect(plan.restoring(down: [held], of: [held]) == [.modifier(held.keyCode, flags: held.flags)])
    #expect(plan.restoring(down: [], of: [held]) == [])
}

/// The hand lets go at every moment of an action. The keyboard reports it at every later moment, and the key tap too or
/// not at all. The key must end up.
@Test(arguments: [Chord(code: 123, modifiers: [.ctrl]), Chord(code: 8, modifiers: [.cmd])], commands)
func aReleaseDuringAnActionNeverLeavesTheKeyDown(chord: Chord, held: HoldKey) {
    let stepCount = 5
    for release in 0...stepCount {
        for (report, tapReport) in (release...stepCount).flatMap({ report in
            (release...stepCount + 1).map { (report, $0) }
        }) {
            let isDown = Mutex(true)
            let keys = PhysicalKeys { lifted, _ in if lifted.contains(held) { isDown.withLock { $0 = false } } }
            keys.tapSaw(held, isDown: true)
            keys.hardwareSaw(held, isDown: true)
            var step = 0
            func pause() {
                if step == release { isDown.withLock { $0 = false } }
                if step == report { keys.hardwareSaw(held, isDown: false) }
                if step == tapReport { keys.tapSaw(held, isDown: false) }
                step += 1
            }
            func post(_ events: [KeyEvent]) {
                for case .modifier(held.keyCode, let flags) in events { isDown.withLock { $0 = !flags.isEmpty } }
                for case .key(_, _, let flags) in events where flags.contains(held.flags) {
                    isDown.withLock { $0 = true }
                }
            }

            pause()
            keys.carryOut(
                {
                    pause()
                    return KeyPlan.chord(chord, holding: $0)
                },
                holding: [held],
                post: { events in
                    // The second call restores the key, so the hand also moves between the check and the events.
                    if step == 3 { pause() }
                    post(events)
                    pause()
                }
            )
            pause()
            #expect(step == stepCount + 1)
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

@Test(arguments: commands) func aShortcutThatUsesTheHeldModifierLeavesItDown(held: HoldKey) {
    #expect(
        KeyPlan.chord(Chord(code: 8, modifiers: [.cmd]), holding: [held]).events == KeyPlan.tap(8, flags: held.flags))
}

@Test(arguments: commands) func theAppSwitcherCommitsAndKeepsTheHeldKeyDown(held: HoldKey) {
    var switcher = AppSwitcher()
    #expect(switcher.step(forward: true, holding: [held]).events == KeyPlan.tap(48, flags: held.flags))
    #expect(switcher.commit(holding: [held]) == KeyPlan(events: [.modifier(held.keyCode, flags: [])], lifted: [held]))

    // Without a held Command the switcher presses one and releases it.
    let command = HoldKey.leftCommand
    #expect(switcher.step(forward: true, holding: []).events.first == .modifier(command.keyCode, flags: command.flags))
    #expect(switcher.ownKey == command)
    #expect(switcher.commit(holding: []).events == [.modifier(command.keyCode, flags: [])])
    #expect(switcher.commit(holding: []).events == [])
}

@Test func shortcutsFollowTheKeyboardLayout() {
    let us = layout(plain: [6: "z", 24: "="], shifted: [24: "+"])
    let slovak = layout(plain: [16: "z", 18: "+"], shifted: [:])
    func chord(_ action: NamedAction, _ layout: KeyboardLayout) -> Chord? {
        Shortcuts.stroke(for: action).flatMap { Shortcuts.chord(for: $0, in: [layout]) }
    }

    #expect(chord(.undo, us) == Chord(code: 6, modifiers: [.cmd]))
    #expect(chord(.undo, slovak) == Chord(code: 16, modifiers: [.cmd]))
    #expect(Shortcuts.chord(for: Shortcuts.zoom(in: true, layouts: [us]), in: [us])?.code == 24)
    #expect(Shortcuts.chord(for: Shortcuts.zoom(in: true, layouts: [slovak]), in: [slovak])?.code == 18)
}

private func layout(plain: [CGKeyCode: Character], shifted: [CGKeyCode: Character]) -> KeyboardLayout {
    KeyboardLayout(characters: [
        .init(command: true, shift: false): plain,
        .init(command: true, shift: true): shifted,
    ])
}

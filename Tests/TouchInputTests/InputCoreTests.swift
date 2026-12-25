import CoreGraphics
import Foundation
import PadModel
import Synchronization
import Testing

@testable import TouchInput

/// Logs its input and always gives the same rule.
private struct FixedEngine: GestureEngine {
    final class Log: Sendable {
        let kinds = Mutex<[InputEvent.Kind]>([])
        var all: [InputEvent.Kind] { kinds.withLock { $0 } }
    }

    let rule: PointerRule
    let log: Log

    mutating func setLayout(_ layout: ResolvedLayout) -> [PadEvent] { [] }

    mutating func process(_ event: InputEvent) -> [PadEvent] {
        log.kinds.withLock { $0.append(event.kind) }
        return []
    }

    func pointerRule(at time: TimeInterval) -> PointerRule { rule }
}

@Suite struct InputCoreTests {
    private let log = FixedEngine.Log()
    private static let rightCommand = CGEventFlags(rawValue: CGEventFlags.maskCommand.rawValue | 0x10)
    private static let leftCommand = CGEventFlags(rawValue: CGEventFlags.maskCommand.rawValue | 0x8)
    private static let finger = TouchFrame(
        pad: CGSize(width: 125, height: 77),
        contacts: [.init(id: 1, position: CGPoint(x: 60, y: 40), size: 9)]
    )
    private static let noFinger = TouchFrame(pad: finger.pad, contacts: [])

    private func makeCore(_ rule: PointerRule = .block, key: Set<PadKey> = [.rightCommand]) -> InputCore {
        InputCore(engine: FixedEngine(rule: rule, log: log), key: key) { _ in }
    }

    private func press(_ core: inout InputCore, at time: Double = 0) {
        core.modifierChanged(.rightCommand, flags: Self.rightCommand, isSecureInput: false, at: time)
    }

    private func release(_ core: inout InputCore, at time: Double) {
        core.modifierChanged(.rightCommand, flags: [], isSecureInput: false, at: time)
    }

    @Test func onlyTheExactKeysOpenThePad() {
        var core = makeCore()
        core.modifierChanged(.leftCommand, flags: Self.leftCommand, isSecureInput: false, at: 0)
        core.modifierChanged(.leftCommand, flags: [], isSecureInput: false, at: 1)
        core.modifierChanged(.rightCommand, flags: Self.rightCommand, isSecureInput: true, at: 2)
        release(&core, at: 3)
        let withShift = Self.rightCommand.union(.init(rawValue: CGEventFlags.maskShift.rawValue | 0x4))
        core.modifierChanged(.rightCommand, flags: withShift, isSecureInput: false, at: 4)
        #expect(log.all.isEmpty)

        var pair = makeCore(key: [.rightCommand, .rightShift])
        press(&pair)
        #expect(log.all.isEmpty)
        pair.modifierChanged(.rightShift, flags: withShift, isSecureInput: false, at: 1)
        #expect(log.all == [.holdBegan])
    }

    @Test(arguments: [HoldKey.leftCommand, .rightCommand])
    func aHoldBelongsToTheCommandThatOpenedIt(own: HoldKey) {
        let other: HoldKey = own == .leftCommand ? .rightCommand : .leftCommand
        let ownFlags = own == .leftCommand ? Self.leftCommand : Self.rightCommand
        let otherFlags = own == .leftCommand ? Self.rightCommand : Self.leftCommand
        var core = makeCore(key: [.command])
        core.modifierChanged(own, flags: ownFlags, isSecureInput: false, at: 0)
        #expect(core.heldKeys == [own])
        core.keyReleased(other, at: 1)
        #expect(log.all == [.holdBegan])

        core.modifierChanged(other, flags: ownFlags.union(otherFlags), isSecureInput: false, at: 2)
        core.modifierChanged(other, flags: ownFlags, isSecureInput: false, at: 3)
        core.modifierChanged(other, flags: ownFlags.union(otherFlags), isSecureInput: false, at: 4)
        #expect(log.all == [.holdBegan, .keyTyped])
        core.modifierChanged(own, flags: otherFlags, isSecureInput: false, at: 5)
        core.modifierChanged(own, flags: ownFlags.union(otherFlags), isSecureInput: false, at: 6)
        core.modifierChanged(own, flags: otherFlags, isSecureInput: false, at: 7)
        core.modifierChanged(other, flags: [], isSecureInput: false, at: 8)
        #expect(log.all == [.holdBegan, .keyTyped, .holdEnded])

        core.modifierChanged(other, flags: otherFlags, isSecureInput: false, at: 9)
        #expect(core.heldKeys == [other])
        // An action lifts the key, so only the keyboard itself reports the release.
        core.sawSyntheticKey(at: 10)
        core.keyReleased(other, at: 10.1)
        #expect(log.all == [.holdBegan, .keyTyped, .holdEnded, .holdBegan, .holdEnded])
    }

    @Test func aShortcutClosesThePadUntilTheNextHold() {
        var core = makeCore()
        press(&core)
        core.keyTyped(at: 1)
        core.keyTyped(at: 2)
        #expect(core.pointer(.moved, at: 2) == .pass)
        #expect(core.needsPointerTap(at: 2) == false)
        release(&core, at: 3)
        press(&core, at: 4)
        #expect(log.all == [.holdBegan, .keyTyped, .holdEnded, .holdBegan])
    }

    @Test func aMissedReleaseEndsTheHoldButAFakeLiftDoesNot() {
        var core = makeCore()
        press(&core)
        for step in 1...3 { core.check(areKeysDown: false, isSecureInput: false, at: Double(step) / 20) }
        #expect(log.all == [.holdBegan], "macOS may not report the state of this key at all")

        core.check(areKeysDown: true, isSecureInput: false, at: 1)
        core.check(areKeysDown: false, isSecureInput: false, at: 1.05)
        core.sawSyntheticKey(at: 1.06)
        for step in 0..<10 { core.check(areKeysDown: false, isSecureInput: false, at: 1.1 + Double(step) / 20) }
        #expect(log.all == [.holdBegan])

        core.check(areKeysDown: false, isSecureInput: false, at: 2.1)
        core.check(areKeysDown: false, isSecureInput: false, at: 2.15)
        #expect(log.all == [.holdBegan, .holdEnded])
    }

    @Test func thePointerIsFreeOutsideAHold() {
        var core = makeCore(.block)
        #expect(core.pointer(.moved, at: 0) == .pass)
        #expect(core.pointer(.down(button: 0), at: 0) == .pass)
        press(&core)
        #expect(core.pointer(.dragged(button: 0), at: 1) == .pass, "the app has the press, so it needs the drag")
        #expect(core.pointer(.up(button: 0), at: 1) == .pass)
        #expect(core.pointer(.moved, at: 1) == .block)
        release(&core, at: 2)
        #expect(core.pointer(.moved, at: 2) == .pass)
        #expect(core.needsPointerTap(at: 2) == false)
    }

    @Test func aButtonReleaseFollowsItsPress() {
        var core = makeCore(.block)
        press(&core)
        #expect(core.pointer(.down(button: 0), at: 1) == .block)
        release(&core, at: 2)
        #expect(core.needsPointerTap(at: 2.5) == true)
        #expect(core.pointer(.moved, at: 2.5) == .pass)
        #expect(core.pointer(.up(button: 0), at: 2.5) == .block)
        #expect(core.needsPointerTap(at: 2.5) == false)
    }

    /// The wait for the button counts from the release of the key, also when a shortcut closed the pad before.
    @Test func aButtonReleaseFollowsItsPressAfterAShortcut() {
        var core = makeCore(.block)
        press(&core)
        #expect(core.pointer(.down(button: 0), at: 1) == .block)
        core.keyTyped(at: 1.5)
        #expect(core.needsPointerTap(at: 2.4) == true)
        release(&core, at: 2.4)
        #expect(core.needsPointerTap(at: 3.3) == true)
        #expect(core.pointer(.up(button: 0), at: 3.3) == .block)
    }

    @Test func aReleaseThatNobodySawDoesNotEatTheNextOne() {
        var core = makeCore(.block)
        press(&core)
        #expect(core.pointer(.down(button: 0), at: 1) == .block)
        core.keyTyped(at: 1.5)
        #expect(core.needsPointerTap(at: 2.6) == false)
        // With the tap off the button goes up at 2.7 and down at 2.8, unseen.
        release(&core, at: 3)
        #expect(core.needsPointerTap(at: 3) == false)
        #expect(core.pointer(.up(button: 0), at: 3.5) == .pass)
    }

    @Test func aSilentPadFreesThePointerAndKeepsTheHold() {
        var core = makeCore()
        press(&core)
        core.touched(Self.finger, pad: 0, at: 1)
        core.touched(Self.noFinger, pad: 1, at: 1.5)
        #expect(core.pointer(.moved, at: 1.7) == .block)
        #expect(core.pointer(.moved, at: 1.9) == .pass)
        #expect(core.pointer(.down(button: 0), at: 1.9) == .pass)
        core.check(areKeysDown: true, isSecureInput: false, at: 60)
        core.touched(Self.finger, pad: 0, at: 60)
        #expect(core.pointer(.moved, at: 60) == .block)
        #expect(log.all == [.holdBegan, .touches(Self.finger), .touches(Self.finger)])
    }

    @Test func lostTapsEndTheHoldBeforeTheFingersLift() {
        var core = makeCore()
        press(&core)
        core.touched(Self.finger, pad: 0, at: 1)
        #expect(core.pointer(.down(button: 0), at: 1) == .block)
        core.interrupt(at: 2)
        #expect(core.pointer(.up(button: 0), at: 2.1) == .pass)
        #expect(log.all == [.holdBegan, .touches(Self.finger), .pressed, .holdEnded, .touches(Self.noFinger)])
    }
}

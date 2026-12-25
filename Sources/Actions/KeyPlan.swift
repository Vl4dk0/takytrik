import CoreGraphics
import PadModel

/// A key code with the modifiers that go with it.
struct Chord: Equatable, Sendable {
    var code: CGKeyCode
    var modifiers: Set<KeyStroke.Modifier> = []

    var keyFlags: CGEventFlags { SpecialKey(keyCode: code)?.automaticFlags ?? [] }
}

/// One keyboard event to post.
enum KeyEvent: Equatable, Sendable {
    /// A modifier goes down or up. `flags` holds what is down after it.
    case modifier(CGKeyCode, flags: CGEventFlags)
    case key(CGKeyCode, down: Bool, flags: CGEventFlags)
    case text(String, down: Bool)
}

/// The events that type something while the user holds modifiers of their own.
struct KeyPlan: Equatable, Sendable {
    var events: [KeyEvent] = []
    /// Keys of the user that the events lift. They go down again afterwards, if a hand still holds them.
    var lifted: [HoldKey] = []

    /// The events that press the lifted keys again. `down` are the user's keys that a hand holds at this moment.
    func restoring(down: Set<HoldKey>, of held: [HoldKey]) -> [KeyEvent] {
        var pressed = held.filter { down.contains($0) && !lifted.contains($0) }
        return lifted.reversed().filter { down.contains($0) }.map { key in
            pressed.append(key)
            return .modifier(key.keyCode, flags: Self.flags(of: pressed))
        }
    }

    static func chord(_ chord: Chord, holding held: [HoldKey]) -> KeyPlan {
        around(chord.modifiers, holding: held) { flags in
            tap(chord.code, flags: flags.union(chord.keyFlags))
        }
    }

    /// Return and Tab are real keys, so that fields react to them. The rest goes as Unicode strings.
    static func text(_ text: String, holding held: [HoldKey]) -> KeyPlan {
        around([], holding: held) { _ in
            var events: [KeyEvent] = []
            var run = ""
            func flush() {
                guard !run.isEmpty else { return }
                events += [.text(run, down: true), .text(run, down: false)]
                run = ""
            }
            for character in text {
                if character.isNewline || character == "\t" {
                    flush()
                    events += tap((character == "\t" ? SpecialKey.tab : .return).keyCode, flags: [])
                } else {
                    // One event carries about 20 UTF-16 units.
                    if run.utf16.count + character.utf16.count > 20 { flush() }
                    run.append(character)
                }
            }
            flush()
            return events
        }
    }

    /// Releases keys while others stay down.
    static func lift(_ keys: Set<HoldKey>, stillDown: Set<HoldKey>) -> [KeyEvent] {
        let flags = flags(of: HoldKey.postable.filter(stillDown.contains))
        return HoldKey.postable.filter(keys.contains).map { .modifier($0.keyCode, flags: flags) }
    }

    static func tap(_ code: CGKeyCode, flags: CGEventFlags) -> [KeyEvent] {
        [.key(code, down: true, flags: flags), .key(code, down: false, flags: flags)]
    }

    static func flags(of keys: [HoldKey]) -> CGEventFlags {
        keys.reduce(into: []) { $0.formUnion($1.flags) }
    }

    /// Lifts the held modifiers that are not wanted, and presses the missing ones for the time of `body`.
    private static func around(
        _ wanted: Set<KeyStroke.Modifier>,
        holding held: [HoldKey],
        body: (CGEventFlags) -> [KeyEvent]
    ) -> KeyPlan {
        var down = held
        var events: [KeyEvent] = []
        func press(_ key: HoldKey) {
            down.append(key)
            events.append(.modifier(key.keyCode, flags: flags(of: down)))
        }
        func lift(_ key: HoldKey) {
            down.removeAll { $0 == key }
            events.append(.modifier(key.keyCode, flags: flags(of: down)))
        }

        let lifted = held.filter { !wanted.contains($0.modifier) }
        lifted.forEach(lift)
        let pressed = [HoldKey.leftControl, .leftOption, .leftShift, .leftCommand]
            .filter { key in wanted.contains(key.modifier) && !held.contains { $0.modifier == key.modifier } }
        pressed.forEach(press)

        var bodyFlags = flags(of: down)
        if wanted.contains(.fn) { bodyFlags.insert(.maskSecondaryFn) }
        events += body(bodyFlags)

        pressed.reversed().forEach(lift)
        return KeyPlan(events: events, lifted: lifted)
    }
}

extension PhysicalKeys {
    /// Posts a plan for the held keys, and presses those it lifted again if a hand still holds them.
    func carryOut(_ plan: ([HoldKey]) -> KeyPlan, holding held: [HoldKey], post: ([KeyEvent]) -> Void) {
        let heldKeys = Set(held)
        beginUse(of: heldKeys)
        let plan = plan(held)
        post(plan.events)
        post(plan.restoring(down: areDown(heldKeys), of: held))
        endUse(of: heldKeys)
    }
}

/// The Command+Tab switcher, which stays open while Command is down.
struct AppSwitcher {
    private var isOpen = false
    private var pressedCommand = false

    /// The key that the switcher itself holds down.
    var ownKey: HoldKey? { pressedCommand ? .leftCommand : nil }

    mutating func step(forward: Bool, holding held: [HoldKey]) -> KeyPlan {
        var events: [KeyEvent] = []
        var command = held.first { $0.modifier == .cmd }
        if command == nil {
            command = .leftCommand
            if !pressedCommand {
                events.append(.modifier(HoldKey.leftCommand.keyCode, flags: HoldKey.leftCommand.flags))
                pressedCommand = true
            }
        }
        isOpen = true
        let flags = command?.flags ?? .maskCommand
        if forward {
            events += KeyPlan.tap(SpecialKey.tab.keyCode, flags: flags)
        } else {
            let shift = HoldKey.leftShift
            events.append(.modifier(shift.keyCode, flags: flags.union(shift.flags)))
            events += KeyPlan.tap(SpecialKey.tab.keyCode, flags: flags.union(shift.flags))
            events.append(.modifier(shift.keyCode, flags: flags))
        }
        return KeyPlan(events: events)
    }

    /// Lifts Command, which picks the app.
    mutating func commit(holding held: [HoldKey]) -> KeyPlan {
        guard isOpen else { return KeyPlan() }
        let commands = held.filter { $0.modifier == .cmd }
        var down = held
        if pressedCommand { down.append(.leftCommand) }
        var events: [KeyEvent] = []
        for key in down where key.modifier == .cmd {
            down.removeAll { $0 == key }
            events.append(.modifier(key.keyCode, flags: KeyPlan.flags(of: down)))
        }
        self = AppSwitcher()
        return KeyPlan(events: events, lifted: commands)
    }
}

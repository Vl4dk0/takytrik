import CoreGraphics
import PadModel

/// A modifier key on one side of the keyboard.
struct ModifierKey: Equatable, Sendable {
    let key: HoldKey
    let code: CGKeyCode
    let modifier: KeyStroke.Modifier
    /// The general flag of the modifier and the bit that names the side.
    let flags: CGEventFlags

    private init(_ key: HoldKey, _ code: CGKeyCode, _ modifier: KeyStroke.Modifier, side: UInt64) {
        self.key = key
        self.code = code
        self.modifier = modifier
        flags = modifier.flag.union(CGEventFlags(rawValue: side))
    }

    static let leftControl = ModifierKey(.leftControl, 59, .ctrl, side: 0x0001)
    static let rightControl = ModifierKey(.rightControl, 62, .ctrl, side: 0x2000)
    static let leftOption = ModifierKey(.leftOption, 58, .opt, side: 0x0020)
    static let rightOption = ModifierKey(.rightOption, 61, .opt, side: 0x0040)
    static let leftShift = ModifierKey(.leftShift, 56, .shift, side: 0x0002)
    static let rightShift = ModifierKey(.rightShift, 60, .shift, side: 0x0004)
    static let leftCommand = ModifierKey(.leftCommand, 55, .cmd, side: 0x0008)
    static let rightCommand = ModifierKey(.rightCommand, 54, .cmd, side: 0x0010)

    /// Without fn: pressing or lifting it alone starts the system's Globe key action.
    static let all = [
        leftControl, rightControl, leftOption, rightOption, leftShift, rightShift, leftCommand, rightCommand,
    ]
}

extension KeyStroke.Modifier {
    var flag: CGEventFlags {
        switch self {
        case .ctrl: .maskControl
        case .opt: .maskAlternate
        case .shift: .maskShift
        case .cmd: .maskCommand
        case .fn: .maskSecondaryFn
        }
    }
}

/// A key code with the modifiers that go with it.
struct Chord: Equatable, Sendable {
    var code: CGKeyCode
    var modifiers: Set<KeyStroke.Modifier> = []

    /// Flags that a real keyboard adds to these keys. System shortcuts do not match without them.
    var keyFlags: CGEventFlags {
        switch code {
        case 123...126: [.maskSecondaryFn, .maskNumericPad]
        // F1 to F20, home, end, page up, page down, forward delete.
        case 64, 79, 80, 90, 96...101, 103, 105...107, 109, 111, 113, 115...122: .maskSecondaryFn
        default: []
        }
    }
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
    var lifted: [ModifierKey] = []

    /// The events that press the lifted keys again. `down` are the user's keys that a hand holds at this moment.
    func restoring(down: Set<HoldKey>, of held: [ModifierKey]) -> [KeyEvent] {
        var pressed = held.filter { down.contains($0.key) && !lifted.contains($0) }
        return lifted.reversed().filter { down.contains($0.key) }.map { key in
            pressed.append(key)
            return .modifier(key.code, flags: Self.flags(of: pressed))
        }
    }

    static func chord(_ chord: Chord, holding held: [ModifierKey]) -> KeyPlan {
        around(chord.modifiers, holding: held) { flags in
            tap(chord.code, flags: flags.union(chord.keyFlags))
        }
    }

    /// Return and Tab are real keys, so that fields react to them. The rest goes as Unicode strings.
    static func text(_ text: String, holding held: [ModifierKey]) -> KeyPlan {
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
                    events += tap(character == "\t" ? 48 : 36, flags: [])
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
        let flags = flags(of: ModifierKey.all.filter { stillDown.contains($0.key) })
        return ModifierKey.all.filter { keys.contains($0.key) }.map { .modifier($0.code, flags: flags) }
    }

    static func tap(_ code: CGKeyCode, flags: CGEventFlags) -> [KeyEvent] {
        [.key(code, down: true, flags: flags), .key(code, down: false, flags: flags)]
    }

    static func flags(of keys: [ModifierKey]) -> CGEventFlags {
        keys.reduce(into: []) { $0.formUnion($1.flags) }
    }

    /// Lifts the held modifiers that are not wanted, and presses the missing ones for the time of `body`.
    private static func around(
        _ wanted: Set<KeyStroke.Modifier>,
        holding held: [ModifierKey],
        body: (CGEventFlags) -> [KeyEvent]
    ) -> KeyPlan {
        var down = held
        var events: [KeyEvent] = []
        func press(_ key: ModifierKey) {
            down.append(key)
            events.append(.modifier(key.code, flags: flags(of: down)))
        }
        func lift(_ key: ModifierKey) {
            down.removeAll { $0 == key }
            events.append(.modifier(key.code, flags: flags(of: down)))
        }

        let lifted = held.filter { !wanted.contains($0.modifier) }
        lifted.forEach(lift)
        let pressed = [ModifierKey.leftControl, .leftOption, .leftShift, .leftCommand]
            .filter { key in wanted.contains(key.modifier) && !held.contains { $0.modifier == key.modifier } }
        pressed.forEach(press)

        var bodyFlags = flags(of: down)
        if wanted.contains(.fn) { bodyFlags.insert(.maskSecondaryFn) }
        events += body(bodyFlags)

        pressed.reversed().forEach(lift)
        return KeyPlan(events: events, lifted: lifted)
    }
}

/// The Command+Tab switcher, which stays open while Command is down.
struct AppSwitcher {
    private var isOpen = false
    private var pressedCommand = false

    /// The key that the switcher itself holds down.
    var ownKey: ModifierKey? { pressedCommand ? .leftCommand : nil }

    mutating func step(forward: Bool, holding held: [ModifierKey]) -> KeyPlan {
        var events: [KeyEvent] = []
        var command = held.first { $0.modifier == .cmd }
        if command == nil {
            command = .leftCommand
            if !pressedCommand {
                events.append(.modifier(ModifierKey.leftCommand.code, flags: ModifierKey.leftCommand.flags))
                pressedCommand = true
            }
        }
        isOpen = true
        let flags = command?.flags ?? .maskCommand
        if forward {
            events += KeyPlan.tap(48, flags: flags)
        } else {
            let shift = ModifierKey.leftShift
            events.append(.modifier(shift.code, flags: flags.union(shift.flags)))
            events += KeyPlan.tap(48, flags: flags.union(shift.flags))
            events.append(.modifier(shift.code, flags: flags))
        }
        return KeyPlan(events: events)
    }

    /// Lifts Command, which picks the app.
    mutating func commit(holding held: [ModifierKey]) -> KeyPlan {
        guard isOpen else { return KeyPlan() }
        let commands = held.filter { $0.modifier == .cmd }
        var down = held
        if pressedCommand { down.append(.leftCommand) }
        var events: [KeyEvent] = []
        for key in down where key.modifier == .cmd {
            down.removeAll { $0 == key }
            events.append(.modifier(key.code, flags: KeyPlan.flags(of: down)))
        }
        self = AppSwitcher()
        return KeyPlan(events: events, lifted: commands)
    }
}

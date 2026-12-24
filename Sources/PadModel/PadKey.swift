/// A choice of key that opens the pad while it is held. The raw value is its name in the config file.
public enum PadKey: String, Sendable, Hashable, CaseIterable, Codable {
    case command, leftCommand, rightCommand
    case option, leftOption, rightOption
    case control, leftControl, rightControl
    case shift, leftShift, rightShift
    case fn

    /// The keys that fit this choice. One of them is enough.
    public var keys: Set<HoldKey> {
        switch self {
        case .command: [.leftCommand, .rightCommand]
        case .leftCommand: [.leftCommand]
        case .rightCommand: [.rightCommand]
        case .option: [.leftOption, .rightOption]
        case .leftOption: [.leftOption]
        case .rightOption: [.rightOption]
        case .control: [.leftControl, .rightControl]
        case .leftControl: [.leftControl]
        case .rightControl: [.rightControl]
        case .shift: [.leftShift, .rightShift]
        case .leftShift: [.leftShift]
        case .rightShift: [.rightShift]
        case .fn: [.fn]
        }
    }

    /// Reads well inside a sentence.
    public var label: String {
        switch self {
        case .command: "either Command"
        case .leftCommand: "left Command"
        case .rightCommand: "right Command"
        case .option: "either Option"
        case .leftOption: "left Option"
        case .rightOption: "right Option"
        case .control: "either Control"
        case .leftControl: "left Control"
        case .rightControl: "right Control"
        case .shift: "either Shift"
        case .leftShift: "left Shift"
        case .rightShift: "right Shift"
        case .fn: "fn"
        }
    }
}

extension Set<PadKey> {
    public var label: String {
        PadKey.allCases.filter(contains).map(\.label).joined(separator: " + ")
    }

    /// Adds a key, and removes the choices that name the same key in another way.
    public mutating func choose(_ key: PadKey) {
        self = filter { $0.keys.isDisjoint(with: key.keys) }
        insert(key)
    }

    /// Whether exactly these keys are down: one for each choice, and no other.
    public func isMatched(by down: Set<HoldKey>) -> Bool {
        down.count == count && allSatisfy { !$0.keys.isDisjoint(with: down) }
    }
}

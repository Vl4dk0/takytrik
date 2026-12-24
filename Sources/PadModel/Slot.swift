/// One part of a layout. In the config file an absent key inherits and `null` is off.
public enum Slot<Value: Sendable & Hashable>: Sendable, Hashable {
    /// Takes the value from Everything. In Everything itself it means off.
    case inherit
    case off
    case set(Value)

    func resolved(over base: Slot) -> Value? {
        switch (self, base) {
        case (.set(let value), _), (.inherit, .set(let value)): value
        case (.off, _), (.inherit, .off), (.inherit, .inherit): nil
        }
    }
}

extension KeyedDecodingContainer {
    func decodeSlot<Value: Decodable>(_ type: Value.Type, forKey key: Key) throws -> Slot<Value> {
        guard contains(key) else { return .inherit }
        return try decodeNil(forKey: key) ? .off : .set(decode(type, forKey: key))
    }
}

extension KeyedEncodingContainer {
    mutating func encodeSlot<Value: Encodable>(_ slot: Slot<Value>, forKey key: Key) throws {
        switch slot {
        case .inherit: break
        case .off: try encodeNil(forKey: key)
        case .set(let value): try encode(value, forKey: key)
        }
    }
}

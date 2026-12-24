struct AnyKey: CodingKey {
    let stringValue: String
    let intValue: Int? = nil

    init(_ string: String) { stringValue = string }
    init(stringValue: String) { self.init(stringValue) }
    init?(intValue: Int) { nil }
}

extension Decoder {
    /// A container that rejects keys it does not know. `JSONDecoder` skips them, which would hide a typo.
    func strictContainer<Key: CodingKey & CaseIterable>(
        keyedBy type: Key.Type,
        alsoAllowing extra: Set<String> = []
    ) throws -> KeyedDecodingContainer<Key> {
        let known = Set(Key.allCases.map(\.stringValue)).union(extra)
        let found = try container(keyedBy: AnyKey.self).allKeys.map(\.stringValue)
        if let unknown = found.filter({ !known.contains($0) }).min() {
            throw problem("unknown key \"\(unknown)\"; expected \(known.sorted().joined(separator: ", "))")
        }
        return try container(keyedBy: type)
    }

    func problem(_ message: String) -> DecodingError {
        .dataCorrupted(.init(codingPath: codingPath, debugDescription: message))
    }
}

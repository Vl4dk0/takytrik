import CoreGraphics
import PadModel

/// Reads the private 96-byte `MTTouch` records of the MultitouchSupport framework by byte offset.
///
/// Apple does not document them. OpenMultitouchSupport and Karabiner-Elements read the same fields.
struct FrameParser {
    struct Malformed: Error, Equatable {
        let reason: String
    }

    static let recordSize = 96
    private static let mostRecords = 32

    /// Size of the pad in millimetres.
    let pad: CGSize
    /// Added to the finger number, which every pad counts on its own.
    let firstID: Int

    /// One strange value rejects the whole frame, because a frame with a finger missing looks like a lift.
    func parse(_ records: UnsafeRawPointer?, count: Int) throws(Malformed) -> TouchFrame {
        guard (0...Self.mostRecords).contains(count) else { throw Malformed(reason: "\(count) records") }
        var contacts: [TouchFrame.Contact] = []
        for index in 0..<count {
            guard let records else { throw Malformed(reason: "no data for \(count) records") }
            let record = UnsafeRawBufferPointer(start: records + index * Self.recordSize, count: Self.recordSize)
            guard let contact = try contact(record) else { continue }
            guard !contacts.contains(where: { $0.id == contact.id }) else {
                throw Malformed(reason: "finger \(contact.id) twice")
            }
            contacts.append(contact)
        }
        return TouchFrame(pad: pad, contacts: contacts)
    }

    /// `nil` for a finger that is near the surface without touching it.
    private func contact(_ record: UnsafeRawBufferPointer) throws(Malformed) -> TouchFrame.Contact? {
        let finger = record.loadUnaligned(fromByteOffset: 16, as: Int32.self)
        let state = record.loadUnaligned(fromByteOffset: 20, as: Int32.self)
        let x = Double(record.loadUnaligned(fromByteOffset: 32, as: Float.self))
        let y = Double(record.loadUnaligned(fromByteOffset: 36, as: Float.self))
        let majorAxis = Double(record.loadUnaligned(fromByteOffset: 60, as: Float.self))

        guard (0...7).contains(state) else { throw Malformed(reason: "state \(state)") }
        // 3 is a finger that lands, 4 one that rests. The others approach, lift or are gone.
        guard state == 3 || state == 4 else { return nil }
        let surface = -0.1...1.1
        guard surface.contains(x), surface.contains(y) else { throw Malformed(reason: "position \(x), \(y)") }
        guard (0...200).contains(majorAxis) else { throw Malformed(reason: "size \(majorAxis)") }
        return .init(
            id: firstID + Int(finger),
            position: CGPoint(x: x * pad.width, y: y * pad.height),
            size: majorAxis
        )
    }
}

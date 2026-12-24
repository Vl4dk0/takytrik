import CoreGraphics
import Foundation
import Testing

@testable import TouchInput

private struct Record {
    var finger: Int32 = 1
    var state: Int32 = 4
    var x: Float = 0.5
    var y: Float = 0.25
    var size: Float = 9

    var bytes: [UInt8] {
        var data = [UInt8](repeating: 0, count: FrameParser.recordSize)
        data.withUnsafeMutableBytes {
            $0.storeBytes(of: finger, toByteOffset: 16, as: Int32.self)
            $0.storeBytes(of: state, toByteOffset: 20, as: Int32.self)
            $0.storeBytes(of: x, toByteOffset: 32, as: Float.self)
            $0.storeBytes(of: y, toByteOffset: 36, as: Float.self)
            $0.storeBytes(of: size, toByteOffset: 60, as: Float.self)
        }
        return data
    }
}

private let parser = FrameParser(pad: CGSize(width: 120, height: 80), firstID: 100)

@Test func framesAreInMillimetresAndHoldOnlyTouchingFingers() throws {
    let records = [Record(), Record(finger: 2, state: 2), Record(finger: 3, state: 7)].flatMap(\.bytes)
    let frame = try records.withUnsafeBytes { try parser.parse($0.baseAddress, count: 3) }
    #expect(frame.contacts == [.init(id: 101, position: CGPoint(x: 60, y: 20), size: 9)])
    #expect(try parser.parse(nil, count: 0).contacts.isEmpty)
}

@Test(arguments: [
    Record(state: 8), Record(x: .nan), Record(y: 40), Record(size: -.infinity), Record(finger: 7),
])
private func oneStrangeRecordRejectsTheFrame(strange: Record) {
    let records = [Record(finger: 7), strange].flatMap(\.bytes)
    #expect(throws: FrameParser.Malformed.self) {
        try records.withUnsafeBytes { try parser.parse($0.baseAddress, count: 2) }
    }
    #expect(throws: FrameParser.Malformed.self) { try parser.parse(nil, count: 1) }
    #expect(throws: FrameParser.Malformed.self) { try parser.parse(nil, count: -1) }
}

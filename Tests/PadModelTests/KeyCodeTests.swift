import PadModel
import Testing

@Test func everyKeyHasACodeOfItsOwn() {
    for key in SpecialKey.allCases { #expect(SpecialKey(keyCode: key.keyCode) == key) }
    for key in HoldKey.allCases {
        #expect(HoldKey(keyCode: key.keyCode) == key)
        #expect(HoldKey.allCases.filter { $0.isDown(in: key.flags) } == [key])
    }
    let codes = SpecialKey.allCases.map(\.keyCode) + HoldKey.allCases.map(\.keyCode)
    #expect(Set(codes).count == codes.count)
    #expect(SpecialKey(keyCode: 76) == .return, "Enter on the number pad")
    #expect(!HoldKey.postable.contains(.fn))
}

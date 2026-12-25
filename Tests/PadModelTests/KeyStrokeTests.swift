import PadModel
import Testing

@Test(arguments: [
    ("cmd+shift+T", "shift+cmd+t", "⇧⌘T"),
    ("ctrl+pageDown", "ctrl+pageDown", "⌃⇟"),
    ("cmd+plus", "cmd+plus", "⌘+"),
    ("cmd+shift+\\", "shift+cmd+backslash", "⇧⌘\\"),
    ("f5", "f5", "F5"),
])
func shortcutsAreReadAndWritten(text: String, string: String, symbols: String) throws {
    let stroke = try KeyStroke(parsing: text)
    #expect(stroke.string == string)
    #expect(stroke.symbols == symbols)
}

@Test(arguments: ["", "cmd+", "cmd++", "cmd+enter", "t+cmd"])
func unknownShortcutsAreRejected(text: String) {
    #expect(throws: KeyStroke.ParseError.self) { try KeyStroke(parsing: text) }
}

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

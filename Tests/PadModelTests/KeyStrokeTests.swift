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

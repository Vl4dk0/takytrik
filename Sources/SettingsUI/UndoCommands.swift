import SwiftUI

/// Undo and Redo of the Edit menu, for changes of the config.
public struct UndoCommands: View {
    private let model: SettingsModel

    public init(model: SettingsModel) {
        self.model = model
    }

    public var body: some View {
        Button(model.undoableEdit.map { "Undo \($0.name)" } ?? "Undo", action: model.undo)
            .keyboardShortcut("z")
            .disabled(model.undoableEdit == nil)
        Button(model.redoableEdit.map { "Redo \($0.name)" } ?? "Redo", action: model.redo)
            .keyboardShortcut("z", modifiers: [.command, .shift])
            .disabled(model.redoableEdit == nil)
    }
}

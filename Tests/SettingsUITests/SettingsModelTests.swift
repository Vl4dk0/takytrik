import ConfigStore
import Foundation
import PadModel
import Testing

@testable import SettingsUI

nonisolated private let own = "com.example.own"
nonisolated private let inheriting = "com.example.inheriting"
nonisolated private let copy = PadButton(.named(.copy))
nonisolated private let paste = PadButton(.named(.paste))
nonisolated private let mute = PadButton(.named(.mute))

/// Runs `body` on a config where Everything and one app have three buttons and a left slider each.
private func withModel(_ body: (SettingsModel) throws -> Void) throws {
    let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: folder) }
    let config = Config(
        shapes: Config.initial.shapes,
        everything: Layout(
            buttons: [copy, paste, mute],
            left: .set(.named(.brightness)),
            shapes: ["Circle": .set(.named(.mute))]
        ),
        apps: [
            AppLayout(app: own, layout: Layout(buttons: [mute, copy, paste], left: .set(.named(.scroll)))),
            AppLayout(app: inheriting),
        ]
    )
    try config.fileData().write(to: folder.appending(path: "config.json"))
    try body(SettingsModel(file: ConfigFile(folder: folder)))
}

extension Config {
    fileprivate func circle(in app: String?) -> Action? { action(ofShape: "Circle", for: app) }
}

extension SettingsModel {
    fileprivate func savedConfig() throws -> Config {
        try Config(data: Data(contentsOf: file.url))
    }
}

@Test(arguments: [
    (inheriting, Layout(buttons: [copy, mute])),
    (own, Layout(buttons: [mute, paste], left: .set(.named(.scroll)))),
])
func removingAButtonTakesOnlyThatButton(app: String, expected: Layout) throws {
    try withModel { model in
        model.app = app
        model.selection = .button(1)
        model.removeSelection()
        #expect(model.config.layout(for: app) == expected)
        #expect(model.config.everything.buttons == [copy, paste, mute])
        #expect(model.selection == nil)
    }
}

@Test func aShapeWithoutAnActionStaysKnown() throws {
    try withModel { model in
        model.edit("Change Circle") { $0.setShapeAction(nil, named: "Circle", for: own) }
        var saved = try model.savedConfig()
        #expect(saved.resolved(for: own).shapes.map(\.name).contains("Circle"))
        #expect(saved.circle(in: own) == nil)
        #expect(saved.circle(in: inheriting) == .named(.mute))

        model.edit("Change Circle") { $0.setShapeAction(nil, named: "Circle", for: nil) }
        saved = try model.savedConfig()
        #expect(saved.resolved(for: nil).shapes.map(\.name).contains("Circle"))
        #expect(saved.circle(in: nil) == nil)
        #expect(saved.circle(in: inheriting) == nil)
    }
}

@Test func undoAndRedoFollowTheEdits() throws {
    try withModel { model in
        let start = model.config
        model.app = own
        model.selection = .button(1)
        for label in ["C", "Co", "Cop"] {
            model.changeButton(1, "Label", isTyping: true) { $0.customLabel = label }
        }
        model.moveButton(from: 1, to: 0)
        let moved = model.config
        model.removeApp(AppInfo(bundleID: own))
        #expect(model.app == nil)

        model.undo()
        #expect(model.config == moved)
        #expect(model.app == own)
        model.undo()
        model.undo()
        // The typed letters are one step, and the config file follows.
        #expect(model.config == start)
        let saved = try model.savedConfig()
        #expect(saved == start)
        #expect(model.undoableEdit == nil)

        model.redo()
        #expect(model.selection == .button(1))
        model.redo()
        #expect(model.config == moved)
        #expect(model.selection == .button(0))
    }
}

@Test func aRenamedShapeKeepsItsSamplesAndActionsUntilUndo() throws {
    try withModel { model in
        model.edit("Change Circle") { $0.setShapeAction(.named(.copy), named: "Circle", for: own) }
        model.edit("Change Circle") { $0.setShapeAction(nil, named: "Circle", for: inheriting) }
        let start = model.config

        model.edit("Rename Circle") { $0.renameShape("Circle", to: "Ring") }
        let saved = try model.savedConfig()
        #expect(saved.shapes["Circle"] == nil)
        #expect(saved.shapes["Ring"] == start.shapes["Circle"])
        #expect(saved.everything[shape: "Ring"] == .set(.named(.mute)))
        #expect(saved.layout(for: own)[shape: "Ring"] == .set(.named(.copy)))
        #expect(saved.layout(for: inheriting)[shape: "Ring"] == .off)

        model.undo()
        #expect(model.config == start)
    }
}

@Test func undoKeepsAChangeByHand() throws {
    try withModel { model in
        model.app = own
        model.removeButton(0)
        var byHand = model.config
        byHand.indicator = .none
        try byHand.fileData().write(to: model.file.url)

        // The change has not been reported yet, so the model learns about it from the file.
        model.undo()
        #expect(model.config == byHand)
        let saved = try model.savedConfig()
        #expect(saved == byHand)
        #expect(model.undoableEdit == nil)

        model.removeButton(0)
        model.undo()
        #expect(model.config == byHand)
        #expect(model.undoableEdit == nil)
    }
}

/// Each change by hand makes the place of the edit disappear before the model hears of it.
@Test(arguments: [[], [AppLayout(app: own, layout: Layout(buttons: [mute]))]])
func anEditOfAnOutdatedConfigIsRefused(appsByHand: [AppLayout]) throws {
    let edits: [(SettingsModel) -> Void] = [
        { $0.changeButton(2, "Label") { $0.customLabel = "Mine" } },
        { $0.moveButton(from: 2, to: 0) },
        { $0.removeButton(2) },
        { $0.addButton(.named(.undo)) },
    ]
    for edit in edits {
        try withModel { model in
            model.app = own
            var byHand = model.config
            byHand.apps = appsByHand
            try byHand.fileData().write(to: model.file.url)

            edit(model)
            #expect(model.config == byHand)
            let saved = try model.savedConfig()
            #expect(saved == byHand)
            #expect(model.notice?.offersUndo == false)
            #expect(model.selection == nil && model.undoableEdit == nil)
        }
    }
}

@Test(arguments: [[], [AppLayout(app: own, layout: Layout(buttons: [mute]))]])
func anAnswerAboutAnOutdatedConfigIsRefused(appsByHand: [AppLayout]) throws {
    try withModel { model in
        model.app = own
        var byHand = model.config
        byHand.apps = appsByHand

        model.ask {
            try? byHand.fileData().write(to: model.file.url)
            // The model hears of the change while the question is open.
            try? model.file.replace(model.config, with: model.config)
            return Action.named(.undo)
        } then: { action in
            model.changeButton(2, "Action") { $0.action = action }
        }
        #expect(model.config == byHand)
        let saved = try model.savedConfig()
        #expect(saved == byHand)
        #expect(model.notice?.offersUndo == false)

        model.ask {
            Action.named(.undo)
        } then: { action in
            model.addButton(action)
        }
        #expect(model.config.resolved(for: model.app).buttons.last?.action == .named(.undo))
    }
}

@Test func aBrokenFileIsReadOnlyAndTeachingSaysWhy() throws {
    try withModel { model in
        let samples = try #require(model.config.shapes["Circle"]).samples
        let start = model.config
        let broken = Data("{ \"version\": 1,".utf8)
        try broken.write(to: model.file.url)

        model.addButton(.named(.undo))
        #expect(model.isReadOnly && model.failure != nil && model.selection == nil)
        #expect(throws: ConfigError.self) { try model.teach("Ring", samples) }
        #expect(model.config == start)
        let content = try Data(contentsOf: model.file.url)
        #expect(content == broken)

        try start.fileData().write(to: model.file.url)
        try model.teach("Ring", samples)
        #expect(model.config.shapes["Ring"]?.samples == samples)
        #expect(model.undoableEdit?.name == "Teach Ring")
    }
}

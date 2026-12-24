import ConfigStore
import Foundation
import PadEngine
import PadModel
import Testing

@testable import SettingsUI

private let own = "com.example.own"
private let inheriting = "com.example.inheriting"
private let copy = PadButton(.named(.copy))
private let paste = PadButton(.named(.paste))
private let mute = PadButton(.named(.mute))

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
    fileprivate func circle(in app: String?) -> Action? {
        resolved(for: app).shapes.first { $0.name == "Circle" }?.action
    }
}

extension SettingsModel {
    fileprivate func savedConfig() throws -> Config {
        try Config(data: Data(contentsOf: file.url))
    }
}

@Test func removingAButtonOfAnInheritedRowTakesOnlyThatButton() throws {
    try withModel { model in
        model.app = inheriting
        model.part = .button(1)
        model.removeSelection()
        #expect(model.config.layout(for: inheriting) == Layout(buttons: [copy, mute]))
        #expect(model.config.everything.buttons == [copy, paste, mute])
    }
}

@Test func removingAButtonOfAnOwnRowTakesOnlyThatButton() throws {
    try withModel { model in
        model.app = own
        model.part = .button(1)
        model.removeSelection()
        #expect(model.config.layout(for: own) == Layout(buttons: [mute, paste], left: .set(.named(.scroll))))
    }
}

@Test func aShapeWithoutAnActionStaysKnown() throws {
    try withModel { model in
        model.edit { $0.setShapeAction(nil, named: "Circle", for: own) }
        var saved = try model.savedConfig()
        #expect(saved.resolved(for: own).shapes.map(\.name).contains("Circle"))
        #expect(saved.circle(in: own) == nil)
        #expect(saved.circle(in: inheriting) == .named(.mute))

        model.edit { $0.setShapeAction(nil, named: "Circle", for: nil) }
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
        model.part = .button(1)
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
        model.redo()
        #expect(model.config == moved)
    }
}

@Test func aRenamedShapeKeepsItsSamplesAndActionsUntilUndo() throws {
    try withModel { model in
        model.edit { $0.setShapeAction(.named(.copy), named: "Circle", for: own) }
        model.edit { $0.setShapeAction(nil, named: "Circle", for: inheriting) }
        let start = model.config

        model.edit { $0.renameShape("Circle", to: "Ring") }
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

@Test func aShapeWithFiveSamplesIsSavedAndRecognised() throws {
    try withModel { model in
        let taught = try #require(model.config.shapes["Circle"]).samples
        let samples = taught + taught.prefix(2)
        model.edit { $0.shapes["Circle"] = Shape(samples: samples) }
        let saved = try model.savedConfig()
        #expect(saved.shapes["Circle"]?.samples.count == 5)
        #expect(ShapeRecognizer(shapes: saved.shapes.mapValues(\.samples)).match(taught[0]) == "Circle")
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

import AppKit
import ConfigStore
import PadModel
import SwiftUI
import Testing

@testable import SettingsUI

/// Draws a view in a window that is never ordered on screen, so that AppKit controls appear too.
private func snapshot(
    _ view: some View, _ name: String, size: CGSize = CGSize(width: 980, height: 660), then: () -> Void = {}
) throws {
    let content = view.frame(width: size.width, height: size.height).background(Color(.windowBackgroundColor))
    let host = NSHostingView(rootView: content)
    host.frame = CGRect(origin: .zero, size: size)
    let window = NSWindow(contentRect: host.frame, styleMask: [.titled], backing: .buffered, defer: false)
    window.appearance = NSAppearance(named: .darkAqua)
    window.contentView = host
    host.layoutSubtreeIfNeeded()
    RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.2))
    then()
    RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.2))
    let image = try #require(host.bitmapImageRepForCachingDisplay(in: host.bounds))
    host.cacheDisplay(in: host.bounds, to: image)
    let folder = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../.build/snapshots")
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    try #require(image.representation(using: .png, properties: [:]))
        .write(to: folder.appending(path: "settings-\(name).png"))
}

@Test func rendersTheMainStates() throws {
    let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: folder) }
    let model = SettingsModel(file: ConfigFile(folder: folder))
    let teacher = ShapeTeacher()
    func window(_ name: String, size: CGSize = CGSize(width: 980, height: 660)) throws {
        try snapshot(SettingsView(model: model, teacher: teacher, recorder: KeyRecorder()), name, size: size)
    }

    model.selection = .button(1)
    try window("everything-button")
    model.app = "com.google.Chrome"
    model.selection = .slider(.left)
    try window("chrome-slider")
    model.app = "com.apple.finder"
    model.selection = .middle
    try window("finder-shapes")
    model.edit("Snapshot") { $0.addApp("com.apple.Preview") }
    model.app = "com.apple.Preview"
    try window("inherits-all")
    model.selection = .button(0)
    try window("inherited-button")

    let claude = "com.anthropic.claudefordesktop"
    model.edit("Snapshot") { $0.updateRow(for: claude) { $0 = Array($0.prefix(4)) } }
    model.app = claude
    try window("claude")
    model.selection = .button(3)
    try window("claude-button")
    try window("smallest", size: CGSize(width: 940, height: 620))
    model.removeButton(3)
    try window("undo-message", size: CGSize(width: 940, height: 620))
    model.edit("Snapshot") { $0.updateRow(for: claude) { $0 = [] } }
    model.removeSlider(.left)
    try window("empty-row")
    model.edit("Snapshot") { $0.setShapeAction(nil, named: "Z", for: nil) }
    model.tab = .shapes
    try window("shapes")
    model.tab = .general
    try window("general")

    try snapshot(
        TeachSheet(model: model, teacher: teacher, lesson: .newShape),
        "teach",
        size: CGSize(width: 440, height: 480)
    ) {
        teacher.isPadReady = true
        teacher.isTeaching = true
        teacher.handle(.strokeBegan(pad: CGSize(width: 124.8, height: 76.8)))
        for step in 0...30 {
            teacher.handle(.strokeMoved(CGPoint(x: 30 + Double(step) * 2, y: 40 + 15 * sin(Double(step) / 5))))
        }
    }
    try snapshot(
        ActionPicker(
            current: nil,
            options: [ActionOption(label: "No Action", icon: "nosign", isCurrent: true, choose: {})],
            choose: { _ in }
        ),
        "picker",
        size: CGSize(width: 280, height: 400)
    )
    for isAllowed in [false, true] {
        try snapshot(
            PermissionView(isAllowed: isAllowed, key: model.config.key, close: {}),
            isAllowed ? "permission-allowed" : "permission-missing",
            size: CGSize(width: 380, height: 260)
        )
    }

    let broken = String(decoding: try model.config.fileData(), as: UTF8.self)
        .replacing("\"tab.new\"", with: "\"tab.nwe\"")
    try Data(broken.utf8).write(to: model.file.url)
    // An edit reads the file first, and the file stays as it is.
    model.edit("Snapshot") { $0.indicator = .none }
    model.failure = nil
    model.tab = .pad
    try window("broken")
}

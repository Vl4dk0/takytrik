import AppKit
import PadModel
import SwiftUI
import UniformTypeIdentifiers

/// Asks for the value of one kind of action.
struct ActionDetail: View {
    let kind: ActionKind
    let current: Action?
    let choose: (Action) -> Void

    @Environment(SettingsModel.self) private var model
    @State private var text = ""

    var body: some View {
        switch kind {
        case .keys:
            ShortcutRecorder(current: currentStroke) { choose(.keys($0)) }
        case .text:
            TextField("Text to type", text: $text, axis: .vertical)
                .lineLimit(3...8)
                .onAppear {
                    if case .text(let value) = current { text = value }
                }
            Button("Use Text") { choose(.text(text)) }
                .disabled(text.isEmpty)
        case .shortcut:
            ShortcutList(choose: { choose(.shortcut($0)) })
        case .link:
            TextField("https://example.com", text: $text)
                .onSubmit(useLink)
            Button("Use Link", action: useLink)
                .disabled(link == nil)
        case .app, .file, .folder:
            Button("Choose…") { model.ask(chooseFile) { choose(.open($0)) } }
        }
    }

    private var currentStroke: KeyStroke? {
        if case .keys(let stroke) = current { stroke } else { nil }
    }

    private var link: OpenTarget? {
        if let target = OpenTarget(text), case .link = target { target } else { nil }
    }

    private func useLink() {
        if let link { choose(.open(link)) }
    }

    /// An AppKit panel, because it delivers its result also when it closes the popover.
    private func chooseFile() -> OpenTarget? {
        let panel = NSOpenPanel()
        panel.canChooseFiles = kind != .folder
        panel.canChooseDirectories = kind == .folder
        if kind == .app {
            panel.allowedContentTypes = [.applicationBundle]
            panel.directoryURL = .applicationDirectory
        }
        return panel.runModal() == .OK ? panel.url.flatMap(target) : nil
    }

    private func target(for url: URL) -> OpenTarget? {
        if kind == .app {
            return Bundle(url: url)?.bundleIdentifier.map { .app(bundleID: $0) }
        }
        let path = url.path(percentEncoded: false)
        return .path((path as NSString).abbreviatingWithTildeInPath)
    }
}

/// The actions that need a value of the user.
enum ActionKind: String, CaseIterable {
    case keys = "Keyboard Shortcut"
    case text = "Text"
    case shortcut = "Run a Shortcut"
    case app = "Open an App"
    case file = "Open a File"
    case folder = "Open a Folder"
    case link = "Open a Link"

    var icon: String {
        switch self {
        case .keys: "keyboard"
        case .text: "character.cursor.ibeam"
        case .shortcut: "square.2.layers.3d"
        case .app: "app"
        case .file: "doc"
        case .folder: "folder"
        case .link: "link"
        }
    }
}

/// The Shortcuts of the Shortcuts app.
struct ShortcutList: View {
    let choose: (String) -> Void

    @State private var names: Result<[String], any Error>?
    @State private var search = ""

    var body: some View {
        switch names {
        case .success(let names):
            TextField("Search", text: $search)
            if names.isEmpty {
                Text("The Shortcuts app has no shortcuts.").foregroundStyle(.secondary)
            }
            List(names.filter { search.isEmpty || $0.localizedStandardContains(search) }, id: \.self) { name in
                Button(name) { choose(name) }
                    .buttonStyle(.plain)
            }
        case .failure(let error):
            Text("The shortcuts could not be read. \(error.localizedDescription)")
                .foregroundStyle(.red)
                .fixedSize(horizontal: false, vertical: true)
        case nil:
            ProgressView()
                .task { names = await Self.load() }
        }
    }

    @concurrent private static func load() async -> Result<[String], any Error> {
        Result {
            let process = Process()
            process.executableURL = URL(filePath: "/usr/bin/shortcuts")
            process.arguments = ["list"]
            let pipe = Pipe()
            process.standardOutput = pipe
            try process.run()
            let data = try pipe.fileHandleForReading.readToEnd() ?? Data()
            process.waitUntilExit()
            guard process.terminationStatus == 0 else { throw CocoaError(.fileReadUnknown) }
            return String(decoding: data, as: UTF8.self)
                .split(separator: "\n")
                .map(String.init)
                .sorted { $0.localizedStandardCompare($1) == .orderedAscending }
        }
    }
}

/// Shows a shortcut and records another one.
struct ShortcutRecorder: View {
    let current: KeyStroke?
    let record: (KeyStroke) -> Void

    @Environment(KeyRecorder.self) private var recorder

    var body: some View {
        if let current {
            Text(current.symbols).font(.title)
        }
        Button(recorder.isRecording ? "Press the keys… (Esc cancels)" : "Record Shortcut") {
            if recorder.isRecording { recorder.cancel() } else { recorder.start(record) }
        }
        .onDisappear(perform: recorder.cancel)
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didResignKeyNotification)) { _ in
            recorder.cancel()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didResignActiveNotification)) { _ in
            recorder.cancel()
        }
        if let problem = recorder.problem {
            Text(problem)
                .foregroundStyle(.red)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

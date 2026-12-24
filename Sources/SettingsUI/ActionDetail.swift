import AppKit
import PadModel
import SwiftUI
import UniformTypeIdentifiers

/// Asks for the value of one kind of action.
struct ActionDetail: View {
    let kind: ActionKind
    let current: Action?
    let choose: (Action) -> Void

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
            Button("Choose…", action: chooseFile)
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
    private func chooseFile() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = kind != .folder
        panel.canChooseDirectories = kind == .folder
        if kind == .app {
            panel.allowedContentTypes = [.applicationBundle]
            panel.directoryURL = .applicationDirectory
        }
        if panel.runModal() == .OK, let url = panel.url, let target = target(for: url) {
            choose(.open(target))
        }
    }

    private func target(for url: URL) -> OpenTarget? {
        if kind == .app {
            return Bundle(url: url)?.bundleIdentifier.map { .app(bundleID: $0) }
        }
        let path = url.path(percentEncoded: false)
        return .path((path as NSString).abbreviatingWithTildeInPath)
    }
}

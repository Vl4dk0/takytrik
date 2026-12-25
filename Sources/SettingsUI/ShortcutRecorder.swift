import AppKit
import PadModel
import SwiftUI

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

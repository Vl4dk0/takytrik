import AppKit
import PadModel
import SwiftUI

/// Records the next key press of this app as a shortcut.
struct ShortcutRecorder: View {
    let current: KeyStroke?
    let record: (KeyStroke) -> Void

    @State private var monitor: Any?

    var body: some View {
        if let current {
            Text(current.symbols).font(.title)
        }
        Button(monitor == nil ? "Record Shortcut" : "Press the keys… (click to cancel)") {
            if monitor == nil { start() } else { stop() }
        }
        .onDisappear(perform: stop)
    }

    private func start() {
        // A local monitor sees only the events of this app, before its menus.
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            guard let stroke = KeyStroke(event) else { return event }
            stop()
            record(stroke)
            return nil
        }
    }

    private func stop() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
    }
}

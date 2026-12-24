import AppKit
import PadModel
import TouchInput

/// Records the trackpad and the right Command key as a trace file for the tests.

func fail(_ message: String, code: Int32) -> Never {
    FileHandle.standardError.write(Data("padrecord: \(message)\n".utf8))
    exit(code)
}

let arguments = CommandLine.arguments.dropFirst()
let seconds = arguments.count == 2 ? Double(arguments.last!) : 10
guard let path = arguments.first, arguments.count <= 2, let seconds, (1...120).contains(seconds) else {
    fail("usage: padrecord <file> [seconds, 1 to 120, default 10]", code: EX_USAGE)
}

// The kernel ends the process even when every thread hangs.
alarm(UInt32(seconds) + 10)

let recording: TouchRecording
do {
    recording = try TouchRecording(key: [.rightCommand])
} catch .permissionMissing {
    fail("allow this terminal in System Settings > Privacy & Security > Input Monitoring", code: EX_NOPERM)
} catch .trackpadUnavailable {
    fail("this macOS gives no access to the trackpad", code: EX_UNAVAILABLE)
}
print("Recording for \(seconds.formatted()) s. The pad opens with right Command.")
RunLoop.main.run(until: Date(timeIntervalSinceNow: seconds))

let app = NSWorkspace.shared.frontmostApplication?.bundleIdentifier ?? "unknown"
let events = recording.finish()
let pads = events.compactMap { event in
    if case .touches(let frame) = event.kind { frame.pad } else { nil }
}
guard let start = events.first?.time, let pad = pads.first else {
    fail("no finger touched the trackpad", code: EX_DATAERR)
}

// A trace holds one pad.
let ownEvents = events.filter { event in
    if case .touches(let frame) = event.kind { frame.pad == pad } else { true }
}
let trace = Trace(app: app, pad: pad, events: ownEvents.map { InputEvent(time: $0.time - start, $0.kind) })
do {
    try trace.fileData().write(to: URL(filePath: path))
} catch {
    fail("cannot write \(path): \(error.localizedDescription)", code: EX_CANTCREAT)
}
print("\(ownEvents.count) events, app \(app)")

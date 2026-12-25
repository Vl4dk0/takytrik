import SwiftUI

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

import SwiftUI

/// The Shortcuts of the Shortcuts app.
struct ShortcutList: View {
    let choose: (String) -> Void

    @State private var names: [String]?
    @State private var search = ""

    var body: some View {
        if let names {
            TextField("Search", text: $search)
            if names.isEmpty {
                Text("The Shortcuts app has no shortcuts.").foregroundStyle(.secondary)
            }
            List(names.filter { search.isEmpty || $0.localizedStandardContains(search) }, id: \.self) { name in
                Button(name) { choose(name) }
                    .buttonStyle(.plain)
            }
        } else {
            ProgressView()
                .task { names = await Self.load() }
        }
    }

    @concurrent private static func load() async -> [String] {
        let process = Process()
        process.executableURL = URL(filePath: "/usr/bin/shortcuts")
        process.arguments = ["list"]
        let pipe = Pipe()
        process.standardOutput = pipe
        do {
            try process.run()
            let data = try pipe.fileHandleForReading.readToEnd() ?? Data()
            return String(decoding: data, as: UTF8.self)
                .split(separator: "\n")
                .map(String.init)
                .sorted { $0.localizedStandardCompare($1) == .orderedAscending }
        } catch {
            return []
        }
    }
}

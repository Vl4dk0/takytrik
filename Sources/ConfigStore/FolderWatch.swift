import CoreServices
import Foundation

/// Calls back on the main actor after anything in the folders changes, until it is released.
/// FSEvents follows paths, so it sees both a write into a file and a file put in its place.
final class FolderWatch {
    private final class Handler: Sendable {
        let changed: @MainActor @Sendable () -> Void

        init(_ changed: @escaping @MainActor @Sendable () -> Void) {
            self.changed = changed
        }
    }

    let folders: Set<String>
    private let stream: FSEventStreamRef

    /// Events this close together arrive as one call, which lets a save finish.
    private static let latency: CFTimeInterval = 0.15

    init?(folders: Set<String>, changed: @escaping @MainActor @Sendable () -> Void) {
        self.folders = folders
        let handler = Handler(changed)
        var context = FSEventStreamContext(
            version: 0,
            info: Unmanaged.passUnretained(handler).toOpaque(),
            retain: { info in
                guard let info else { return nil }
                _ = Unmanaged<Handler>.fromOpaque(info).retain()
                return info
            },
            release: { info in
                guard let info else { return }
                Unmanaged<Handler>.fromOpaque(info).release()
            },
            copyDescription: nil
        )
        let callback: FSEventStreamCallback = { _, info, _, _, _, _ in
            guard let info else { return }
            let handler = Unmanaged<Handler>.fromOpaque(info).takeUnretainedValue()
            MainActor.assumeIsolated { handler.changed() }
        }
        guard
            let stream = FSEventStreamCreate(
                nil,
                callback,
                &context,
                Array(folders) as CFArray,
                FSEventStreamEventId(kFSEventStreamEventIdSinceNow),
                Self.latency,
                FSEventStreamCreateFlags(kFSEventStreamCreateFlagFileEvents)
            )
        else { return nil }
        self.stream = stream
        FSEventStreamSetDispatchQueue(stream, .main)
        FSEventStreamStart(stream)
    }

    deinit {
        FSEventStreamStop(stream)
        FSEventStreamInvalidate(stream)
        FSEventStreamRelease(stream)
    }
}

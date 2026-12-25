import Actions
import AppKit
import ConfigStore
import Observation
import Overlay
import PadEngine
import PadModel
import SettingsUI
import TouchInput

/// Joins the parts: the monitor turns input into pad events, and each event goes to the action runner and the
/// indicator. The pointer never waits for this class.
@Observable
final class PadSession {
    enum Input {
        case running, permissionMissing, trackpadUnavailable
    }

    let file = ConfigFile(folder: .homeDirectory.appending(path: ".config/trackpad"))
    let teacher = ShapeTeacher()
    let recorder = KeyRecorder()
    private(set) var input = Input.permissionMissing {
        didSet { teacher.isPadReady = input == .running }
    }

    private let monitor: TouchMonitor
    private let runner: SystemActionRunner
    private let indicator: IndicatorPanel
    @ObservationIgnored private var gate = EventGate()
    @ObservationIgnored private var events: Task<Void, Never>?
    @ObservationIgnored private var updates: [Task<Void, Never>] = []

    init() {
        let config = file.config
        let keys = PhysicalKeys(lift: SystemActionRunner.lift)
        monitor = TouchMonitor(engine: PadGestureEngine(layout: config.resolved(for: nil)), key: config.key, keys: keys)
        runner = SystemActionRunner(keys: keys)
        indicator = IndicatorPanel(style: config.indicator, padDelay: .milliseconds(config.padDelay))
    }

    func start() {
        events = Task {
            for await event in monitor.events { await handle(event) }
        }
        updates = [
            Task { await followConfig() },
            Task { await followKey() },
            Task { await followTeacher() },
            Task { await followFrontApp() },
            Task { await followPermission() },
        ]
    }

    /// Returns after the last events of a running hold, which release what an action holds down.
    func stop() async {
        for update in updates { update.cancel() }
        monitor.stop()
        await events?.value
    }

    private var frontLayout: ResolvedLayout {
        teacher.layout
            ?? file.config.resolved(for: NSWorkspace.shared.frontmostApplication?.bundleIdentifier)
    }

    private func handle(_ event: TimedPadEvent) async {
        let steps = gate.steps(
            for: event,
            now: ProcessInfo.processInfo.systemUptime,
            frontLayout: frontLayout,
            isTeaching: teacher.isTeaching
        )
        var level: Double?
        for step in steps {
            switch step {
            case .useLayout(let layout): monitor.setLayout(layout)
            case .teach(let event): teacher.handle(event)
            case .hideIndicator: await indicator.hide()
            case .perform(let event): level = await runner.perform(event)
            case .show(let event): indicator.show(event, level: level)
            }
        }
    }

    private func followConfig() async {
        for await config in Observations({ [file] in file.config }) {
            monitor.setLayout(frontLayout)
            indicator.style = config.indicator
            indicator.padDelay = .milliseconds(config.padDelay)
        }
    }

    /// Without a key the pad stays closed. After a recording it opens at the next press of the key.
    private func followKey() async {
        let keys = Observations { [file, recorder] in recorder.isRecording ? [] : file.config.key }
        for await key in keys { monitor.setKey(key) }
    }

    private func followTeacher() async {
        for await _ in Observations({ [teacher] in teacher.isTeaching }) { monitor.setLayout(frontLayout) }
    }

    private func followFrontApp() async {
        let activations = NSWorkspace.shared.notificationCenter
            .notifications(named: NSWorkspace.didActivateApplicationNotification)
            .map { _ in }
        for await _ in activations { monitor.setLayout(frontLayout) }
    }

    /// macOS sends no public notification about the permission.
    private func followPermission() async {
        while !Task.isCancelled {
            let next = startInput()
            if next != input { input = next }
            try? await Task.sleep(for: .seconds(1))
        }
    }

    /// Does nothing more when the input runs. The monitor itself brings back taps that it lost.
    private func startInput() -> Input {
        guard AccessibilityPermission.isAllowed else { return .permissionMissing }
        do {
            try monitor.start()
            if input != .running { SystemActionRunner.liftAll() }
            return .running
        } catch {
            return switch error {
            case .permissionMissing: .permissionMissing
            case .trackpadUnavailable: .trackpadUnavailable
            }
        }
    }
}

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
    private(set) var input = Input.permissionMissing

    private let monitor: TouchMonitor
    private let runner: SystemActionRunner
    private let indicator: IndicatorPanel
    private var frontApp = NSWorkspace.shared.frontmostApplication?.bundleIdentifier
    @ObservationIgnored private var events: Task<Void, Never>?
    @ObservationIgnored private var updates: [Task<Void, Never>] = []

    init() {
        let config = file.config
        let keys = PhysicalKeys(lift: SystemActionRunner.lift)
        monitor = TouchMonitor(engine: PadGestureEngine(layout: config.resolved(for: nil)), key: config.key, keys: keys)
        runner = SystemActionRunner(keys: keys)
        indicator = IndicatorPanel(style: config.indicator)
    }

    func start() {
        events = Task {
            for await event in monitor.events { await handle(event) }
        }
        updates = [
            Task { await followConfig() },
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

    private func handle(_ event: PadEvent) async {
        guard teacher.isTeaching else {
            let level = await runner.perform(event)
            indicator.show(event, level: level)
            return
        }
        teacher.handle(event)
        // The lesson can begin during a hold, whose slider and indicator have to end.
        switch event {
        case .sliderEnded: _ = await runner.perform(event)
        case .closed: indicator.show(event, level: nil)
        default: break
        }
    }

    private func followConfig() async {
        for await config in Observations({ [file] in file.config }) {
            monitor.setKey(config.key)
            monitor.setLayout(config.resolved(for: frontApp))
            indicator.style = config.indicator
        }
    }

    private func followFrontApp() async {
        let activations = NSWorkspace.shared.notificationCenter
            .notifications(named: NSWorkspace.didActivateApplicationNotification)
            .map { ($0.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication)?.bundleIdentifier }
        for await app in activations {
            frontApp = app
            monitor.setLayout(file.config.resolved(for: app))
        }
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
            return .running
        } catch {
            return switch error {
            case .permissionMissing: .permissionMissing
            case .trackpadUnavailable: .trackpadUnavailable
            }
        }
    }
}

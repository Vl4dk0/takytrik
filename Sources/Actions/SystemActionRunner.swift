import AppKit
import PadModel
import os

let log = Logger(subsystem: "dev.vladko.takytrik", category: "actions")

/// Runs actions on this Mac.
public actor SystemActionRunner: ActionRunner {
    /// Pixels that a scroll slider moves over its full range.
    private static let scrollRange = 3000.0

    /// The level slider in use, and where the finger wants it. The device may round to coarser steps.
    private var level: (control: LevelControl, target: Float)?
    private var scrollRemainder = 0.0
    private var switcher = AppSwitcher()
    private let keys: PhysicalKeys

    /// `keys` must follow the keyboard, or a held key stays up after an action.
    public init(keys: PhysicalKeys) {
        self.keys = keys
    }

    /// Posts the release of modifier keys.
    public static func lift(_ keys: Set<HoldKey>, stillDown: Set<HoldKey>) {
        liftQueue.async { EventPoster.post(KeyPlan.lift(keys, stillDown: stillDown)) }
    }

    /// Lifts every modifier key that is down. An app that was killed can leave behind a Command that it pressed.
    public static func liftAll() {
        liftQueue.async { EventPoster.post(KeyPlan.lift(Set(EventPoster.heldModifiers()), stillDown: [])) }
    }

    /// Posting asks macOS for the permission, which can block.
    private static let liftQueue = DispatchQueue(label: "dev.vladko.takytrik.lift", qos: .userInteractive)

    public func run(_ action: Action) async {
        switch action {
        case .named(let action): await run(action)
        case .keys(let stroke): await type(stroke)
        case .text(let text): post { KeyPlan.text(text, holding: $0) }
        case .shortcut(let name): start("/usr/bin/shortcuts", ["run", name])
        case .open(let target): open(target)
        }
    }

    public func beginSlide(_ slider: Slider) async -> Double? {
        level = nil
        scrollRemainder = 0
        let control: LevelControl? =
            switch slider {
            case .named(.volume): .volume()
            case .named(.brightness): .brightness()
            case .named(.keyboardBrightness): .keyboardBrightness()
            default: nil
            }
        guard let control, let current = control.read() else { return nil }
        level = (control, current)
        return Double(current)
    }

    public func slide(_ slider: Slider, by movement: SliderMovement) async -> Double? {
        switch movement {
        case .fraction(let part):
            if case .named(.scroll) = slider {
                scroll(by: part)
                return nil
            }
            guard let (control, target) = level else { return nil }
            let next = min(max(target + Float(part), 0), 1)
            level = (control, next)
            if !control.write(next) { log.error("cannot set \(slider.label, privacy: .public)") }
            return control.read().map(Double.init)
        case .steps(let count):
            for _ in 0..<abs(count) {
                await step(slider, forward: count > 0)
            }
            return nil
        }
    }

    public func endSlide(_ slider: Slider) async {
        level = nil
        if case .named(.switchApps) = slider {
            post { switcher.commit(holding: $0) }
        }
    }

    private func run(_ action: NamedAction) async {
        switch action {
        case .playPause: MediaRemote.system?.send(.togglePlayPause)
        case .nextTrack: MediaRemote.system?.send(.nextTrack)
        case .previousTrack: MediaRemote.system?.send(.previousTrack)
        case .mute: AudioOutput.current()?.toggleMute()
        case .sleepDisplay: sleepDisplayAfterKeyRelease()
        case .lockScreen: PrivateAPI.lockScreen()
        case .screenshot: typeSystemShortcut(28, for: action.label)
        case .screenshotArea: typeSystemShortcut(30, for: action.label)
        case .screenshotTools: typeSystemShortcut(184, for: action.label)
        case .missionControl: PrivateAPI.tellDock("com.apple.expose.awake")
        case .appWindows: PrivateAPI.tellDock("com.apple.expose.front.awake")
        case .showDesktop: PrivateAPI.tellDock("com.apple.showdesktop.awake")
        case .raycast: open(.app(bundleID: "com.raycast.macos"))
        // An app that hangs must not hold up the events after this one.
        case .minimize: Task { @concurrent in FrontWindow.current()?.minimize() }
        case .fullScreen: Task { @concurrent in FrontWindow.current()?.toggleFullScreen() }
        case .lastApp:
            post { switcher.step(forward: true, holding: $0) }
            post { switcher.commit(holding: $0) }
        case .copy: await type(.command("c"))
        case .paste: await type(.command("v"))
        case .cut: await type(.command("x"))
        case .undo: await type(.command("z"))
        case .redo: await type(KeyStroke([.cmd, .shift], .character("z")))
        case .selectAll: await type(.command("a"))
        case .newTab: await type(.command("t"))
        case .closeTab: await type(.command("w"))
        case .nextTab: await type(KeyStroke([.ctrl], .special(.tab)))
        case .reopenTab: await type(KeyStroke([.cmd, .shift], .character("t")))
        case .back: await type(.command("["))
        case .forward: await type(.command("]"))
        case .reload: await type(.command("r"))
        }
    }

    /// One step of a stepped slider. Forward is up or right.
    private func step(_ slider: Slider, forward: Bool) async {
        switch slider {
        case .custom(let custom):
            await run(forward ? custom.increase : custom.decrease)
        case .named(.zoom):
            await type(Shortcuts.zoom(in: forward, layouts: await KeyboardLayout.active()))
        case .named(.switchApps):
            post { switcher.step(forward: forward, holding: $0) }
        case .named(.switchTabs):
            await type(KeyStroke(forward ? [.ctrl] : [.ctrl, .shift], .special(.tab)))
        case .named(.switchDesktops):
            // 81 and 79 are "move right a space" and "move left a space".
            typeSystemShortcut(forward ? 81 : 79, for: slider.label)
        case .named(.undoRedo):
            await run(forward ? NamedAction.redo : .undo)
        case .named(.volume), .named(.brightness), .named(.keyboardBrightness), .named(.scroll):
            log.error("\(slider.label, privacy: .public) has no steps")
        }
    }

    /// Posts a plan for the modifiers that are down.
    private func post(_ plan: ([HoldKey]) -> KeyPlan) {
        let held = EventPoster.heldModifiers().filter { $0 != switcher.ownKey }
        keys.carryOut(plan, holding: held, post: EventPoster.post)
    }

    private func type(_ stroke: KeyStroke) async {
        guard let chord = Shortcuts.chord(for: stroke, in: await KeyboardLayout.active()) else {
            return log.error("the keyboard layout cannot type \(stroke.string, privacy: .public)")
        }
        post { KeyPlan.chord(chord, holding: $0) }
    }

    private func typeSystemShortcut(_ id: Int32, for name: String) {
        guard let chord = PrivateAPI.systemShortcut(id) else {
            return log.error(
                "\(name, privacy: .public) needs a keyboard shortcut: turn it on in System Settings, Keyboard")
        }
        post { KeyPlan.chord(chord, holding: $0) }
    }

    /// Finger up moves the page as a two-finger scroll does, following the user's scroll direction.
    private func scroll(by fraction: Double) {
        let natural = UserDefaults.standard.object(forKey: "com.apple.swipescrolldirection") as? Bool ?? true
        scrollRemainder += (natural ? -fraction : fraction) * Self.scrollRange
        let pixels = scrollRemainder.rounded(.towardZero)
        guard pixels != 0 else { return }
        scrollRemainder -= pixels
        EventPoster.postScroll(pixels: Int32(pixels))
    }

    /// Letting go of a key wakes a sleeping display, so wait until the pad key is up.
    private func sleepDisplayAfterKeyRelease() {
        Task {
            let modifiers: CGEventFlags = [
                .maskCommand, .maskAlternate, .maskControl, .maskShift, .maskSecondaryFn,
            ]
            while !CGEventSource.flagsState(.hidSystemState).isDisjoint(with: modifiers) {
                try? await Task.sleep(for: .milliseconds(50))
            }
            start("/usr/bin/pmset", ["displaysleepnow"])
        }
    }

    private func open(_ target: OpenTarget) {
        let url: URL
        switch target {
        case .app(let bundleID):
            guard let app = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else {
                return log.error("no app with the bundle ID \(bundleID, privacy: .public)")
            }
            url = app
        case .path(let path): url = URL(filePath: (path as NSString).expandingTildeInPath)
        case .link(let link): url = link
        }
        NSWorkspace.shared.open(url, configuration: NSWorkspace.OpenConfiguration()) { _, error in
            if let error {
                log.error("cannot open \(target.string): \(error.localizedDescription)")
            }
        }
    }

    /// Starts a tool and does not wait for it.
    private func start(_ tool: String, _ arguments: [String]) {
        let process = Process()
        process.executableURL = URL(filePath: tool)
        process.arguments = arguments
        process.terminationHandler = { process in
            if process.terminationStatus != 0 {
                log.error("\(tool, privacy: .public) failed with status \(process.terminationStatus)")
            }
        }
        do {
            try process.run()
        } catch {
            log.error("cannot start \(tool, privacy: .public): \(error.localizedDescription)")
        }
    }
}

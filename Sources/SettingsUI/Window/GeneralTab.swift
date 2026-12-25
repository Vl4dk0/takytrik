import AppKit
import PadModel
import ServiceManagement
import SwiftUI

struct GeneralTab: View {
    let model: SettingsModel

    @State private var isLoginItem = SMAppService.mainApp.status == .enabled
    @State private var isAllowed = AccessibilityPermission.isAllowed
    @State private var loginFailure: String?

    var body: some View {
        Form {
            Section("Key") {
                LabeledContent("Hold to open the pad") {
                    Text(model.config.key.label)
                }
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), alignment: .leading), count: 3)) {
                    ForEach(PadKey.allCases, id: \.self) { key in
                        Toggle(key.label.capitalized, isOn: isHeld(key))
                            .toggleStyle(.checkbox)
                            .disabled(model.config.key == [key])
                    }
                }
            }
            .disabled(model.isReadOnly)
            Section {
                Picker("On screen", selection: indicator) {
                    ForEach(IndicatorStyle.allCases, id: \.self) { style in
                        Text(style.label).tag(style)
                    }
                }
                .disabled(model.isReadOnly)
                if model.config.indicator == .pad {
                    LabeledContent("Show after holding the key") {
                        Stepper(
                            "\(model.config.padDelay) ms", value: padDelay,
                            in: Config.padDelayRange, step: 50)
                    }
                    .disabled(model.isReadOnly)
                }
                Toggle(
                    "Open at login",
                    isOn: Binding {
                        isLoginItem
                    } set: {
                        setLoginItem($0)
                    }
                )
                if let loginFailure {
                    Text(loginFailure).foregroundStyle(.red)
                }
            }
            Section("Permission") {
                LabeledContent {
                    Button("Open System Settings", action: AccessibilityPermission.request)
                } label: {
                    Label(
                        isAllowed ? "Accessibility is allowed" : "Accessibility is not allowed. The pad cannot work.",
                        systemImage: isAllowed ? "checkmark.circle.fill" : "xmark.octagon.fill"
                    )
                    .foregroundStyle(isAllowed ? .green : .red)
                }
            }
            Section("Config file") {
                LabeledContent {
                    Button("Open") { NSWorkspace.shared.open(model.file.url) }
                    Button("Reveal in Finder") {
                        NSWorkspace.shared.activateFileViewerSelecting([model.file.url])
                    }
                } label: {
                    Text((model.file.url.path(percentEncoded: false) as NSString).abbreviatingWithTildeInPath)
                        .textSelection(.enabled)
                }
            }
        }
        .formStyle(.grouped)
        // The user grants the permission and login items in System Settings, outside this app.
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            refresh()
        }
        .onAppear(perform: refresh)
    }

    private var indicator: Binding<IndicatorStyle> {
        Binding {
            model.config.indicator
        } set: { style in
            model.edit("Change Indicator") { $0.indicator = style }
        }
    }

    private var padDelay: Binding<Int> {
        Binding {
            model.config.padDelay
        } set: { delay in
            model.edit("Change Delay") { $0.padDelay = delay }
        }
    }

    private func isHeld(_ key: PadKey) -> Binding<Bool> {
        Binding {
            model.config.key.contains(key)
        } set: { isOn in
            model.edit("Change Key") {
                if isOn { $0.key.choose(key) } else { $0.key.remove(key) }
            }
        }
    }

    private func refresh() {
        isLoginItem = SMAppService.mainApp.status == .enabled
        isAllowed = AccessibilityPermission.isAllowed
    }

    private func setLoginItem(_ isOn: Bool) {
        do {
            if isOn {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            loginFailure = nil
        } catch {
            loginFailure = error.localizedDescription
        }
        refresh()
    }
}

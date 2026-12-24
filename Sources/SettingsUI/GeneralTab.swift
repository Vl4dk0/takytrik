import AppKit
import ApplicationServices
import PadModel
import ServiceManagement
import SwiftUI

struct GeneralTab: View {
    let model: SettingsModel

    @State private var isLoginItem = SMAppService.mainApp.status == .enabled
    @State private var isAllowed = AXIsProcessTrusted()
    @State private var loginFailure: String?

    var body: some View {
        Form {
            Section("Key") {
                LabeledContent("Hold to open the pad") {
                    Text(HoldKey.allCases.filter(model.config.key.contains).map(\.label).joined(separator: " + "))
                }
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), alignment: .leading), count: 3)) {
                    ForEach(HoldKey.allCases, id: \.self) { key in
                        Toggle(key.label, isOn: isHeld(key))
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
                    Button("Open System Settings", action: openAccessibilitySettings)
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
            model.edit { $0.indicator = style }
        }
    }

    private func isHeld(_ key: HoldKey) -> Binding<Bool> {
        Binding {
            model.config.key.contains(key)
        } set: { isOn in
            model.edit {
                if isOn { $0.key.insert(key) } else { $0.key.remove(key) }
            }
        }
    }

    private func refresh() {
        isLoginItem = SMAppService.mainApp.status == .enabled
        isAllowed = AXIsProcessTrusted()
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

    private func openAccessibilitySettings() {
        let pane = "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
        if let url = URL(string: pane) { NSWorkspace.shared.open(url) }
    }
}

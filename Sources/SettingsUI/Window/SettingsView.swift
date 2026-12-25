import AppKit
import Foundation
import PadModel
import SwiftUI

/// The content of the settings window.
public struct SettingsView: View {
    private let model: SettingsModel
    private let teacher: ShapeTeacher
    private let recorder: KeyRecorder

    public init(model: SettingsModel, teacher: ShapeTeacher, recorder: KeyRecorder) {
        self.model = model
        self.teacher = teacher
        self.recorder = recorder
    }

    public var body: some View {
        @Bindable var model = model
        VStack(spacing: 0) {
            if let error = model.file.error {
                BrokenConfigBanner(error: error, url: model.file.url, restore: model.restoreLastGood)
            }
            TabView(selection: $model.tab) {
                Tab("Pad", systemImage: "rectangle.inset.filled", value: SettingsModel.Tab.pad) {
                    PadTab(model: model)
                        .disabled(model.isReadOnly)
                }
                Tab("Shapes", systemImage: "scribble", value: SettingsModel.Tab.shapes) {
                    ShapesTab(model: model, teacher: teacher)
                }
                Tab("General", systemImage: "gear", value: SettingsModel.Tab.general) {
                    GeneralTab(model: model)
                }
            }
            .padding(.top, 8)
            .overlay(alignment: .bottom) { NoticeBar(model: model) }
        }
        .frame(minWidth: 940, minHeight: 620)
        .environment(recorder)
        .environment(model)
        .alert("The config was not saved", isPresented: $model.failure.isPresent) {
        } message: {
            Text(model.failure ?? "")
        }
    }
}

/// Why the window is read-only, and the two ways out.
struct BrokenConfigBanner: View {
    let error: ConfigError
    let url: URL
    let restore: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.title2)
                .foregroundStyle(.yellow)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text("The config file has an error. Settings are read-only and the last good config is active.")
                    .bold()
                ScrollView {
                    Text(error.problems.map(\.description).joined(separator: "\n"))
                        .font(.callout.monospaced())
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(maxHeight: 80)
                .fixedSize(horizontal: false, vertical: true)
            }
            Button("Open File") { NSWorkspace.shared.open(url) }
            Button("Restore Last Good", action: restore)
                .help("Keeps the broken file under another name")
        }
        .padding(12)
        .background(.yellow.opacity(0.15))
    }
}

/// Shows the notice of the model for a few seconds.
struct NoticeBar: View {
    private static let duration = Duration.seconds(8)

    let model: SettingsModel

    var body: some View {
        if let notice = model.notice {
            HStack(spacing: 12) {
                Text(notice.text)
                if notice.offersUndo {
                    Button("Undo", action: model.undo)
                        .buttonStyle(.plain)
                        .bold()
                        .foregroundStyle(.blue)
                        .help("Command+Z")
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 9)
            .background {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(.controlBackgroundColor))
                    .strokeBorder(.primary.opacity(0.2))
                    .shadow(color: .black.opacity(0.3), radius: 8, y: 2)
            }
            .padding(.bottom, 14)
            .task(id: notice.id) {
                AccessibilityNotification.Announcement(notice.text).post()
                try? await Task.sleep(for: Self.duration)
                if !Task.isCancelled { model.notice = nil }
            }
        }
    }
}

/// A short message at the bottom of the window.
struct Notice: Equatable {
    let id = UUID()
    let text: String
    var offersUndo = false
}

/// Undo and Redo of the Edit menu, for changes of the config.
public struct UndoCommands: View {
    private let model: SettingsModel

    public init(model: SettingsModel) {
        self.model = model
    }

    public var body: some View {
        Button(model.undoableEdit.map { "Undo \($0.name)" } ?? "Undo", action: model.undo)
            .keyboardShortcut("z")
            .disabled(model.undoableEdit == nil)
        Button(model.redoableEdit.map { "Redo \($0.name)" } ?? "Redo", action: model.redo)
            .keyboardShortcut("z", modifiers: [.command, .shift])
            .disabled(model.redoableEdit == nil)
    }
}

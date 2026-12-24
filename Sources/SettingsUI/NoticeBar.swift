import SwiftUI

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

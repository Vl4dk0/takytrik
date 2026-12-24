import SwiftUI

/// The name of the drawn shape and what it does.
struct ShapePill: View {
    let result: ShapeResult

    var body: some View {
        HStack(spacing: 9) {
            switch result {
            case .matched(let name, let action?):
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.white, .green)
                    .accessibilityHidden(true)
                Text(name).bold()
                Image(systemName: "arrow.right")
                    .foregroundStyle(.secondary)
                    .accessibilityLabel("runs")
                Text(action.label)
            case .matched(let name, nil):
                Image(systemName: "minus.circle.fill")
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
                Text(name).bold()
                Text("does nothing here")
                    .foregroundStyle(.secondary)
            case .unknown:
                Image(systemName: "questionmark.circle.fill")
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
                Text("Unknown shape").bold()
            }
        }
        .font(.system(size: 16))
        .lineLimit(1)
        .padding(.horizontal, 12)
        .frame(height: 36)
        .modifier(IndicatorSurface(cornerRadius: 18))
        .frame(maxWidth: 420)
    }
}

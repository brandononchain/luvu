import SwiftUI
import LuvuCore

struct SharedItemRow: View {
    let item: SharedItem
    let onComplete: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Button(action: onComplete) {
                Circle()
                    .stroke(LuvuTheme.muted.opacity(0.45), lineWidth: 1.25)
                    .frame(width: 25, height: 25)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Complete \(item.title)")

            VStack(alignment: .leading, spacing: 6) {
                Text(item.title)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(LuvuTheme.ink)

                HStack(spacing: 6) {
                    Text(label(for: item.kind))
                    if let startsAt = item.startsAt {
                        Text("·")
                        Text(startsAt, style: .time)
                    }
                    if let location = item.locationName {
                        Text("·")
                        Text(location)
                    }
                }
                .font(.system(size: 13))
                .foregroundStyle(LuvuTheme.muted)
            }

            Spacer(minLength: 8)

            Text(assigneeLabel)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(LuvuTheme.ink.opacity(0.8))
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(chipColor)
                .clipShape(Capsule())
        }
        .padding(16)
        .background(LuvuTheme.paper)
        .clipShape(RoundedRectangle(cornerRadius: LuvuTheme.radius))
    }

    private var assigneeLabel: String {
        switch item.assignee {
        case .me: return "me"
        case .partner: return "you"
        case .together: return "together"
        case .unassigned: return "open"
        }
    }

    private var chipColor: Color {
        switch item.assignee {
        case .me: return LuvuTheme.blush
        case .partner: return LuvuTheme.peach
        case .together: return LuvuTheme.lavender
        case .unassigned: return LuvuTheme.butter
        }
    }

    private func label(for kind: SharedItemKind) -> String {
        switch kind {
        case .doTask: return "Do"
        case .beThere: return "Be"
        case .plan: return "Plan"
        case .remember: return "Remember"
        case .ask: return "Ask"
        }
    }
}

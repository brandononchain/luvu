import SwiftUI
import LuvuCore

struct SharedItemRow: View {
    let item: SharedItem
    let onComplete: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 13) {
            Button(action: onComplete) {
                ZStack {
                    Circle()
                        .stroke(LuvuTheme.cocoa.opacity(0.25), lineWidth: 1.25)
                        .frame(width: 26, height: 26)

                    Circle()
                        .fill(LuvuTheme.ivory)
                        .frame(width: 18, height: 18)
                }
            }
            .buttonStyle(.luvuPress)
            .accessibilityLabel("Mark \(item.title) complete")

            VStack(alignment: .leading, spacing: 6) {
                Text(item.title)
                    .font(.system(size: 16.5, weight: .semibold))
                    .foregroundStyle(LuvuTheme.cocoa)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 6) {
                    Label(kindLabel, systemImage: kindIcon)

                    if let date = item.startsAt ?? item.dueAt {
                        Text("·")
                        Text(date.formatted(date: .omitted, time: .shortened))
                    }

                    if let location = item.locationName, !location.isEmpty {
                        Text("·")
                        Text(location)
                            .lineLimit(1)
                    }
                }
                .font(.system(size: 12.5))
                .foregroundStyle(LuvuTheme.textSecondary)
            }

            Spacer(minLength: 6)

            Text(assigneeLabel)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(LuvuTheme.cocoa.opacity(0.84))
                .padding(.horizontal, 9)
                .padding(.vertical, 6)
                .background(chipColor)
                .clipShape(Capsule())
        }
        .padding(16)
        .background(LuvuTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(LuvuTheme.oat.opacity(0.68), lineWidth: 1)
        }
    }

    private var assigneeLabel: String {
        switch item.assignee {
        case .me: return "me"
        case .partner: return "partner"
        case .together: return "together"
        case .unassigned: return "open"
        }
    }

    private var chipColor: Color {
        switch item.assignee {
        case .me: return LuvuTheme.dustyRose.opacity(0.22)
        case .partner: return LuvuTheme.oat.opacity(0.76)
        case .together: return LuvuTheme.mauve.opacity(0.18)
        case .unassigned: return LuvuTheme.sage.opacity(0.20)
        }
    }

    private var kindLabel: String {
        switch item.kind {
        case .doTask: return "Task"
        case .beThere: return "Time"
        case .plan: return "Plan"
        case .remember: return "Memory"
        case .ask: return "Question"
        }
    }

    private var kindIcon: String {
        switch item.kind {
        case .doTask: return "checkmark"
        case .beThere: return "clock"
        case .plan: return "calendar"
        case .remember: return "sparkles"
        case .ask: return "questionmark"
        }
    }
}

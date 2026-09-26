import SwiftUI
import LuvuCore

struct PlanDetailView: View {
    let plan: Plan
    @State private var prepMinutes = 30
    @State private var travelMinutes = 30
    @State private var calendarStatus: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text(plan.title)
                    .font(.system(size: 36, weight: .medium, design: .serif))

                if let notes = plan.notes {
                    Text(notes).foregroundStyle(LuvuTheme.textSecondary)
                }

                if let startsAt = plan.startsAt {
                    let timing = TimeIntelligence(
                        eventStart: startsAt,
                        preparationMinutes: prepMinutes,
                        travelMinutes: travelMinutes
                    )

                    VStack(alignment: .leading, spacing: 12) {
                        Label(startsAt.formatted(date: .abbreviated, time: .shortened), systemImage: "calendar")
                        Label("Leave by " + timing.leaveBy.formatted(date: .omitted, time: .shortened), systemImage: "car")
                        Label("Start getting ready by " + timing.startGettingReadyBy.formatted(date: .omitted, time: .shortened), systemImage: "clock")
                    }
                    .padding(16)
                    .background(LuvuTheme.oat.opacity(0.35))
                    .clipShape(RoundedRectangle(cornerRadius: 20))

                    Stepper("Prep: \(prepMinutes) min", value: $prepMinutes, in: 0...180, step: 5)
                    Stepper("Travel: \(travelMinutes) min", value: $travelMinutes, in: 0...240, step: 5)

                    Button("Add to Calendar") {
                        Task {
                            do {
                                _ = try await CalendarService().add(
                                    title: plan.title,
                                    timing: timing,
                                    location: plan.locationName
                                )
                                try await NotificationScheduler.scheduleTimeIntelligence(
                                    id: plan.id,
                                    title: plan.title,
                                    timing: timing
                                )
                                calendarStatus = "Added with leave-time reminders."
                            } catch {
                                calendarStatus = error.localizedDescription
                            }
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(LuvuTheme.cocoa)
                }

                if let calendarStatus {
                    Text(calendarStatus)
                        .font(.caption)
                        .foregroundStyle(LuvuTheme.textSecondary)
                }
            }
            .padding(20)
        }
        .background(LuvuTheme.ivory)
        .navigationBarTitleDisplayMode(.inline)
    }
}

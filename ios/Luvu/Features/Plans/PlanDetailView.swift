import SwiftUI
import LuvuCore

struct PlanDetailView: View {
    @EnvironmentObject private var session: SessionStore
    let plan: Plan

    @State private var prepMinutes: Int
    @State private var travelMinutes: Int
    @State private var items: [PlanItemRecord] = []
    @State private var newTask = ""
    @State private var calendarStatus: String?
    @State private var savedMoment = false

    private let repository = SharedLifeRepository()
    private let memoryEngine = MemoryEngineService()

    init(plan: Plan) {
        self.plan = plan
        _prepMinutes = State(initialValue: plan.preparationMinutes)
        _travelMinutes = State(initialValue: plan.travelMinutes)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text(plan.title)
                    .font(.system(size: 36, weight: .medium, design: .serif))

                if let notes = plan.notes {
                    Text(notes)
                        .foregroundStyle(LuvuTheme.textSecondary)
                }

                timingSection
                tasksSection
                memorySection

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
        .task { await loadItems() }
        .onChange(of: session.sharedLifeRevision) { _, _ in
            Task { await loadItems() }
        }
    }

    @ViewBuilder
    private var timingSection: some View {
        if let startsAt = plan.startsAt {
            let timing = TimeIntelligence(
                eventStart: startsAt,
                targetArrival: plan.targetArrivalAt ?? startsAt,
                preparationMinutes: prepMinutes,
                travelMinutes: travelMinutes
            )

            VStack(alignment: .leading, spacing: 12) {
                Text("Timing")
                    .font(.headline)

                Label(
                    startsAt.formatted(date: .abbreviated, time: .shortened),
                    systemImage: "calendar"
                )
                Label(
                    "Leave by " + timing.leaveBy.formatted(date: .omitted, time: .shortened),
                    systemImage: "car"
                )
                Label(
                    "Start getting ready by " + timing.startGettingReadyBy.formatted(date: .omitted, time: .shortened),
                    systemImage: "clock"
                )
            }
            .padding(16)
            .background(LuvuTheme.oat.opacity(0.35))
            .clipShape(RoundedRectangle(cornerRadius: 20))

            Stepper("Prep: \(prepMinutes) min", value: $prepMinutes, in: 0...180, step: 5)
            Stepper("Travel: \(travelMinutes) min", value: $travelMinutes, in: 0...240, step: 5)

            HStack {
                Button("Save timing") {
                    Task {
                        try? await repository.updatePlanTiming(
                            planID: plan.id,
                            preparationMinutes: prepMinutes,
                            travelMinutes: travelMinutes,
                            targetArrivalAt: timing.targetArrival
                        )
                        calendarStatus = "Timing saved for both of you."
                    }
                }
                .buttonStyle(.bordered)

                Button("Add to Calendar") {
                    Task {
                        do {
                            let calendarID = try await CalendarService().add(
                                title: plan.title,
                                timing: timing,
                                location: plan.locationName
                            )
                            try await NotificationScheduler.scheduleTimeIntelligence(
                                id: plan.id,
                                title: plan.title,
                                timing: timing
                            )
                            try await repository.updatePlanTiming(
                                planID: plan.id,
                                preparationMinutes: prepMinutes,
                                travelMinutes: travelMinutes,
                                targetArrivalAt: timing.targetArrival,
                                calendarEventID: calendarID
                            )
                            calendarStatus = "Added with get-ready and leave-time reminders."
                        } catch {
                            calendarStatus = error.localizedDescription
                        }
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(LuvuTheme.cocoa)
            }
        }
    }

    private var tasksSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Together")
                .font(.system(size: 26, weight: .medium, design: .serif))

            if items.isEmpty {
                Text("Nothing left to break down yet.")
                    .font(.subheadline)
                    .foregroundStyle(LuvuTheme.textSecondary)
            }

            ForEach(items) { item in
                Button {
                    Task {
                        try? await repository.completePlanItem(
                            id: item.id,
                            completed: item.completedAt == nil
                        )
                        await loadItems()
                    }
                } label: {
                    HStack {
                        Image(systemName: item.completedAt == nil ? "circle" : "checkmark.circle.fill")
                            .foregroundStyle(item.completedAt == nil ? LuvuTheme.mauve : LuvuTheme.sage)

                        Text(item.title)
                            .strikethrough(item.completedAt != nil)
                            .foregroundStyle(LuvuTheme.cocoa)

                        Spacer()
                    }
                    .padding(.vertical, 4)
                }
                .buttonStyle(.plain)
            }

            HStack {
                TextField("Add a task", text: $newTask)
                    .textFieldStyle(.roundedBorder)

                Button {
                    Task { await addTask() }
                } label: {
                    Image(systemName: "plus")
                }
                .buttonStyle(.borderedProminent)
                .tint(LuvuTheme.dustyRose)
                .disabled(newTask.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .padding(16)
        .background(.white.opacity(0.86))
        .clipShape(RoundedRectangle(cornerRadius: 22))
    }

    private var memorySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Afterward")
                .font(.headline)

            Button {
                Task { await saveAsMoment() }
            } label: {
                Label(
                    savedMoment ? "Saved to your story" : "Save this plan as a moment",
                    systemImage: savedMoment ? "heart.fill" : "heart"
                )
            }
            .buttonStyle(.bordered)
            .disabled(savedMoment)
        }
    }

    private func loadItems() async {
        items = (try? await repository.planItems(planID: plan.id)) ?? []
    }

    private func addTask() async {
        guard
            let userID = SupabaseProvider.client.auth.currentUser?.id
        else { return }

        let clean = newTask.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }

        do {
            _ = try await repository.addPlanItem(
                planID: plan.id,
                householdID: plan.householdID,
                title: clean,
                createdBy: userID,
                sortOrder: items.count
            )
            newTask = ""
            await loadItems()
        } catch {}
    }

    private func saveAsMoment() async {
        guard let userID = SupabaseProvider.client.auth.currentUser?.id else { return }

        let moment = Moment(
            householdID: plan.householdID,
            kind: .milestone,
            title: plan.title,
            body: plan.notes,
            happenedAt: plan.endsAt ?? plan.startsAt ?? .now,
            relatedPlanID: plan.id,
            createdBy: userID
        )

        do {
            try await repository.createMoment(moment)

            _ = try? await memoryEngine.distill(
                householdID: plan.householdID,
                sourceType: "plan",
                sourceID: plan.id,
                sourceText: [
                    "Plan: \(plan.title).",
                    plan.notes,
                    plan.locationName.map { "Location: \($0)." }
                ]
                .compactMap { $0 }
                .joined(separator: " ")
            )

            savedMoment = true
        } catch {}
    }
}

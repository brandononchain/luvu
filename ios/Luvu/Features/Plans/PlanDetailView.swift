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
    @State private var savingTiming = false
    @State private var addingCalendar = false

    private let repository = SharedLifeRepository()
    private let memoryEngine = MemoryEngineService()

    init(plan: Plan) {
        self.plan = plan
        _prepMinutes = State(initialValue: plan.preparationMinutes)
        _travelMinutes = State(initialValue: plan.travelMinutes)
    }

    var body: some View {
        LuvuPage {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 7) {
                    Text(plan.title)
                        .font(.system(size: 34, weight: .medium, design: .serif))
                        .foregroundStyle(LuvuTheme.cocoa)

                    if let notes = plan.notes, !notes.isEmpty {
                        Text(notes)
                            .font(.system(size: 14))
                            .foregroundStyle(LuvuTheme.textSecondary)
                    }

                    if let location = plan.locationName, !location.isEmpty {
                        Label(location, systemImage: "mappin")
                            .font(.system(size: 13))
                            .foregroundStyle(LuvuTheme.textSecondary)
                    }
                }
                .padding(.top, 12)

                timingSection
                tasksSection
                memorySection

                if let calendarStatus {
                    Text(calendarStatus)
                        .font(.system(size: 12.5))
                        .foregroundStyle(LuvuTheme.textSecondary)
                        .padding(.horizontal, 2)
                }
            }
        }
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

            LuvuCard {
                VStack(alignment: .leading, spacing: 14) {
                    LuvuSectionHeader(
                        title: "Timing",
                        detail: "luvu works backward so you know when to start moving."
                    )

                    VStack(alignment: .leading, spacing: 9) {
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
                    .font(.system(size: 14))
                    .foregroundStyle(LuvuTheme.cocoa)

                    Divider().overlay(LuvuTheme.oat)

                    Stepper("Get ready: \(prepMinutes) min", value: $prepMinutes, in: 0...180, step: 5)
                        .font(.system(size: 14.5))

                    Stepper("Travel: \(travelMinutes) min", value: $travelMinutes, in: 0...240, step: 5)
                        .font(.system(size: 14.5))

                    HStack(spacing: 10) {
                        Button {
                            Task { await saveTiming(timing) }
                        } label: {
                            Group {
                                if savingTiming {
                                    ProgressView().tint(LuvuTheme.cocoa)
                                } else {
                                    Text("Save timing")
                                }
                            }
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(LuvuTheme.cocoa)
                            .frame(maxWidth: .infinity)
                            .frame(height: 46)
                            .background(LuvuTheme.oat.opacity(0.52))
                            .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
                        }
                        .buttonStyle(.luvuPress)
                        .disabled(savingTiming || addingCalendar)

                        Button {
                            Task { await addToCalendar(timing) }
                        } label: {
                            Group {
                                if addingCalendar {
                                    ProgressView().tint(.white)
                                } else {
                                    Label("Calendar", systemImage: "calendar.badge.plus")
                                }
                            }
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 46)
                            .background(LuvuTheme.cocoa)
                            .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
                        }
                        .buttonStyle(.luvuPress)
                        .disabled(savingTiming || addingCalendar)
                    }
                }
            }
        }
    }

    private var tasksSection: some View {
        LuvuCard {
            VStack(alignment: .leading, spacing: 14) {
                LuvuSectionHeader(
                    title: "Together",
                    detail: items.isEmpty ? "Break the plan into a few simple steps." : nil
                )

                if !items.isEmpty {
                    ForEach(items) { item in
                        Button {
                            Task { await toggle(item) }
                        } label: {
                            HStack(spacing: 10) {
                                Image(
                                    systemName: item.completedAt == nil
                                        ? "circle"
                                        : "checkmark.circle.fill"
                                )
                                .foregroundStyle(
                                    item.completedAt == nil
                                        ? LuvuTheme.mauve
                                        : LuvuTheme.sage
                                )

                                Text(item.title)
                                    .font(.system(size: 14.5))
                                    .foregroundStyle(LuvuTheme.cocoa)
                                    .strikethrough(item.completedAt != nil)

                                Spacer()
                            }
                            .frame(minHeight: 36)
                        }
                        .buttonStyle(.luvuPress)
                    }

                    Divider().overlay(LuvuTheme.oat)
                }

                HStack(spacing: 10) {
                    TextField("Add a step", text: $newTask)
                        .padding(.horizontal, 13)
                        .frame(height: 46)
                        .background(LuvuTheme.ivory)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                    Button {
                        Task { await addTask() }
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 46, height: 46)
                            .background(LuvuTheme.dustyRose)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(.luvuPress)
                    .disabled(cleanTask.isEmpty)
                }
            }
        }
    }

    private var memorySection: some View {
        LuvuCard {
            VStack(alignment: .leading, spacing: 10) {
                Text("Afterward")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(LuvuTheme.cocoa)

                Text("When this becomes something worth keeping, save it to Moments.")
                    .font(.system(size: 13))
                    .foregroundStyle(LuvuTheme.textSecondary)

                Button {
                    Task { await saveAsMoment() }
                } label: {
                    LuvuSecondaryButtonLabel(
                        title: savedMoment ? "Saved to Moments" : "Save as a moment",
                        icon: savedMoment ? "heart.fill" : "heart"
                    )
                }
                .buttonStyle(.luvuPress)
                .disabled(savedMoment)
            }
        }
    }

    private var cleanTask: String {
        newTask.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func loadItems() async {
        do {
            items = try await repository.planItems(planID: plan.id)
        } catch {
            session.errorMessage = "Couldn’t load the steps for this plan. \(error.localizedDescription)"
        }
    }

    private func saveTiming(_ timing: TimeIntelligence) async {
        savingTiming = true
        defer { savingTiming = false }

        do {
            try await repository.updatePlanTiming(
                planID: plan.id,
                preparationMinutes: prepMinutes,
                travelMinutes: travelMinutes,
                targetArrivalAt: timing.targetArrival
            )
            calendarStatus = "Timing saved for both of you."
        } catch {
            session.errorMessage = "Couldn’t save the timing. \(error.localizedDescription)"
        }
    }

    private func addToCalendar(_ timing: TimeIntelligence) async {
        addingCalendar = true
        defer { addingCalendar = false }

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

            calendarStatus = "Added to Calendar with get-ready and leave-time reminders."
        } catch {
            session.errorMessage = "Couldn’t add this plan to Calendar. \(error.localizedDescription)"
        }
    }

    private func toggle(_ item: PlanItemRecord) async {
        do {
            try await repository.completePlanItem(
                id: item.id,
                completed: item.completedAt == nil
            )
            await loadItems()
        } catch {
            session.errorMessage = "Couldn’t update that step. \(error.localizedDescription)"
        }
    }

    private func addTask() async {
        guard let userID = SupabaseProvider.client.auth.currentUser?.id else { return }
        guard !cleanTask.isEmpty else { return }

        do {
            _ = try await repository.addPlanItem(
                planID: plan.id,
                householdID: plan.householdID,
                title: cleanTask,
                createdBy: userID,
                sortOrder: items.count
            )
            newTask = ""
            await loadItems()
        } catch {
            session.errorMessage = "Couldn’t add that step. \(error.localizedDescription)"
        }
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
        } catch {
            session.errorMessage = "Couldn’t save this plan as a moment. \(error.localizedDescription)"
        }
    }
}

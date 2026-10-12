import SwiftUI
import LuvuCore

struct SharedLifeTabView: View {
    @EnvironmentObject private var session: SessionStore

    var body: some View {
        TabView {
            HomeView()
                .tabItem { Label("Us", systemImage: "heart") }

            PlansView()
                .tabItem { Label("Plans", systemImage: "calendar") }

            MomentsView()
                .tabItem { Label("Moments", systemImage: "photo.on.rectangle") }

            MemoriesView()
                .tabItem { Label("Memories", systemImage: "sparkles") }

            MoreView()
                .tabItem { Label("More", systemImage: "ellipsis.circle") }
        }
        .tint(LuvuTheme.dustyRose)
        .sheet(
            isPresented: Binding(
                get: { session.deepLinkedItemID != nil },
                set: { if !$0 { session.deepLinkedItemID = nil } }
            )
        ) {
            if let id = session.deepLinkedItemID {
                DeepLinkedItemView(itemID: id)
                    .environmentObject(session)
            }
        }
        .sheet(
            isPresented: Binding(
                get: { session.deepLinkedPlanID != nil },
                set: { if !$0 { session.deepLinkedPlanID = nil } }
            )
        ) {
            if let id = session.deepLinkedPlanID {
                DeepLinkedPlanView(planID: id)
                    .environmentObject(session)
            }
        }
    }
}

private struct DeepLinkedItemView: View {
    @EnvironmentObject private var session: SessionStore
    @Environment(\.dismiss) private var dismiss

    let itemID: UUID

    private var item: SharedItem? {
        session.items.first { $0.id == itemID }
    }

    var body: some View {
        NavigationStack {
            Group {
                if let item {
                    VStack(alignment: .leading, spacing: 18) {
                        Text(item.title)
                            .font(.system(size: 32, weight: .medium, design: .serif))

                        HStack {
                            Text(item.kind.rawValue.capitalized)
                            Text("·")
                            Text(item.assignee.rawValue.capitalized)
                        }
                        .font(.subheadline)
                        .foregroundStyle(LuvuTheme.textSecondary)

                        if let startsAt = item.startsAt {
                            Label(
                                startsAt.formatted(date: .abbreviated, time: .shortened),
                                systemImage: "calendar"
                            )
                        }

                        if let place = item.locationName {
                            Label(place, systemImage: "mappin")
                        }

                        if item.status != .completed {
                            Button("Mark complete") {
                                Task {
                                    await session.complete(item)
                                    dismiss()
                                }
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(LuvuTheme.cocoa)
                        }

                        Spacer()
                    }
                    .padding(24)
                } else {
                    ContentUnavailableView(
                        "This shared item isn't available",
                        systemImage: "heart.slash",
                        description: Text("It may have been completed or removed.")
                    )
                }
            }
            .background(LuvuTheme.ivory)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

private struct DeepLinkedPlanView: View {
    @EnvironmentObject private var session: SessionStore
    @Environment(\.dismiss) private var dismiss

    let planID: UUID

    @State private var plan: Plan?
    @State private var loadFailed = false
    private let repository = SharedLifeRepository()

    var body: some View {
        NavigationStack {
            Group {
                if let plan {
                    PlanDetailView(plan: plan)
                        .environmentObject(session)
                } else if loadFailed {
                    ContentUnavailableView(
                        "Plan unavailable",
                        systemImage: "calendar.badge.exclamationmark",
                        description: Text("This plan may have been removed or couldn’t be loaded.")
                    )
                } else {
                    ProgressView()
                        .tint(LuvuTheme.cocoa)
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .task { await load() }
        }
    }

    private func load() async {
        guard let householdID = session.householdID else {
            loadFailed = true
            return
        }

        do {
            let plans = try await repository.plans(householdID: householdID)
            plan = plans.first { $0.id == planID }
            loadFailed = plan == nil
        } catch {
            loadFailed = true
            session.errorMessage = "Couldn’t open that plan. \(error.localizedDescription)"
        }
    }
}

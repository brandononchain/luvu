import SwiftUI
import LuvuCore

struct PlansView: View {
    @EnvironmentObject private var session: SessionStore
    @State private var plans: [Plan] = []
    @State private var error: String?
    private let repository = SharedLifeRepository()

    var body: some View {
        NavigationStack {
            List {
                if plans.isEmpty {
                    ContentUnavailableView(
                        "No plans yet",
                        systemImage: "calendar",
                        description: Text("Trips, dates, appointments, and bigger shared goals will live here.")
                    )
                    .listRowBackground(Color.clear)
                } else {
                    ForEach(plans) { plan in
                        NavigationLink {
                            PlanDetailView(plan: plan)
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(plan.title).font(.headline)
                                if let startsAt = plan.startsAt {
                                    Text(startsAt.formatted(date: .abbreviated, time: .shortened))
                                        .font(.caption)
                                        .foregroundStyle(LuvuTheme.textSecondary)
                                }
                            }
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(LuvuTheme.ivory)
            .navigationTitle("Plans")
            .task { await load() }
            .refreshable { await load() }
            .onChange(of: session.sharedLifeRevision) { _, _ in
                Task { await load() }
            }
        }
    }

    private func load() async {
        guard let householdID = session.householdID else { return }
        do { plans = try await repository.plans(householdID: householdID) }
        catch { self.error = error.localizedDescription }
    }
}

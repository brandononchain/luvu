import SwiftUI
import LuvuCore

struct PlansView: View {
    @EnvironmentObject private var session: SessionStore
    @State private var plans: [Plan] = []
    @State private var loading = false

    private let repository = SharedLifeRepository()

    var body: some View {
        NavigationStack {
            LuvuPage {
                VStack(alignment: .leading, spacing: 18) {
                    LuvuSectionHeader(
                        title: "Plans",
                        detail: "Trips, dates, appointments, and the things you’re building toward together."
                    )
                    .padding(.top, 18)

                    if loading && plans.isEmpty {
                        ProgressView()
                            .tint(LuvuTheme.cocoa)
                            .frame(maxWidth: .infinity)
                            .padding(.top, 42)
                    } else if plans.isEmpty {
                        LuvuEmptyState(
                            icon: "calendar",
                            title: "Nothing planned yet.",
                            message: "Add something from Us or iMessage and luvu will organize it here."
                        )
                    } else {
                        LazyVStack(spacing: 10) {
                            ForEach(plans) { plan in
                                NavigationLink {
                                    PlanDetailView(plan: plan)
                                } label: {
                                    planCard(plan)
                                }
                                .buttonStyle(.luvuPress)
                            }
                        }
                    }
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .task { await load() }
            .refreshable { await load() }
            .onChange(of: session.sharedLifeRevision) { _, _ in
                Task { await load() }
            }
        }
    }

    private func planCard(_ plan: Plan) -> some View {
        LuvuCard(padding: 16) {
            HStack(alignment: .top, spacing: 14) {
                Image(systemName: plan.status == .completed ? "checkmark.circle.fill" : "calendar")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(plan.status == .completed ? LuvuTheme.sage : LuvuTheme.mauve)
                    .frame(width: 38, height: 38)
                    .background(LuvuTheme.oat.opacity(0.46))
                    .clipShape(Circle())

                VStack(alignment: .leading, spacing: 6) {
                    Text(plan.title)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(LuvuTheme.cocoa)
                        .multilineTextAlignment(.leading)

                    if let startsAt = plan.startsAt {
                        Label(
                            startsAt.formatted(date: .abbreviated, time: .shortened),
                            systemImage: "clock"
                        )
                        .font(.system(size: 12.5))
                        .foregroundStyle(LuvuTheme.textSecondary)
                    }

                    if let location = plan.locationName, !location.isEmpty {
                        Label(location, systemImage: "mappin")
                            .font(.system(size: 12.5))
                            .foregroundStyle(LuvuTheme.textSecondary)
                            .lineLimit(1)
                    }
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(LuvuTheme.mauve)
                    .padding(.top, 8)
            }
        }
    }

    private func load() async {
        guard let householdID = session.householdID else { return }
        loading = true
        defer { loading = false }

        do {
            plans = try await repository.plans(householdID: householdID)
        } catch {
            session.errorMessage = "Couldn’t load your plans. \(error.localizedDescription)"
        }
    }
}

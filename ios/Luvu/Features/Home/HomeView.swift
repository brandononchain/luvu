import SwiftUI
import LuvuCore

struct HomeView: View {
    @EnvironmentObject private var session: SessionStore
    @State private var captureText = ""
    @State private var selectedTab: Tab = .today
    @State private var showingAgent = false

    enum Tab: String, CaseIterable {
        case today = "Today"
        case plans = "Plans"
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    header
                    agentLauncher
                    capture
                    tabs

                    if selectedTab == .today {
                        todaySection
                    } else {
                        plansSection
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 32)
            }
            .background(LuvuTheme.ivory)
            .toolbar(.hidden, for: .navigationBar)
            .refreshable {
                try? await session.refreshHousehold()
            }
            .sheet(isPresented: $showingAgent) {
                AgentView()
                    .environmentObject(session)
            }
            .sheet(
                isPresented: Binding(
                    get: { !session.proposals.isEmpty },
                    set: { if !$0 { session.proposals = [] } }
                )
            ) {
                ProposalReviewSheet()
                    .environmentObject(session)
                    .presentationDetents([.medium, .large])
            }
        }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 5) {
                Image("BrandWordmark")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 82, height: 36)
                    .accessibilityLabel("luvu")

                Text("You + \(session.partnerName)")
                    .font(.system(size: 31, weight: .medium, design: .serif))
                    .foregroundStyle(LuvuTheme.cocoa)

                Text("Same team. Always.")
                    .font(.system(size: 13))
                    .foregroundStyle(LuvuTheme.textSecondary)
            }

            Spacer()

            Menu {
                Button("Refresh") {
                    Task { try? await session.refreshHousehold() }
                }

                Button("Sign out", role: .destructive) {
                    Task { await session.signOut() }
                }
            } label: {
                Image(systemName: "heart")
                    .font(.system(size: 18, weight: .medium))
                    .frame(width: 44, height: 44)
                    .background(LuvuTheme.oat.opacity(0.55))
                    .clipShape(Circle())
            }
        }
        .padding(.top, 18)
    }

    private var capture: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("What are we figuring out?")
                .font(.system(size: 22, weight: .medium, design: .serif))
                .foregroundStyle(LuvuTheme.cocoa)

            HStack(spacing: 10) {
                TextField("Add something for us…", text: $captureText, axis: .vertical)
                    .textFieldStyle(.plain)
                    .font(.system(size: 16))
                    .lineLimit(1...3)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)
                    .background(.white.opacity(0.92))
                    .clipShape(RoundedRectangle(cornerRadius: 18))
                    .overlay {
                        RoundedRectangle(cornerRadius: 18)
                            .stroke(LuvuTheme.oat.opacity(0.65), lineWidth: 1)
                    }

                Button {
                    let text = captureText
                    guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
                    Task {
                        await session.extract(text)
                        if session.errorMessage == nil {
                            captureText = ""
                        }
                    }
                } label: {
                    Group {
                        if session.isWorking {
                            ProgressView().tint(.white)
                        } else {
                            Image(systemName: "arrow.up")
                                .font(.system(size: 17, weight: .bold))
                        }
                    }
                    .frame(width: 54, height: 54)
                    .background(LuvuTheme.dustyRose)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 18))
                }
                .disabled(session.isWorking)
                .accessibilityLabel("Ask luvu")
            }

            Text("luvu will show you what it understood before anything is added.")
                .font(.system(size: 12))
                .foregroundStyle(LuvuTheme.textSecondary)
        }
    }

    private var agentLauncher: some View {
        Button {
            showingAgent = true
        } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Ask luvu")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(LuvuTheme.cocoa)

                    Text("Talk through plans, open loops, or what luvu remembers.")
                        .font(.system(size: 12))
                        .foregroundStyle(LuvuTheme.textSecondary)
                        .multilineTextAlignment(.leading)
                }

                Spacer()

                Image(systemName: "sparkles")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(LuvuTheme.dustyRose)
            }
            .padding(16)
            .background(LuvuTheme.oat.opacity(0.38))
            .clipShape(
                RoundedRectangle(
                    cornerRadius: 20,
                    style: .continuous
                )
            )
        }
        .buttonStyle(.plain)
    }

    private var tabs: some View {
        HStack(spacing: 8) {
            ForEach(Tab.allCases, id: \.self) { tab in
                Button(tab.rawValue) {
                    selectedTab = tab
                }
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(selectedTab == tab ? .white : LuvuTheme.cocoa)
                .padding(.horizontal, 16)
                .frame(height: 38)
                .background(selectedTab == tab ? LuvuTheme.cocoa : LuvuTheme.oat.opacity(0.42))
                .clipShape(Capsule())
            }
        }
    }

    private var todaySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Today")
                    .font(.system(size: 24, weight: .medium, design: .serif))
                    .foregroundStyle(LuvuTheme.cocoa)

                Spacer()

                Text("\(openItems.count) open")
                    .font(.system(size: 12))
                    .foregroundStyle(LuvuTheme.textSecondary)
            }

            if openItems.isEmpty {
                emptyState("Nothing waiting on you two.")
            } else {
                ForEach(openItems) { item in
                    SharedItemRow(item: item) {
                        Task { await session.complete(item) }
                    }
                }
            }
        }
    }

    private var plansSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Plans")
                .font(.system(size: 24, weight: .medium, design: .serif))
                .foregroundStyle(LuvuTheme.cocoa)

            let plans = session.items.filter { $0.kind == .plan && $0.status != .completed }

            if plans.isEmpty {
                emptyState("Your shared plans will live here.")
            } else {
                ForEach(plans) { item in
                    SharedItemRow(item: item) {
                        Task { await session.complete(item) }
                    }
                }
            }
        }
    }

    private var openItems: [SharedItem] {
        session.items.filter { $0.status != .completed && $0.status != .archived }
    }

    private func emptyState(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 14))
            .foregroundStyle(LuvuTheme.textSecondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(18)
            .background(LuvuTheme.oat.opacity(0.32))
            .clipShape(RoundedRectangle(cornerRadius: 20))
    }
}

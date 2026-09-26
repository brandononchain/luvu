import SwiftUI
import LuvuCore

struct HomeView: View {
    @EnvironmentObject private var store: HouseholdStore
    @State private var captureText = ""
    @State private var selectedTab: Tab = .today

    enum Tab: String, CaseIterable {
        case today = "Today"
        case plans = "Plans"
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    header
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
            .background(LuvuTheme.cream)
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text("luvu")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(LuvuTheme.muted)

                Text("You + \(store.partnerName)")
                    .font(.system(size: 31, weight: .semibold, design: .rounded))
                    .foregroundStyle(LuvuTheme.ink)
            }

            Spacer()

            Text("♡")
                .font(.system(size: 26))
                .foregroundStyle(LuvuTheme.ink)
        }
        .padding(.top, 18)
    }

    private var capture: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("What are we figuring out?")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(LuvuTheme.ink)

            HStack(spacing: 10) {
                TextField("Add something for us…", text: $captureText)
                    .textFieldStyle(.plain)
                    .font(.system(size: 16))
                    .padding(.horizontal, 16)
                    .frame(height: 54)
                    .background(LuvuTheme.paper)
                    .clipShape(RoundedRectangle(cornerRadius: 18))

                Button {
                    let trimmed = captureText.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !trimmed.isEmpty else { return }
                    store.add(title: trimmed)
                    captureText = ""
                } label: {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 17, weight: .bold))
                        .frame(width: 54, height: 54)
                        .background(LuvuTheme.ink)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 18))
                }
                .accessibilityLabel("Add to us")
            }
        }
    }

    private var tabs: some View {
        HStack(spacing: 8) {
            ForEach(Tab.allCases, id: \.self) { tab in
                Button(tab.rawValue) {
                    selectedTab = tab
                }
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(selectedTab == tab ? LuvuTheme.ink : LuvuTheme.muted)
                .padding(.horizontal, 16)
                .frame(height: 38)
                .background(selectedTab == tab ? LuvuTheme.paper : .clear)
                .clipShape(Capsule())
            }
        }
    }

    private var todaySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Today")
                .font(.system(size: 23, weight: .semibold, design: .rounded))
                .foregroundStyle(LuvuTheme.ink)

            ForEach(store.items.filter { $0.status != .completed }) { item in
                SharedItemRow(item: item) {
                    store.complete(item)
                }
            }
        }
    }

    private var plansSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Plans")
                .font(.system(size: 23, weight: .semibold, design: .rounded))
                .foregroundStyle(LuvuTheme.ink)

            ForEach(store.items.filter { $0.kind == .plan }) { item in
                SharedItemRow(item: item) {
                    store.complete(item)
                }
            }
        }
    }
}

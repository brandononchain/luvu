import SwiftUI
import LuvuCore

struct HomeView: View {
    @EnvironmentObject private var session: SessionStore

    @State private var captureText = ""
    @State private var showingAgent = false
    @FocusState private var captureFocused: Bool

    var body: some View {
        NavigationStack {
            LuvuPage {
                VStack(alignment: .leading, spacing: 22) {
                    header
                        .padding(.top, 16)

                    quickCapture
                    openLoopSection
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .refreshable {
                do {
                    try await session.refreshHousehold()
                } catch {
                    session.errorMessage = "Couldn’t refresh your shared luvu. \(error.localizedDescription)"
                }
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
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center) {
                Image("BrandWordmark")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 78, height: 34)
                    .accessibilityLabel("luvu")

                Spacer()

                Menu {
                    Button("Refresh") {
                        Task {
                            do {
                                try await session.refreshHousehold()
                            } catch {
                                session.errorMessage = "Couldn’t refresh your shared luvu. \(error.localizedDescription)"
                            }
                        }
                    }

                    Button("Sign out", role: .destructive) {
                        Task { await session.signOut() }
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(LuvuTheme.cocoa)
                        .frame(width: 42, height: 42)
                        .background(LuvuTheme.oat.opacity(0.52))
                        .clipShape(Circle())
                }
            }

            VStack(alignment: .leading, spacing: 5) {
                Text("You + \(session.partnerName)")
                    .font(.system(size: 31, weight: .medium, design: .serif))
                    .foregroundStyle(LuvuTheme.cocoa)

                Text("What matters to the two of you, without digging through the chat.")
                    .font(.system(size: 14))
                    .foregroundStyle(LuvuTheme.textSecondary)
            }
        }
    }

    private var quickCapture: some View {
        LuvuCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Add something to us")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(LuvuTheme.cocoa)

                        Text("A plan, task, appointment, reminder, or something worth remembering.")
                            .font(.system(size: 12.5))
                            .foregroundStyle(LuvuTheme.textSecondary)
                    }

                    Spacer()
                }

                HStack(alignment: .bottom, spacing: 10) {
                    TextField(
                        "e.g. Dinner Friday at 7, book a table",
                        text: $captureText,
                        axis: .vertical
                    )
                    .textFieldStyle(.plain)
                    .font(.system(size: 16))
                    .lineLimit(1...4)
                    .focused($captureFocused)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 13)
                    .background(LuvuTheme.ivory)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

                    Button(action: submitCapture) {
                        Group {
                            if session.isWorking {
                                ProgressView().tint(.white)
                            } else {
                                Image(systemName: "arrow.up")
                                    .font(.system(size: 16, weight: .bold))
                            }
                        }
                        .frame(width: 50, height: 50)
                        .background(LuvuTheme.dustyRose)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .buttonStyle(.luvuPress)
                    .disabled(cleanCapture.isEmpty || session.isWorking)
                    .accessibilityLabel("Add to luvu")
                }

                HStack {
                    Text("You’ll review what luvu understood before it saves anything.")
                        .font(.system(size: 11.5))
                        .foregroundStyle(LuvuTheme.textSecondary)

                    Spacer()

                    Button {
                        showingAgent = true
                    } label: {
                        Label("Ask luvu", systemImage: "sparkles")
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(LuvuTheme.cocoa)
                    }
                    .buttonStyle(.luvuPress)
                }
            }
        }
    }

    private var openLoopSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            LuvuSectionHeader(
                title: "For us",
                detail: openItems.isEmpty
                    ? "Nothing needs your attention right now."
                    : "\(openItems.count) open \(openItems.count == 1 ? "thing" : "things")"
            )

            if openItems.isEmpty {
                LuvuEmptyState(
                    icon: "heart",
                    title: "You’re caught up.",
                    message: "When either of you adds something, it’ll show up here for both of you."
                )
            } else {
                VStack(spacing: 10) {
                    ForEach(openItems) { item in
                        SharedItemRow(item: item) {
                            Task { await session.complete(item) }
                        }
                    }
                }
            }
        }
    }

    private var cleanCapture: String {
        captureText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var openItems: [SharedItem] {
        session.items
            .filter { $0.status != .completed && $0.status != .archived }
            .sorted { lhs, rhs in
                let left = lhs.startsAt ?? lhs.dueAt ?? .distantFuture
                let right = rhs.startsAt ?? rhs.dueAt ?? .distantFuture
                return left < right
            }
    }

    private func submitCapture() {
        guard !cleanCapture.isEmpty, !session.isWorking else { return }
        let text = cleanCapture
        captureFocused = false

        Task {
            await session.extract(text)
            if session.errorMessage == nil {
                captureText = ""
            }
        }
    }
}

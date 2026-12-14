import SwiftUI
import UIKit
import LuvuCore

struct MoreView: View {
    @EnvironmentObject private var session: SessionStore

    @State private var exportURL: URL?
    @State private var retainSourceText = false
    @State private var littleMoments = true
    @State private var weeklyPreview = true
    @State private var deleting = false
    @State private var leaving = false
    @State private var hasLoadedSettings = false
    @State private var savingSettings = false
    @State private var calendarSyncOn = true
    @State private var calendarDenied = false
    @State private var showShortcutSteps = false

    private let settingsService = HouseholdSettingsService()

    var body: some View {
        NavigationStack {
            LuvuPage {
                VStack(alignment: .leading, spacing: 18) {
                    LuvuSectionHeader(
                        title: "More",
                        detail: "Privacy, suggestions, and control over your shared data."
                    )
                    .padding(.top, 18)

                    NavigationLink {
                        SuggestionsView()
                    } label: {
                        LuvuCard {
                            HStack(spacing: 14) {
                                Image(systemName: "wand.and.stars")
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundStyle(LuvuTheme.mauve)
                                    .frame(width: 42, height: 42)
                                    .background(LuvuTheme.oat.opacity(0.58))
                                    .clipShape(Circle())

                                VStack(alignment: .leading, spacing: 3) {
                                    Text("Suggestions")
                                        .font(.system(size: 16.5, weight: .semibold))
                                        .foregroundStyle(LuvuTheme.cocoa)

                                    Text("Optional nudges based on plans and approved memory.")
                                        .font(.system(size: 12.5))
                                        .foregroundStyle(LuvuTheme.textSecondary)
                                        .multilineTextAlignment(.leading)
                                }

                                Spacer()

                                Image(systemName: "chevron.right")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(LuvuTheme.mauve)
                            }
                        }
                    }
                    .buttonStyle(.luvuPress)

                    calendarCard

                    handsFreeCard

                    privacyCard
                    dataCard
                    accountCard
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .task { await loadSettings() }
            .confirmationDialog(
                "Leave this luvu?",
                isPresented: $leaving,
                titleVisibility: .visible
            ) {
                Button("Leave shared luvu", role: .destructive) {
                    Task { await session.leaveHousehold() }
                }
            } message: {
                Text("You’ll disconnect from your person and this shared space.")
            }
            .confirmationDialog(
                "Delete your account?",
                isPresented: $deleting,
                titleVisibility: .visible
            ) {
                Button("Delete account", role: .destructive) {
                    Task { await session.deleteAccount() }
                }
            } message: {
                Text("This is permanent. Shared household data may remain available to the paired member.")
            }
        }
    }

    private var calendarCard: some View {
        LuvuCard {
            VStack(alignment: .leading, spacing: 12) {
                settingToggle(
                    "Add our plans to my calendar",
                    detail: "Anything either of you adds with a time goes on a “luvu” calendar on this iPhone, with a reminder an hour before.",
                    isOn: $calendarSyncOn
                )

                if calendarDenied && calendarSyncOn {
                    Button {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    } label: {
                        Label("Allow calendar access in Settings", systemImage: "gear")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(LuvuTheme.cocoa)
                    }
                    .buttonStyle(.luvuPress)
                    .transition(.opacity)
                }
            }
            .animation(LuvuMotion.standard, value: calendarDenied)
        }
        .task {
            calendarSyncOn = CalendarSync.shared.isEnabled
            calendarDenied = CalendarSync.shared.accessDenied
        }
        .onChange(of: calendarSyncOn) { _, isOn in
            CalendarSync.shared.isEnabled = isOn
            Task {
                if isOn {
                    await session.syncCalendarNow()
                } else {
                    CalendarSync.shared.removeAll()
                }
                calendarDenied = CalendarSync.shared.accessDenied
            }
        }
    }

    private var handsFreeCard: some View {
        LuvuCard {
            VStack(alignment: .leading, spacing: 12) {
                Button {
                    withAnimation(LuvuMotion.standard) { showShortcutSteps.toggle() }
                } label: {
                    HStack(spacing: 14) {
                        Image(systemName: "text.bubble")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(LuvuTheme.mauve)
                            .frame(width: 42, height: 42)
                            .background(LuvuTheme.oat.opacity(0.58))
                            .clipShape(Circle())

                        VStack(alignment: .leading, spacing: 3) {
                            Text("Hands-free from Messages")
                                .font(.system(size: 16.5, weight: .semibold))
                                .foregroundStyle(LuvuTheme.cocoa)
                            Text("Let luvu read texts from your person and offer to add plans.")
                                .font(.system(size: 12.5))
                                .foregroundStyle(LuvuTheme.textSecondary)
                                .multilineTextAlignment(.leading)
                        }

                        Spacer()

                        Image(systemName: "chevron.down")
                            .rotationEffect(.degrees(showShortcutSteps ? 180 : 0))
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(LuvuTheme.mauve)
                    }
                }
                .buttonStyle(.luvuPress)

                if showShortcutSteps {
                    VStack(alignment: .leading, spacing: 10) {
                        shortcutStep(1, "Open Shortcuts → Automation → New Automation → Message.")
                        shortcutStep(2, "Sender: choose your person. Pick “Run Immediately”.")
                        shortcutStep(3, "Add the action “Add to luvu” and set Message to the Shortcut Input (Message content).")
                        shortcutStep(4, "When they text a time or plan, you’ll get an “Add to us?” notification. One tap adds it for both of you.")

                        Button {
                            if let url = URL(string: "shortcuts://") {
                                UIApplication.shared.open(url)
                            }
                        } label: {
                            LuvuSecondaryButtonLabel(title: "Open Shortcuts", icon: "arrow.up.right")
                        }
                        .buttonStyle(.luvuPress)
                    }
                    .transition(LuvuMotion.reveal)
                }
            }
        }
    }

    private func shortcutStep(_ number: Int, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text("\(number)")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 22, height: 22)
                .background(LuvuTheme.dustyRose, in: Circle())
            Text(text)
                .font(.system(size: 13.5))
                .foregroundStyle(LuvuTheme.cocoa)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var privacyCard: some View {
        LuvuCard {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Privacy & intelligence")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(LuvuTheme.cocoa)

                        Text("You control what luvu keeps and suggests.")
                            .font(.system(size: 12.5))
                            .foregroundStyle(LuvuTheme.textSecondary)
                    }

                    Spacer()

                    if savingSettings {
                        ProgressView()
                            .controlSize(.small)
                            .tint(LuvuTheme.cocoa)
                    }
                }

                settingToggle(
                    "Keep original capture text",
                    detail: "Off by default. luvu can still keep the structured item you approve.",
                    isOn: $retainSourceText
                )

                Divider().overlay(LuvuTheme.oat)

                settingToggle(
                    "Little moment prompts",
                    detail: "Occasional gentle prompts to save something worth remembering.",
                    isOn: $littleMoments
                )

                Divider().overlay(LuvuTheme.oat)

                settingToggle(
                    "Weekly shared preview",
                    detail: "A lightweight look at what’s coming up for the two of you.",
                    isOn: $weeklyPreview
                )
            }
        }
        .onChange(of: retainSourceText) { _, _ in persistSettings() }
        .onChange(of: littleMoments) { _, _ in persistSettings() }
        .onChange(of: weeklyPreview) { _, _ in persistSettings() }
    }

    private func settingToggle(
        _ title: String,
        detail: String,
        isOn: Binding<Bool>
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Toggle(title, isOn: isOn)
                .font(.system(size: 15, weight: .semibold))
                .tint(LuvuTheme.sage)

            Text(detail)
                .font(.system(size: 12))
                .foregroundStyle(LuvuTheme.textSecondary)
                .padding(.trailing, 42)
        }
    }

    private var dataCard: some View {
        LuvuCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Your data")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(LuvuTheme.cocoa)

                Button {
                    Task { await export() }
                } label: {
                    LuvuSecondaryButtonLabel(
                        title: "Export shared data",
                        icon: "square.and.arrow.up"
                    )
                }
                .buttonStyle(.luvuPress)

                if let exportURL {
                    ShareLink(item: exportURL) {
                        LuvuSecondaryButtonLabel(
                            title: "Share latest export",
                            icon: "square.and.arrow.up"
                        )
                    }
                    .buttonStyle(.luvuPress)
                }
            }
        }
    }

    private var accountCard: some View {
        LuvuCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Account")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(LuvuTheme.cocoa)

                Button("Sign out") {
                    Task { await session.signOut() }
                }
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(LuvuTheme.cocoa)
                .frame(maxWidth: .infinity, alignment: .leading)
                .frame(minHeight: 44)

                Divider().overlay(LuvuTheme.oat)

                Button("Leave this luvu", role: .destructive) {
                    leaving = true
                }
                .font(.system(size: 15, weight: .semibold))
                .frame(maxWidth: .infinity, alignment: .leading)
                .frame(minHeight: 44)

                Button("Delete my account", role: .destructive) {
                    deleting = true
                }
                .font(.system(size: 15, weight: .semibold))
                .frame(maxWidth: .infinity, alignment: .leading)
                .frame(minHeight: 44)
            }
        }
    }

    private func loadSettings() async {
        guard let householdID = session.householdID else { return }

        do {
            if let settings = try await settingsService.load(householdID: householdID) {
                retainSourceText = settings.retainAISourceText
                littleMoments = settings.littleMomentPrompts
                weeklyPreview = settings.weeklyPreview
            }
            hasLoadedSettings = true
        } catch {
            hasLoadedSettings = true
            session.errorMessage = "Couldn’t load your luvu settings. \(error.localizedDescription)"
        }
    }

    private func persistSettings() {
        guard hasLoadedSettings, let householdID = session.householdID else { return }

        savingSettings = true

        Task {
            do {
                try await settingsService.save(
                    householdID: householdID,
                    retainAISourceText: retainSourceText,
                    littleMomentPrompts: littleMoments,
                    weeklyPreview: weeklyPreview
                )
            } catch {
                session.errorMessage = "Couldn’t save that setting. \(error.localizedDescription)"
            }

            savingSettings = false
        }
    }

    private func export() async {
        guard let householdID = session.householdID else { return }

        do {
            exportURL = try await DataExporter.makeExport(householdID: householdID)
        } catch {
            session.errorMessage = "Couldn’t create your export. \(error.localizedDescription)"
        }
    }
}

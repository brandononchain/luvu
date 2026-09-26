import SwiftUI
import LuvuCore

struct MoreView: View {
    @EnvironmentObject private var session: SessionStore
    @State private var exportURL: URL?
    @State private var retainSourceText = false
    @State private var littleMoments = true
    @State private var weeklyPreview = true
    @State private var deleting = false

    var body: some View {
        NavigationStack {
            List {
                Section("Next") {
                    NavigationLink {
                        SuggestionsView()
                    } label: {
                        Label("Suggestions", systemImage: "wand.and.stars")
                    }
                }

                Section("Privacy") {
                    Toggle("Retain original AI capture text", isOn: $retainSourceText)
                    Toggle("Little moment prompts", isOn: $littleMoments)
                    Toggle("Weekly shared preview", isOn: $weeklyPreview)

                    Text("AI capture text is not retained by default. Shared memories can show why luvu knows something.")
                        .font(.caption)
                        .foregroundStyle(LuvuTheme.textSecondary)
                }

                Section("Your data") {
                    Button {
                        Task { await export() }
                    } label: {
                        Label("Export shared data", systemImage: "square.and.arrow.up")
                    }

                    if let exportURL {
                        ShareLink(item: exportURL) {
                            Text("Share latest export")
                        }
                    }

                    Button("Leave this luvu", role: .destructive) {
                        Task { await session.leaveHousehold() }
                    }
                }

                Section {
                    Button("Delete my account", role: .destructive) {
                        deleting = true
                    }
                    .confirmationDialog(
                        "Delete your luvu account?",
                        isPresented: $deleting,
                        titleVisibility: .visible
                    ) {
                        Button("Delete account", role: .destructive) {
                            Task { await session.deleteAccount() }
                        }
                    } message: {
                        Text("This is permanent. Shared data owned by the household may remain available to the paired member.")
                    }
                }

                Section {
                    Button("Sign out") { Task { await session.signOut() } }
                }
            }
            .scrollContentBackground(.hidden)
            .background(LuvuTheme.ivory)
            .navigationTitle("More")
        }
    }

    private func export() async {
        guard let householdID = session.householdID else { return }
        exportURL = try? await DataExporter.makeExport(householdID: householdID)
    }
}

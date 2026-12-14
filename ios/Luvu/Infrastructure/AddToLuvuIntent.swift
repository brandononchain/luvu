import AppIntents
import Foundation
import LuvuCore

/// "Add to luvu" — for Shortcuts. Pair it with a Messages automation
/// ("When I get a message from <partner>") to have luvu read incoming
/// messages and offer to add plans, without anything saved until you tap.
struct AddToLuvuIntent: AppIntent {
    static var title: LocalizedStringResource { "Add to luvu" }

    static var description: IntentDescription {
        IntentDescription(
            "Reads a message and offers to add any plans, times, or to-dos to your shared luvu. Nothing is saved until you tap Add to us."
        )
    }

    static var openAppWhenRun: Bool { false }

    @Parameter(title: "Message")
    var text: String

    static var parameterSummary: some ParameterSummary {
        Summary("Add \(\.$text) to luvu")
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let (householdID, _) = try CaptureService.connectedHousehold()
        let proposals = try await CaptureService.propose(from: text, householdID: householdID)

        guard !proposals.isEmpty else {
            return .result(dialog: IntentDialog(stringLiteral: "Nothing to add from that message."))
        }

        for proposal in proposals {
            try await ProposalNotifications.post(proposal)
        }

        let names = proposals.compactMap { $0.title.value }.joined(separator: ", ")
        let message = "luvu found: \(names). Tap the notification to add it to us."
        return .result(dialog: IntentDialog(stringLiteral: message))
    }
}

struct LuvuShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: AddToLuvuIntent(),
            phrases: [
                "Add to \(.applicationName)",
                "Save this in \(.applicationName)"
            ],
            shortTitle: "Add to luvu",
            systemImageName: "heart.text.square"
        )
    }
}

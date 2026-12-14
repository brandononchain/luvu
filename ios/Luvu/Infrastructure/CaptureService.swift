import Foundation
import Supabase
import LuvuCore

/// One path for turning text into proposals and confirmed proposals into
/// shared items. Used by the app, the Add to luvu shortcut, and
/// notification actions, so they all behave the same.
@MainActor
enum CaptureService {
    enum CaptureError: LocalizedError {
        case notConnected
        case incompleteProposal

        var errorDescription: String? {
            switch self {
            case .notConnected:
                "Open luvu and pair with your person first."
            case .incompleteProposal:
                "luvu needs a little more detail to add that."
            }
        }
    }

    private static var supabase: SupabaseClient { SupabaseProvider.client }

    /// Household for the signed-in person, as shared with the Messages extension.
    static func connectedHousehold() throws -> (householdID: UUID, userID: UUID) {
        guard
            let userID = supabase.auth.currentUser?.id,
            let snapshot = try? SharedSessionBridge.read(),
            snapshot.userID == userID
        else { throw CaptureError.notConnected }

        return (snapshot.householdID, userID)
    }

    static func propose(from text: String, householdID: UUID) async throws -> [SharedItemProposal] {
        let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return [] }

        let response: ExtractionResponse = try await supabase.functions.invoke(
            "extract-shared-items",
            options: FunctionInvokeOptions(
                body: ExtractionRequest(
                    householdID: householdID,
                    sourceText: clean,
                    timeZone: TimeZone.current.identifier
                )
            )
        )

        return response.proposals.filter { $0.kind.value != nil && $0.title.value != nil }
    }

    static func create(
        _ proposal: SharedItemProposal,
        householdID: UUID,
        userID: UUID
    ) async throws -> SharedItem {
        guard
            let kind = proposal.kind.value,
            let title = proposal.title.value
        else { throw CaptureError.incompleteProposal }

        let item = SharedItem(
            householdID: householdID,
            kind: kind,
            title: title,
            assignee: proposal.assignee.value ?? .unassigned,
            dueAt: proposal.dueAt.value,
            startsAt: proposal.startsAt.value,
            locationName: proposal.locationName.value,
            createdBy: userID
        )

        let partnerID = try await partnerUserID(householdID: householdID, userID: userID)

        let created: SharedItemRecord = try await supabase
            .from("shared_items")
            .insert(
                SharedItemWriteRecord(
                    item: item,
                    currentUserID: userID,
                    partnerUserID: partnerID
                )
            )
            .select()
            .single()
            .execute()
            .value

        let memoryEngine = MemoryEngineService()

        if kind == .plan {
            let plan = Plan(
                householdID: householdID,
                title: title,
                notes: proposal.sourceText,
                startsAt: proposal.startsAt.value ?? proposal.dueAt.value,
                locationName: proposal.locationName.value,
                createdBy: userID
            )

            try await supabase.from("plans").insert(plan).execute()
            try? await memoryEngine.indexPlan(plan)

            try await supabase
                .from("shared_items")
                .update(CapturePlanLinkPatch(planID: plan.id))
                .eq("id", value: created.id.uuidString)
                .execute()
        }

        if kind == .remember {
            let memory = SharedMemory(
                householdID: householdID,
                kind: .fact,
                key: title,
                value: proposal.sourceText,
                visibility: .shared,
                sourceLabel: "Captured and confirmed in luvu",
                confidence: proposal.title.confidence,
                createdBy: userID
            )

            let saved: SharedMemory = try await supabase
                .from("shared_memories")
                .insert(memory)
                .select()
                .single()
                .execute()
                .value

            try? await memoryEngine.indexExplicitMemory(saved)
        }

        return created.domain(currentUserID: userID)
    }

    /// Current household items (for background calendar refreshes).
    static func fetchItems(householdID: UUID, userID: UUID) async throws -> [SharedItem] {
        let rows: [SharedItemRecord] = try await supabase
            .from("shared_items")
            .select()
            .eq("household_id", value: householdID.uuidString)
            .execute()
            .value

        return rows.map { $0.domain(currentUserID: userID) }
    }

    private static func partnerUserID(householdID: UUID, userID: UUID) async throws -> UUID? {
        let members: [CaptureMemberRow] = try await supabase
            .from("household_members")
            .select("user_id")
            .eq("household_id", value: householdID.uuidString)
            .execute()
            .value

        return members.first { $0.userID != userID }?.userID
    }
}

private struct CapturePlanLinkPatch: Encodable {
    let planID: UUID
    enum CodingKeys: String, CodingKey { case planID = "plan_id" }
}

private struct CaptureMemberRow: Decodable {
    let userID: UUID
    enum CodingKeys: String, CodingKey { case userID = "user_id" }
}

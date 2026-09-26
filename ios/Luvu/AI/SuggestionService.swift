import Foundation
import Supabase
import LuvuCore

struct SuggestionRequest: Encodable {
    let householdID: UUID
    let timeZone: String
}

struct SuggestionResponse: Decodable {
    let suggestions: [LuvuSuggestion]
}

actor SuggestionService {
    private let supabase = SupabaseProvider.client

    func load(householdID: UUID) async throws -> [LuvuSuggestion] {
        let response: SuggestionResponse = try await supabase.functions.invoke(
            "shared-life-suggestions",
            options: FunctionInvokeOptions(
                body: SuggestionRequest(
                    householdID: householdID,
                    timeZone: TimeZone.current.identifier
                )
            )
        )
        return response.suggestions
    }

    func feedback(
        householdID: UUID,
        kind: SuggestionKind,
        fingerprint: String,
        accepted: Bool,
        memoryDocumentIDs: [UUID]
    ) async throws {
        guard let userID = supabase.auth.currentUser?.id else { return }

        try await supabase
            .from("suggestion_feedback")
            .upsert(
                SuggestionFeedbackRecord(
                    householdID: householdID,
                    userID: userID,
                    suggestionKind: kind.rawValue,
                    suggestionFingerprint: fingerprint,
                    status: accepted ? "accepted" : "dismissed",
                    memoryDocumentIDs: memoryDocumentIDs
                ),
                onConflict: "user_id,suggestion_fingerprint"
            )
            .execute()

        if !memoryDocumentIDs.isEmpty {
            _ = try await supabase
                .rpc(
                    "apply_memory_feedback_batch",
                    params: MemoryFeedbackParams(
                        targetMemories: memoryDocumentIDs,
                        useful: accepted
                    )
                )
                .execute()
        }
    }
}

private struct SuggestionFeedbackRecord: Encodable {
    let householdID: UUID
    let userID: UUID
    let suggestionKind: String
    let suggestionFingerprint: String
    let status: String
    let memoryDocumentIDs: [UUID]

    enum CodingKeys: String, CodingKey {
        case householdID = "household_id"
        case userID = "user_id"
        case suggestionKind = "suggestion_kind"
        case suggestionFingerprint = "suggestion_fingerprint"
        case status
        case memoryDocumentIDs = "memory_document_ids"
    }
}

private struct MemoryFeedbackParams: Encodable {
    let targetMemories: [UUID]
    let useful: Bool

    enum CodingKeys: String, CodingKey {
        case targetMemories = "target_memories"
        case useful
    }
}

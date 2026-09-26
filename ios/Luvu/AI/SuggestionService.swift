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
        accepted: Bool
    ) async throws {
        guard let userID = supabase.auth.currentUser?.id else { return }

        try await supabase.from("suggestion_feedback").upsert(
            SuggestionFeedbackRecord(
                householdID: householdID,
                userID: userID,
                suggestionKind: kind.rawValue,
                suggestionFingerprint: fingerprint,
                status: accepted ? "accepted" : "dismissed"
            ),
            onConflict: "user_id,suggestion_fingerprint"
        ).execute()
    }
}

private struct SuggestionFeedbackRecord: Encodable {
    let householdID: UUID
    let userID: UUID
    let suggestionKind: String
    let suggestionFingerprint: String
    let status: String

    enum CodingKeys: String, CodingKey {
        case householdID = "household_id"
        case userID = "user_id"
        case suggestionKind = "suggestion_kind"
        case suggestionFingerprint = "suggestion_fingerprint"
        case status
    }
}

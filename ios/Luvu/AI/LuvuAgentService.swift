import Foundation
import Supabase
import LuvuCore

private struct LuvuAgentRequest: Encodable {
    let householdID: UUID
    let message: String
    let timeZone: String
    let threadID: UUID?
}

actor LuvuAgentService {
    private let supabase = SupabaseProvider.client

    func send(
        householdID: UUID,
        message: String,
        threadID: UUID? = nil
    ) async throws -> LuvuAgentTurn {
        let clean = message.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !clean.isEmpty else {
            throw AgentError.emptyMessage
        }

        return try await supabase.functions.invoke(
            "luvu-agent",
            options: FunctionInvokeOptions(
                body: LuvuAgentRequest(
                    householdID: householdID,
                    message: clean,
                    timeZone: TimeZone.current.identifier,
                    threadID: threadID
                )
            )
        )
    }

    enum AgentError: LocalizedError {
        case emptyMessage

        var errorDescription: String? {
            switch self {
            case .emptyMessage:
                return "Tell luvu what you're figuring out."
            }
        }
    }
}

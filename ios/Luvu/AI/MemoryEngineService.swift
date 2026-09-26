import Foundation
import Supabase
import LuvuCore

struct MemoryIndexRequest: Encodable {
    let householdID: UUID
    let sourceType: String
    let sourceID: UUID
    let title: String?
    let content: String
    let visibility: MemoryVisibility
    let confidence: Double
    let importance: Double
    let metadata: [String: String]
}

struct MemoryDistillRequest: Encodable {
    let householdID: UUID
    let sourceType: String
    let sourceID: UUID
    let sourceText: String
}

private struct ResolveMemoryCandidateRequest: Encodable {
    let candidateID: UUID
    let accept: Bool
}

private struct ResolveMemoryCandidateResponse: Decodable {
    let accepted: Bool
}

actor MemoryEngineService {
    private let supabase = SupabaseProvider.client

    func indexExplicitMemory(_ memory: SharedMemory) async throws {
        let _: MemoryIndexResponse = try await supabase.functions.invoke(
            "memory-index",
            options: FunctionInvokeOptions(
                body: MemoryIndexRequest(
                    householdID: memory.householdID,
                    sourceType: "explicit_memory",
                    sourceID: memory.id,
                    title: memory.key,
                    content: "\(memory.key): \(memory.value)",
                    visibility: memory.visibility,
                    confidence: memory.confidence,
                    importance: 0.75,
                    metadata: [
                        "memory_kind": memory.kind.rawValue,
                        "provenance": memory.sourceLabel ?? "explicit"
                    ]
                )
            )
        )
    }

    func indexPlan(_ plan: Plan) async throws {
        let components = [
            plan.title,
            plan.notes,
            plan.locationName
        ]
        .compactMap { $0 }
        .filter { !$0.isEmpty }

        guard !components.isEmpty else { return }

        let _: MemoryIndexResponse = try await supabase.functions.invoke(
            "memory-index",
            options: FunctionInvokeOptions(
                body: MemoryIndexRequest(
                    householdID: plan.householdID,
                    sourceType: "plan",
                    sourceID: plan.id,
                    title: plan.title,
                    content: components.joined(separator: ". "),
                    visibility: .shared,
                    confidence: 1,
                    importance: 0.62,
                    metadata: [
                        "status": plan.status.rawValue
                    ]
                )
            )
        )
    }

    func indexMoment(_ moment: Moment) async throws {
        let components = [
            moment.title,
            moment.body
        ]
        .compactMap { $0 }
        .filter { !$0.isEmpty }

        guard !components.isEmpty else { return }

        let _: MemoryIndexResponse = try await supabase.functions.invoke(
            "memory-index",
            options: FunctionInvokeOptions(
                body: MemoryIndexRequest(
                    householdID: moment.householdID,
                    sourceType: "moment",
                    sourceID: moment.id,
                    title: moment.title,
                    content: components.joined(separator: ". "),
                    visibility: .shared,
                    confidence: 1,
                    importance: moment.kind == .milestone ? 0.72 : 0.48,
                    metadata: [
                        "moment_kind": moment.kind.rawValue
                    ]
                )
            )
        )
    }

    func distill(
        householdID: UUID,
        sourceType: String,
        sourceID: UUID,
        sourceText: String
    ) async throws -> [MemoryCandidate] {
        let response: MemoryCandidateResponse = try await supabase.functions.invoke(
            "memory-distill",
            options: FunctionInvokeOptions(
                body: MemoryDistillRequest(
                    householdID: householdID,
                    sourceType: sourceType,
                    sourceID: sourceID,
                    sourceText: sourceText
                )
            )
        )
        return response.candidates
    }

    func pendingCandidates(
        householdID: UUID
    ) async throws -> [MemoryCandidate] {
        try await supabase
            .from("memory_candidates")
            .select()
            .eq("household_id", value: householdID.uuidString)
            .eq("status", value: "pending")
            .order("created_at", ascending: false)
            .execute()
            .value
    }

    func resolve(
        candidateID: UUID,
        accept: Bool
    ) async throws {
        let _: ResolveMemoryCandidateResponse = try await supabase.functions.invoke(
            "resolve-memory-candidate",
            options: FunctionInvokeOptions(
                body: ResolveMemoryCandidateRequest(
                    candidateID: candidateID,
                    accept: accept
                )
            )
        )
    }

    func deleteSemanticMemory(
        sourceID: UUID,
        sourceType: String = "explicit_memory"
    ) async throws {
        try await supabase
            .from("memory_documents")
            .delete()
            .eq("source_type", value: sourceType)
            .eq("source_id", value: sourceID.uuidString)
            .execute()
    }
}

private struct MemoryIndexResponse: Decodable {
    let indexed: Bool
    let memoryDocumentID: UUID
}

private struct MemoryCandidateResponse: Decodable {
    let candidates: [MemoryCandidate]
}

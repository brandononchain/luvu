import Foundation
import Supabase

struct LuvuExport: Codable {
    let exportedAt: Date
    let householdID: UUID
    let sharedItems: [SharedItemRecord]
    let plans: [PlanExportRecord]
    let memories: [MemoryExportRecord]
    let moments: [MomentExportRecord]
}

enum DataExporter {
    static func makeExport(householdID: UUID) async throws -> URL {
        let supabase = SupabaseProvider.client

        async let items: [SharedItemRecord] = supabase
            .from("shared_items").select()
            .eq("household_id", value: householdID.uuidString)
            .execute().value

        async let plans: [PlanExportRecord] = supabase
            .from("plans").select()
            .eq("household_id", value: householdID.uuidString)
            .execute().value

        async let memories: [MemoryExportRecord] = supabase
            .from("shared_memories").select()
            .eq("household_id", value: householdID.uuidString)
            .execute().value

        async let moments: [MomentExportRecord] = supabase
            .from("moments").select()
            .eq("household_id", value: householdID.uuidString)
            .execute().value

        let export = try await LuvuExport(
            exportedAt: .now,
            householdID: householdID,
            sharedItems: items,
            plans: plans,
            memories: memories,
            moments: moments
        )

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("luvu-export-\(householdID.uuidString.prefix(8)).json")
        try encoder.encode(export).write(to: url, options: [.atomic])
        return url
    }
}

struct PlanExportRecord: Codable { let id: UUID; let title: String }
struct MemoryExportRecord: Codable { let id: UUID; let key: String; let value: String }
struct MomentExportRecord: Codable { let id: UUID; let title: String?; let body: String? }

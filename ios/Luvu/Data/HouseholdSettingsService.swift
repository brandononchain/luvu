import Foundation
import Supabase

struct HouseholdSettingsRecord: Codable, Sendable {
    let householdID: UUID
    var retainAISourceText: Bool
    var littleMomentPrompts: Bool
    var weeklyPreview: Bool
    let updatedBy: UUID?
    var updatedAt: Date?

    enum CodingKeys: String, CodingKey {
        case householdID = "household_id"
        case retainAISourceText = "retain_ai_source_text"
        case littleMomentPrompts = "little_moment_prompts"
        case weeklyPreview = "weekly_preview"
        case updatedBy = "updated_by"
        case updatedAt = "updated_at"
    }
}

actor HouseholdSettingsService {
    private let supabase = SupabaseProvider.client

    func load(householdID: UUID) async throws -> HouseholdSettingsRecord? {
        let rows: [HouseholdSettingsRecord] = try await supabase
            .from("household_settings")
            .select()
            .eq("household_id", value: householdID.uuidString)
            .limit(1)
            .execute()
            .value
        return rows.first
    }

    func save(
        householdID: UUID,
        retainAISourceText: Bool,
        littleMomentPrompts: Bool,
        weeklyPreview: Bool
    ) async throws {
        guard let userID = supabase.auth.currentUser?.id else { return }

        let record = HouseholdSettingsRecord(
            householdID: householdID,
            retainAISourceText: retainAISourceText,
            littleMomentPrompts: littleMomentPrompts,
            weeklyPreview: weeklyPreview,
            updatedBy: userID,
            updatedAt: nil
        )

        try await supabase
            .from("household_settings")
            .upsert(record, onConflict: "household_id")
            .execute()
    }
}

import Foundation
import Supabase
import LuvuCore

actor SharedLifeRepository {
    private let supabase = SupabaseProvider.client

    func plans(householdID: UUID) async throws -> [Plan] {
        try await supabase
            .from("plans")
            .select()
            .eq("household_id", value: householdID.uuidString)
            .order("updated_at", ascending: false)
            .execute()
            .value
    }

    func planItems(planID: UUID) async throws -> [PlanItemRecord] {
        try await supabase
            .from("plan_items")
            .select()
            .eq("plan_id", value: planID.uuidString)
            .order("sort_order")
            .execute()
            .value
    }

    func memories(householdID: UUID) async throws -> [SharedMemory] {
        try await supabase
            .from("shared_memories")
            .select()
            .eq("household_id", value: householdID.uuidString)
            .order("updated_at", ascending: false)
            .execute()
            .value
    }

    func moments(householdID: UUID) async throws -> [Moment] {
        try await supabase
            .from("moments")
            .select()
            .eq("household_id", value: householdID.uuidString)
            .order("happened_at", ascending: false)
            .execute()
            .value
    }

    func createMemory(_ memory: SharedMemory) async throws {
        try await supabase.from("shared_memories").insert(memory).execute()
    }

    func createMoment(_ moment: Moment) async throws {
        try await supabase.from("moments").insert(moment).execute()
    }

    func uploadMomentPhoto(
        householdID: UUID,
        data: Data
    ) async throws -> String {
        let path = "\(householdID.uuidString)/\(UUID().uuidString).jpg"
        try await supabase.storage
            .from("moments")
            .upload(
                path,
                data: data,
                options: FileOptions(contentType: "image/jpeg")
            )
        return path
    }

    func createPlan(_ plan: Plan) async throws -> Plan {
        try await supabase
            .from("plans")
            .insert(plan)
            .select()
            .single()
            .execute()
            .value
    }
}

struct PlanItemRecord: Codable, Identifiable, Sendable {
    let id: UUID
    let planID: UUID
    let householdID: UUID
    let title: String
    let completedAt: Date?
    let dueAt: Date?
    let sortOrder: Int

    enum CodingKeys: String, CodingKey {
        case id
        case planID = "plan_id"
        case householdID = "household_id"
        case title
        case completedAt = "completed_at"
        case dueAt = "due_at"
        case sortOrder = "sort_order"
    }
}

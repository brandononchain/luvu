import Foundation
import Supabase
import LuvuCore

actor SharedLifeRepository {
    private let supabase = SupabaseProvider.client
    private let memoryEngine = MemoryEngineService()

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

    func addPlanItem(
        planID: UUID,
        householdID: UUID,
        title: String,
        createdBy: UUID,
        sortOrder: Int
    ) async throws -> PlanItemRecord {
        try await supabase
            .from("plan_items")
            .insert(
                CreatePlanItemRecord(
                    planID: planID,
                    householdID: householdID,
                    title: title,
                    assigneeType: "unassigned",
                    sortOrder: sortOrder,
                    createdBy: createdBy
                )
            )
            .select()
            .single()
            .execute()
            .value
    }

    func completePlanItem(id: UUID, completed: Bool) async throws {
        try await supabase
            .from("plan_items")
            .update(
                PlanItemCompletionPatch(
                    completedAt: completed ? .now : nil
                )
            )
            .eq("id", value: id.uuidString)
            .execute()
    }

    func updatePlanTiming(
        planID: UUID,
        preparationMinutes: Int,
        travelMinutes: Int,
        targetArrivalAt: Date?,
        calendarEventID: String? = nil
    ) async throws {
        let normalizedPreparation = max(0, preparationMinutes)
        let normalizedTravel = max(0, travelMinutes)

        try await supabase
            .from("plans")
            .update(
                PlanTimingPatch(
                    preparationMinutes: normalizedPreparation,
                    travelMinutes: normalizedTravel,
                    targetArrivalAt: targetArrivalAt,
                    calendarEventID: calendarEventID
                )
            )
            .eq("id", value: planID.uuidString)
            .execute()

        // Keep the live iMessage bubble timing state in sync with
        // the canonical Plan so the transcript can surface leave-by.
        try await supabase
            .from("shared_items")
            .update(
                LiveBubbleTimingPatch(
                    preparationMinutes: normalizedPreparation,
                    travelMinutes: normalizedTravel,
                    targetArrivalAt: targetArrivalAt
                )
            )
            .eq("plan_id", value: planID.uuidString)
            .execute()

        if let plan: Plan = try? await supabase
            .from("plans")
            .select()
            .eq("id", value: planID.uuidString)
            .single()
            .execute()
            .value {
            try? await memoryEngine.indexPlan(plan)
        }
    }

    func memories(householdID: UUID) async throws -> [SharedMemory] {
        try await supabase
            .from("shared_memories")
            .select()
            .eq("household_id", value: householdID.uuidString)
            .eq("state", value: "active")
            .order("updated_at", ascending: false)
            .execute()
            .value
    }

    func createMemory(_ memory: SharedMemory) async throws {
        let saved: SharedMemory = try await supabase
            .from("shared_memories")
            .insert(memory)
            .select()
            .single()
            .execute()
            .value

        try? await memoryEngine.indexExplicitMemory(saved)
    }

    func updateMemory(
        id: UUID,
        key: String,
        value: String,
        visibility: MemoryVisibility
    ) async throws {
        let updated: SharedMemory = try await supabase
            .from("shared_memories")
            .update(
                MemoryPatch(
                    key: key,
                    value: value,
                    visibility: visibility
                )
            )
            .eq("id", value: id.uuidString)
            .select()
            .single()
            .execute()
            .value

        try? await memoryEngine.indexExplicitMemory(updated)
    }

    func deleteMemory(id: UUID) async throws {
        try? await memoryEngine.deleteSemanticMemory(sourceID: id)

        try await supabase
            .from("shared_memories")
            .delete()
            .eq("id", value: id.uuidString)
            .execute()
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

    func createMoment(_ moment: Moment) async throws {
        let saved: Moment = try await supabase
            .from("moments")
            .insert(moment)
            .select()
            .single()
            .execute()
            .value

        try? await memoryEngine.indexMoment(saved)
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

    func signedMomentURL(path: String) async throws -> URL {
        try await supabase.storage
            .from("moments")
            .createSignedURL(path: path, expiresIn: 60 * 30)
    }

    func createPlan(_ plan: Plan) async throws -> Plan {
        let saved: Plan = try await supabase
            .from("plans")
            .insert(plan)
            .select()
            .single()
            .execute()
            .value

        try? await memoryEngine.indexPlan(saved)
        return saved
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

private struct CreatePlanItemRecord: Encodable {
    let planID: UUID
    let householdID: UUID
    let title: String
    let assigneeType: String
    let sortOrder: Int
    let createdBy: UUID

    enum CodingKeys: String, CodingKey {
        case planID = "plan_id"
        case householdID = "household_id"
        case title
        case assigneeType = "assignee_type"
        case sortOrder = "sort_order"
        case createdBy = "created_by"
    }
}

private struct PlanItemCompletionPatch: Encodable {
    let completedAt: Date?

    enum CodingKeys: String, CodingKey {
        case completedAt = "completed_at"
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        if let completedAt {
            try container.encode(completedAt, forKey: .completedAt)
        } else {
            try container.encodeNil(forKey: .completedAt)
        }
    }
}

private struct PlanTimingPatch: Encodable {
    let preparationMinutes: Int
    let travelMinutes: Int
    let targetArrivalAt: Date?
    let calendarEventID: String?

    enum CodingKeys: String, CodingKey {
        case preparationMinutes = "preparation_minutes"
        case travelMinutes = "travel_minutes"
        case targetArrivalAt = "target_arrival_at"
        case calendarEventID = "calendar_event_id"
    }
}

private struct LiveBubbleTimingPatch: Encodable {
    let preparationMinutes: Int
    let travelMinutes: Int
    let targetArrivalAt: Date?

    enum CodingKeys: String, CodingKey {
        case preparationMinutes = "preparation_minutes"
        case travelMinutes = "travel_minutes"
        case targetArrivalAt = "target_arrival_at"
    }
}

private struct MemoryPatch: Encodable {
    let key: String
    let value: String
    let visibility: MemoryVisibility
}

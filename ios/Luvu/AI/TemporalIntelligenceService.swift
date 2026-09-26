import Foundation
import Supabase
import LuvuCore

private struct OutcomeObservationRequest: Encodable {
    let householdID: UUID
    let sourceType: String
    let sourceID: UUID
    let label: String
    let scheduledAt: Date?
    let observedAt: Date
    let preparationMinutes: Int?
    let travelMinutes: Int?
    let timeZone: String
}

private struct OutcomeObservationResponse: Decodable {
    let observed: Bool
}

actor TemporalIntelligenceService {
    private let supabase = SupabaseProvider.client

    func observe(
        item: SharedItem,
        observedAt: Date = .now
    ) async {
        let scheduled = item.startsAt ?? item.dueAt

        do {
            let _: OutcomeObservationResponse = try await supabase.functions.invoke(
                "observe-outcome",
                options: FunctionInvokeOptions(
                    body: OutcomeObservationRequest(
                        householdID: item.householdID,
                        sourceType: "shared_item",
                        sourceID: item.id,
                        label: item.title,
                        scheduledAt: scheduled,
                        observedAt: observedAt,
                        preparationMinutes: nil,
                        travelMinutes: nil,
                        timeZone: TimeZone.current.identifier
                    )
                )
            )
        } catch {
            #if DEBUG
            print("luvu temporal observation skipped: \(error.localizedDescription)")
            #endif
        }
    }

    func observe(
        plan: Plan,
        observedAt: Date = .now
    ) async {
        do {
            let _: OutcomeObservationResponse = try await supabase.functions.invoke(
                "observe-outcome",
                options: FunctionInvokeOptions(
                    body: OutcomeObservationRequest(
                        householdID: plan.householdID,
                        sourceType: "plan",
                        sourceID: plan.id,
                        label: plan.title,
                        scheduledAt: plan.startsAt,
                        observedAt: observedAt,
                        preparationMinutes: plan.preparationMinutes,
                        travelMinutes: plan.travelMinutes,
                        timeZone: TimeZone.current.identifier
                    )
                )
            )
        } catch {
            #if DEBUG
            print("luvu temporal observation skipped: \(error.localizedDescription)")
            #endif
        }
    }
}

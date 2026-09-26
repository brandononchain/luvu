import Foundation

/// M2 realtime boundary.
///
/// The first production implementation will bind Supabase Realtime change events
/// to this interface. Keeping the event boundary separate prevents the view
/// layer from depending on a websocket vendor API.
protocol HouseholdRealtime: Sendable {
    func events(householdID: UUID) async throws -> AsyncThrowingStream<HouseholdEvent, Error>
}

enum HouseholdEvent: Sendable {
    case sharedItemsChanged
    case membersChanged
}

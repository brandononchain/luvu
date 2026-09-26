import EventKit
import Foundation
import LuvuCore

actor CalendarService {
    private let store = EKEventStore()

    func requestAccess() async throws -> Bool {
        if #available(iOS 17.0, *) {
            return try await store.requestFullAccessToEvents()
        }
        return false
    }

    func add(
        title: String,
        timing: TimeIntelligence,
        location: String?
    ) async throws -> String {
        let granted = try await requestAccess()
        guard granted else { throw CalendarError.denied }

        let event = EKEvent(eventStore: store)
        event.title = title
        event.startDate = timing.eventStart
        event.endDate = timing.eventStart.addingTimeInterval(60 * 60)
        event.location = location
        event.calendar = store.defaultCalendarForNewEvents
        try store.save(event, span: .thisEvent)
        return event.eventIdentifier
    }

    enum CalendarError: LocalizedError {
        case denied
        var errorDescription: String? { "Calendar access is required for this action." }
    }
}

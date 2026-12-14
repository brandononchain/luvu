import EventKit
import UIKit
import LuvuCore

/// Keeps a "luvu" calendar on this iPhone in step with every shared item
/// that has a time. Both partners' phones run this, so a plan either of
/// you adds lands on both calendars, with calendar alerts as reminders
/// (they fire even when luvu isn't running).
@MainActor
final class CalendarSync {
    static let shared = CalendarSync()

    static let enabledKey = "luvu.calendarSync.enabled"
    private let calendarIDKey = "luvu.calendarSync.calendarID"
    private let eventMapKey = "luvu.calendarSync.eventMap"

    private let store = EKEventStore()
    private let defaults = UserDefaults.standard

    var isEnabled: Bool {
        get { defaults.object(forKey: Self.enabledKey) as? Bool ?? true }
        set { defaults.set(newValue, forKey: Self.enabledKey) }
    }

    var hasAccess: Bool {
        EKEventStore.authorizationStatus(for: .event) == .fullAccess
    }

    var accessDenied: Bool {
        switch EKEventStore.authorizationStatus(for: .event) {
        case .denied, .restricted, .writeOnly: true
        default: false
        }
    }

    func requestAccessIfNeeded() async -> Bool {
        switch EKEventStore.authorizationStatus(for: .event) {
        case .fullAccess:
            return true
        case .notDetermined:
            return (try? await store.requestFullAccessToEvents()) ?? false
        default:
            return false
        }
    }

    /// - Parameter allowPrompt: ask for calendar access if it hasn't been
    ///   decided yet (foreground only — never from a background wake).
    func sync(_ items: [SharedItem], allowPrompt: Bool) async {
        guard isEnabled else { return }

        let eligible = items.filter(Self.isEligible)

        if !hasAccess {
            guard allowPrompt, !eligible.isEmpty else { return }
            guard await requestAccessIfNeeded() else { return }
        }

        guard let calendar = luvuCalendar() else { return }

        var map = defaults.dictionary(forKey: eventMapKey) as? [String: String] ?? [:]
        let eligibleIDs = Set(eligible.map(\.id.uuidString))

        for (itemID, eventID) in map where !eligibleIDs.contains(itemID) {
            if let event = store.event(withIdentifier: eventID) {
                try? store.remove(event, span: .thisEvent, commit: true)
            }
            map[itemID] = nil
        }

        for item in eligible {
            let key = item.id.uuidString
            let event = map[key].flatMap { store.event(withIdentifier: $0) }
                ?? EKEvent(eventStore: store)

            apply(item, to: event, calendar: calendar)

            do {
                try store.save(event, span: .thisEvent, commit: true)
                if let identifier = event.eventIdentifier {
                    map[key] = identifier
                }
            } catch {
                #if DEBUG
                print("luvu calendar sync failed for \(item.title): \(error)")
                #endif
            }
        }

        defaults.set(map, forKey: eventMapKey)
    }

    /// Removes every event luvu added (when the setting is turned off).
    func removeAll() {
        guard hasAccess else { return }
        let map = defaults.dictionary(forKey: eventMapKey) as? [String: String] ?? [:]
        for eventID in map.values {
            if let event = store.event(withIdentifier: eventID) {
                try? store.remove(event, span: .thisEvent, commit: true)
            }
        }
        defaults.removeObject(forKey: eventMapKey)
    }

    // MARK: - Rules

    static func isEligible(_ item: SharedItem) -> Bool {
        guard item.status == .active || item.status == .proposed else { return false }
        guard item.kind != .remember, item.kind != .ask else { return false }
        guard let date = item.startsAt ?? item.dueAt else { return false }
        return date > Date.now.addingTimeInterval(-6 * 60 * 60)
    }

    private func apply(_ item: SharedItem, to event: EKEvent, calendar: EKCalendar) {
        let start = item.startsAt ?? item.dueAt ?? .now
        let length: TimeInterval = item.startsAt != nil ? 60 * 60 : 30 * 60

        event.calendar = calendar
        event.title = item.title
        event.startDate = start
        event.endDate = start.addingTimeInterval(length)
        event.location = item.locationName
        event.notes = "Shared in luvu"
        event.url = LuvuDeepLink.sharedItem(item.id).url

        event.alarms?.forEach { event.removeAlarm($0) }
        event.addAlarm(EKAlarm(relativeOffset: -60 * 60))
        if item.kind == .plan, start.timeIntervalSinceNow > 24 * 60 * 60 {
            event.addAlarm(EKAlarm(relativeOffset: -24 * 60 * 60))
        }
    }

    private func luvuCalendar() -> EKCalendar? {
        if let id = defaults.string(forKey: calendarIDKey),
           let existing = store.calendar(withIdentifier: id) {
            return existing
        }

        let preferredSources = [
            store.defaultCalendarForNewEvents?.source,
            store.sources.first { $0.sourceType == .calDAV && $0.title.localizedCaseInsensitiveContains("icloud") },
            store.sources.first { $0.sourceType == .local }
        ].compactMap { $0 }

        for source in preferredSources {
            let calendar = EKCalendar(for: .event, eventStore: store)
            calendar.title = "luvu"
            calendar.cgColor = UIColor(red: 0.867, green: 0.655, blue: 0.639, alpha: 1).cgColor
            calendar.source = source

            do {
                try store.saveCalendar(calendar, commit: true)
                defaults.set(calendar.calendarIdentifier, forKey: calendarIDKey)
                return calendar
            } catch {
                continue
            }
        }

        return store.defaultCalendarForNewEvents
    }
}

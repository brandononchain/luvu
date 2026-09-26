import Foundation
import UserNotifications
import LuvuCore

enum NotificationScheduler {
    static func requestAuthorization() async throws -> Bool {
        try await UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .badge, .sound])
    }

    static func scheduleTimeIntelligence(
        id: UUID,
        title: String,
        timing: TimeIntelligence
    ) async throws {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [
            "\(id)-prepare",
            "\(id)-leave"
        ])

        try await add(
            identifier: "\(id)-prepare",
            title: "Get ready for \(title)",
            body: "Starting now keeps your plan calm and on time.",
            date: timing.startGettingReadyBy
        )

        try await add(
            identifier: "\(id)-leave",
            title: "Time to head out",
            body: "Leaving now keeps you on track for \(title).",
            date: timing.leaveBy
        )
    }

    private static func add(
        identifier: String,
        title: String,
        body: String,
        date: Date
    ) async throws {
        guard date > .now else { return }

        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        let components = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute],
            from: date
        )

        let request = UNNotificationRequest(
            identifier: identifier,
            content: content,
            trigger: UNCalendarNotificationTrigger(
                dateMatching: components,
                repeats: false
            )
        )

        try await UNUserNotificationCenter.current().add(request)
    }
}

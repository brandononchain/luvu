import Foundation
import UserNotifications
import LuvuCore

/// "Add to us?" notifications for things luvu found in a message.
/// Nothing is saved until the person taps Add to us (or opens it and confirms).
enum ProposalNotifications {
    static let category = "LUVU_PROPOSAL"
    static let addAction = "LUVU_ADD"
    static let payloadKey = "luvu_proposal"

    static func registerCategories() {
        let add = UNNotificationAction(
            identifier: addAction,
            title: "Add to us",
            options: [.authenticationRequired]
        )
        let proposal = UNNotificationCategory(
            identifier: category,
            actions: [add],
            intentIdentifiers: [],
            options: []
        )
        UNUserNotificationCenter.current().setNotificationCategories([proposal])
    }

    static func post(_ proposal: SharedItemProposal) async throws {
        guard let payload = encode(proposal) else { return }

        let content = UNMutableNotificationContent()
        content.title = "Add to us?"
        content.body = summary(for: proposal)
        content.sound = .default
        content.categoryIdentifier = category
        content.threadIdentifier = "luvu-proposals"
        content.userInfo = [payloadKey: payload]

        try await UNUserNotificationCenter.current().add(
            UNNotificationRequest(
                identifier: "proposal-\(proposal.id.uuidString)",
                content: content,
                trigger: nil
            )
        )
    }

    static func postAdded(_ item: SharedItem) async {
        let content = UNMutableNotificationContent()
        content.title = "Added to us"
        content.body = item.title
        content.sound = .default
        content.threadIdentifier = "luvu-proposals"

        try? await UNUserNotificationCenter.current().add(
            UNNotificationRequest(identifier: "added-\(item.id.uuidString)", content: content, trigger: nil)
        )
    }

    static func summary(for proposal: SharedItemProposal) -> String {
        var parts = [proposal.title.value ?? "Something new"]
        if let date = proposal.startsAt.value ?? proposal.dueAt.value {
            parts.append(date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day().hour().minute()))
        }
        if let place = proposal.locationName.value, !place.isEmpty {
            parts.append(place)
        }
        return parts.joined(separator: " · ")
    }

    static func encode(_ proposal: SharedItemProposal) -> String? {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(proposal) else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func decode(_ payload: String) -> SharedItemProposal? {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try? decoder.decode(SharedItemProposal.self, from: Data(payload.utf8))
    }
}

/// Proposals opened from a notification, waiting for the app to show them.
@MainActor
final class PendingProposals {
    static let shared = PendingProposals()

    private var queue: [SharedItemProposal] = []

    /// Set by SessionStore; queued proposals are delivered immediately.
    var deliver: (@MainActor (SharedItemProposal) -> Void)? {
        didSet {
            guard let deliver else { return }
            let waiting = queue
            queue.removeAll()
            for proposal in waiting { deliver(proposal) }
        }
    }

    func enqueue(_ proposal: SharedItemProposal) {
        if let deliver {
            deliver(proposal)
        } else {
            queue.append(proposal)
        }
    }
}

/// Handles notification taps/actions. Kept off the main actor so it can
/// satisfy the (nonisolated) delegate protocol; work hops to the main actor.
final class NotificationRouter: NSObject, UNUserNotificationCenterDelegate, @unchecked Sendable {
    static let shared = NotificationRouter()

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        let action = response.actionIdentifier
        let payload = response.notification.request.content.userInfo[ProposalNotifications.payloadKey] as? String
        await Self.handle(action: action, payload: payload)
    }

    @MainActor
    private static func handle(action: String, payload: String?) async {
        guard let payload, let proposal = ProposalNotifications.decode(payload) else { return }

        switch action {
        case ProposalNotifications.addAction:
            do {
                let (householdID, userID) = try CaptureService.connectedHousehold()
                let item = try await CaptureService.create(proposal, householdID: householdID, userID: userID)
                await ProposalNotifications.postAdded(item)
                if let items = try? await CaptureService.fetchItems(householdID: householdID, userID: userID) {
                    await CalendarSync.shared.sync(items, allowPrompt: false)
                }
            } catch {
                // Fall back to reviewing it in the app.
                PendingProposals.shared.enqueue(proposal)
            }

        case UNNotificationDefaultActionIdentifier:
            PendingProposals.shared.enqueue(proposal)

        default:
            break
        }
    }
}

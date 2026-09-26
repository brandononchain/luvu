import Foundation
import LuvuCore

@MainActor
final class HouseholdStore: ObservableObject {
    @Published var isPaired: Bool
    @Published var partnerName: String
    @Published var items: [SharedItem]

    init(isPaired: Bool, partnerName: String, items: [SharedItem]) {
        self.isPaired = isPaired
        self.partnerName = partnerName
        self.items = items
    }

    func complete(_ item: SharedItem) {
        guard let index = items.firstIndex(where: { $0.id == item.id }) else { return }
        items[index].status = .completed
        items[index].updatedAt = .now
    }

    func add(title: String, kind: SharedItemKind = .doTask) {
        let householdID = items.first?.householdID ?? UUID()
        let currentUser = items.first?.createdBy ?? UUID()

        items.insert(
            SharedItem(
                householdID: householdID,
                kind: kind,
                title: title,
                assignee: .together,
                createdBy: currentUser
            ),
            at: 0
        )
    }

    static let preview: HouseholdStore = {
        let household = UUID()
        let user = UUID()

        return HouseholdStore(
            isPaired: true,
            partnerName: "Maya",
            items: [
                SharedItem(
                    householdID: household,
                    kind: .beThere,
                    title: "Pick up Ava",
                    assignee: .me,
                    startsAt: Calendar.current.date(bySettingHour: 16, minute: 0, second: 0, of: .now),
                    locationName: "School",
                    createdBy: user
                ),
                SharedItem(
                    householdID: household,
                    kind: .doTask,
                    title: "Groceries",
                    assignee: .together,
                    createdBy: user
                ),
                SharedItem(
                    householdID: household,
                    kind: .plan,
                    title: "Book Miami hotel",
                    assignee: .together,
                    createdBy: user
                )
            ]
        )
    }()
}

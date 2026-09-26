import Foundation
import LuvuCore

@MainActor
final class TranscriptBubbleModel: ObservableObject {
    enum State {
        case loading
        case loaded(TranscriptItem)
        case error(String)
    }

    @Published var state: State = .loading
    @Published var isWorking = false

    let itemID: UUID
    private let api: MessagesAPI?

    init(itemID: UUID) {
        self.itemID = itemID

        do {
            guard let snapshot = try SharedSessionBridge.read() else {
                self.api = nil
                self.state = .error("Open luvu to reconnect.")
                return
            }

            self.api = try MessagesAPI(snapshot: snapshot)
        } catch {
            self.api = nil
            self.state = .error("Open luvu to reconnect.")
        }
    }

    func load() async {
        guard let api else { return }

        do {
            state = .loaded(try await api.fetchItem(id: itemID))
        } catch {
            state = .error("Couldn’t refresh this yet.")
        }
    }

    func complete() async {
        guard let api else { return }

        isWorking = true
        defer { isWorking = false }

        do {
            let updated = try await api.completeItem(id: itemID)
            state = .loaded(updated)
        } catch {
            state = .error("Couldn’t update this yet.")
        }
    }
}

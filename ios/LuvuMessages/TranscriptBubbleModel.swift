import Foundation
import LuvuCore

@MainActor
final class TranscriptBubbleModel: ObservableObject {
    enum State {
        case loading
        case loaded(TranscriptSnapshot)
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
                api = nil
                state = .error("Open luvu to reconnect.")
                return
            }

            api = try MessagesAPI(snapshot: snapshot)
        } catch {
            api = nil
            state = .error("Open luvu to reconnect.")
        }
    }

    func runLiveRefresh() async {
        await load(showLoading: true)

        while !Task.isCancelled {
            do {
                try await Task.sleep(for: .seconds(10))
            } catch {
                break
            }

            guard !Task.isCancelled else { break }
            await load(showLoading: false)
        }
    }

    func load(showLoading: Bool = false) async {
        guard let api else { return }

        if showLoading {
            state = .loading
        }

        do {
            state = .loaded(
                try await api.fetchSnapshot(id: itemID)
            )
        } catch {
            if showLoading {
                state = .error("Couldn’t refresh this yet.")
            }
        }
    }

    @discardableResult
    func complete() async -> Bool {
        guard let api else { return false }

        isWorking = true
        defer { isWorking = false }

        do {
            state = .loaded(
                try await api.completeItem(id: itemID)
            )
            return true
        } catch {
            state = .error("Couldn’t update this yet.")
            return false
        }
    }

    @discardableResult
    func respond(_ answer: AskAnswer) async -> Bool {
        guard let api else { return false }

        isWorking = true
        defer { isWorking = false }

        do {
            state = .loaded(
                try await api.respondToAsk(
                    id: itemID,
                    answer: answer
                )
            )
            return true
        } catch {
            state = .error("Couldn’t save that answer yet.")
            return false
        }
    }

    @discardableResult
    func updateTitle(_ title: String) async -> Bool {
        guard let api else { return false }

        let clean = title.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        guard !clean.isEmpty else { return false }

        isWorking = true
        defer { isWorking = false }

        do {
            state = .loaded(
                try await api.updateTitle(
                    id: itemID,
                    title: clean
                )
            )
            return true
        } catch {
            state = .error("Couldn’t save that change yet.")
            return false
        }
    }
}

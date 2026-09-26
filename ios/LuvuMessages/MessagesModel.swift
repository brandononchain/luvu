import Foundation
import LuvuCore

@MainActor
final class MessagesModel: ObservableObject {
    enum State {
        case signedOut
        case ready
        case loading
        case review([SharedItemProposal])
        case error(String)
    }

    @Published var state: State = .ready
    @Published var text: String

    let editingItemID: UUID?
    private var api: MessagesAPI?

    init(
        initialText: String = "",
        editingItemID: UUID? = nil
    ) {
        text = initialText
        self.editingItemID = editingItemID

        do {
            guard let snapshot = try SharedSessionBridge.read() else {
                state = .signedOut
                return
            }

            if let expiry = snapshot.expiresAt,
               expiry <= .now {
                state = .signedOut
                return
            }

            api = try MessagesAPI(snapshot: snapshot)
            state = .ready
        } catch {
            state = .error(error.localizedDescription)
        }
    }

    /// Returns true when this submission was an in-place edit.
    @discardableResult
    func submit() async -> Bool {
        let clean = text.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        guard !clean.isEmpty, let api else { return false }

        state = .loading

        if let editingItemID {
            do {
                _ = try await api.updateTitle(
                    id: editingItemID,
                    title: clean
                )
                state = .ready
                return true
            } catch {
                state = .error(error.localizedDescription)
                return false
            }
        }

        do {
            let proposals = try await api.extract(text: clean)
            state = .review(proposals)
            return false
        } catch {
            state = .error(error.localizedDescription)
            return false
        }
    }

    func confirm(
        _ proposal: SharedItemProposal
    ) async -> CreatedItem? {
        guard let api else { return nil }
        state = .loading

        do {
            let item = try await api.create(proposal: proposal)
            text = ""
            state = .ready
            return item
        } catch {
            state = .error(error.localizedDescription)
            return nil
        }
    }

    func reset() {
        state = api == nil ? .signedOut : .ready
    }
}

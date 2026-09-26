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

    private var api: MessagesAPI?

    init(initialText: String = "") {
        text = initialText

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

    func capture() async {
        let clean = text.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        guard !clean.isEmpty, let api else { return }

        state = .loading

        do {
            let proposals = try await api.extract(text: clean)
            state = .review(proposals)
        } catch {
            state = .error(error.localizedDescription)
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

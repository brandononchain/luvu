import Foundation
import Combine
import LuvuCore

@MainActor
final class MessagesModel: ObservableObject {
    enum Mode: String, CaseIterable {
        case add = "Add"
        case ask = "Ask"
    }

    enum State {
        case signedOut
        case ready
        case loading
        case review([SharedItemProposal])
        case agent(LuvuAgentTurn)
        case error(String)
    }

    @Published var state: State = .ready
    @Published var text: String
    @Published var mode: Mode

    let editingItemID: UUID?
    private var api: MessagesAPI?
    private var agentThreadID: UUID?

    var isConnected: Bool {
        api != nil
    }

    init(
        initialText: String = "",
        editingItemID: UUID? = nil,
        initialMode: Mode = .add
    ) {
        text = initialText
        self.editingItemID = editingItemID
        self.mode = editingItemID == nil ? initialMode : .add

        reloadSession()
    }

    func reloadSession() {
        do {
            guard let snapshot = try SharedSessionBridge.read() else {
                api = nil
                state = .signedOut
                return
            }

            if let expiry = snapshot.expiresAt,
               expiry <= .now {
                api = nil
                state = .signedOut
                return
            }

            api = try MessagesAPI(snapshot: snapshot)

            switch state {
            case .loading, .review, .agent:
                break
            default:
                state = .ready
            }
        } catch {
            api = nil
            state = .error(error.localizedDescription)
        }
    }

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
            switch inferredMode(for: clean) {
            case .add:
                let proposals = try await api.extract(text: clean)
                state = .review(proposals)

            case .ask:
                let turn = try await api.agent(
                    text: clean,
                    threadID: agentThreadID
                )
                agentThreadID = turn.threadID
                state = .agent(turn)
            }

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

    func confirm(
        _ action: LuvuAgentAction
    ) async -> CreatedItem? {
        let proposal = SharedItemProposal(
            kind: .init(
                value: action.kind,
                confidence: action.confidence
            ),
            title: .init(
                value: action.title,
                confidence: action.confidence
            ),
            assignee: .init(
                value: action.assignee,
                confidence: action.confidence
            ),
            dueAt: .init(
                value: action.dueAt,
                confidence: action.confidence
            ),
            startsAt: .init(
                value: action.startsAt,
                confidence: action.confidence
            ),
            locationName: .init(
                value: action.locationName,
                confidence: action.confidence
            ),
            sourceText: action.reason
        )

        return await confirm(proposal)
    }

    func reset() {
        text = ""
        state = api == nil ? .signedOut : .ready
    }

    private func inferredMode(for text: String) -> Mode {
        guard editingItemID == nil else { return .add }

        let normalized = text
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()

        let questionStarters = [
            "what ", "when ", "where ", "who ", "why ", "how ",
            "which ", "did we ", "do we ", "are we ", "is there ",
            "have we ", "what's ", "when's ", "where's ", "who's "
        ]

        if normalized.hasSuffix("?") ||
            questionStarters.contains(where: { normalized.hasPrefix($0) }) {
            return .ask
        }

        return .add
    }
}

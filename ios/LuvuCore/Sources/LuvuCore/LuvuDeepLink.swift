import Foundation

public enum LuvuDeepLink: Equatable, Sendable {
    case sharedItem(UUID)
    case plan(UUID)
    case capture(String?)

    public var url: URL {
        var components = URLComponents()
        components.scheme = "luvu"

        switch self {
        case .sharedItem(let id):
            components.host = "item"
            components.path = "/\(id.uuidString)"
        case .plan(let id):
            components.host = "plan"
            components.path = "/\(id.uuidString)"
        case .capture(let text):
            components.host = "capture"
            if let text {
                components.queryItems = [URLQueryItem(name: "text", value: text)]
            }
        }
        return components.url!
    }

    public init?(url: URL) {
        guard url.scheme == "luvu" else { return nil }
        switch url.host {
        case "item":
            guard let id = UUID(uuidString: url.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))) else { return nil }
            self = .sharedItem(id)
        case "plan":
            guard let id = UUID(uuidString: url.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))) else { return nil }
            self = .plan(id)
        case "capture":
            let components = URLComponents(url: url, resolvingAgainstBaseURL: false)
            self = .capture(components?.queryItems?.first(where: { $0.name == "text" })?.value)
        default:
            return nil
        }
    }
}

import Foundation
import LuvuCore

struct ExtractionRequest: Encodable, Sendable {
    let householdID: UUID
    let sourceText: String
    let timeZone: String
}

struct ExtractionResponse: Decodable, Sendable {
    let proposals: [SharedItemProposal]
}

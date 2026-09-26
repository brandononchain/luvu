import XCTest
@testable import LuvuCore

final class ExtractionTests: XCTestCase {
    func testConfidenceIsClamped() {
        let low = ExtractionField<String>(value: "x", confidence: -1)
        let high = ExtractionField<String>(value: "x", confidence: 2)

        XCTAssertEqual(low.confidence, 0)
        XCTAssertEqual(high.confidence, 1)
    }

    func testProposalReportsConfirmationRequirement() {
        let proposal = SharedItemProposal(
            kind: .init(value: .doTask, confidence: 0.99),
            title: .init(value: "Pick up Ava", confidence: 0.98),
            dueAt: .init(value: nil, confidence: 0.5, requiresConfirmation: true),
            sourceText: "Can you pick up Ava tomorrow?"
        )

        XCTAssertTrue(proposal.needsConfirmation)
    }
}

import Foundation
import Testing
@testable import MatrixCore

@Suite("DeepLink")
struct DeepLinkTests {
    @Test func parseQuadrant() {
        #expect(DeepLink(url: URL(string: "eisenhower://quadrant/1")!) == .quadrant(.q1))
        #expect(DeepLink(url: URL(string: "eisenhower://quadrant/4")!) == .quadrant(.q4))
    }

    @Test func parseItem() {
        let id = UUID()
        #expect(DeepLink(url: URL(string: "eisenhower://item/\(id.uuidString)")!) == .item(id))
    }

    @Test func parseInboxAndReview() {
        #expect(DeepLink(url: URL(string: "eisenhower://inbox")!) == .inbox)
        #expect(DeepLink(url: URL(string: "eisenhower://review")!) == .review)
    }

    @Test func rejectInvalid() {
        #expect(DeepLink(url: URL(string: "https://quadrant/1")!) == nil)
        #expect(DeepLink(url: URL(string: "eisenhower://quadrant/9")!) == nil)
        #expect(DeepLink(url: URL(string: "eisenhower://item/not-a-uuid")!) == nil)
        #expect(DeepLink(url: URL(string: "eisenhower://unknown")!) == nil)
    }
}

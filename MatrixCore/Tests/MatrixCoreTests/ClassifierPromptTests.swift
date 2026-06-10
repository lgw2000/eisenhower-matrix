import Foundation
import Testing
@testable import MatrixCore

@Suite("ClassifierPrompt")
struct ClassifierPromptTests {
    @Test func systemPromptMentionsAllQuadrantsAndJSON() {
        for token in ["1", "2", "3", "4", "JSON", "quadrant", "reason"] {
            #expect(ClassifierPrompt.system.contains(token))
        }
    }

    @Test func userPromptIncludesFields() {
        let due = Date(timeIntervalSince1970: 1_750_000_000)  // 2025-06-15 UTC
        let now = Date(timeIntervalSince1970: 1_749_000_000)
        let prompt = ClassifierPrompt.user(title: "보고서 작성", note: "분기 실적", dueDate: due, now: now)
        #expect(prompt.contains("보고서 작성"))
        #expect(prompt.contains("분기 실적"))
        #expect(prompt.contains("마감일"))
        #expect(prompt.contains("오늘 날짜"))
    }

    @Test func userPromptOmitsEmptyOptionalFields() {
        let prompt = ClassifierPrompt.user(title: "산책", note: "", dueDate: nil, now: .now)
        #expect(!prompt.contains("메모"))
        #expect(!prompt.contains("마감일"))
    }
}

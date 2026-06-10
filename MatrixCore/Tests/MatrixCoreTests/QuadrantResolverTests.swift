import Testing
@testable import MatrixCore

@Suite("QuadrantResolver")
struct QuadrantResolverTests {
    @Test func manualSelectionWins() async {
        let r = await QuadrantResolver.resolve(manual: .q3, llmEnabled: true) {
            QuadrantSuggestion(quadrant: .q1, reason: "무시되어야 함")
        }
        #expect(r == QuadrantResolution(quadrant: .q3, reason: nil, source: .manual))
    }

    @Test func llmClassifiesWhenEnabled() async {
        let r = await QuadrantResolver.resolve(manual: nil, llmEnabled: true) {
            QuadrantSuggestion(quadrant: .q1, reason: "마감 임박")
        }
        #expect(r == QuadrantResolution(quadrant: .q1, reason: "마감 임박", source: .llm))
    }

    @Test func defaultsToQ2WhenLLMDisabled() async {
        let r = await QuadrantResolver.resolve(manual: nil, llmEnabled: false) {
            QuadrantSuggestion(quadrant: .q1, reason: "호출되면 안 됨")
        }
        #expect(r == QuadrantResolution(quadrant: .q2, reason: nil, source: .llmDisabledDefault))
    }

    @Test func fallsBackToQ2OnError() async {
        let r = await QuadrantResolver.resolve(manual: nil, llmEnabled: true) {
            throw OllamaError.serverError(500)
        }
        #expect(r == QuadrantResolution(quadrant: .q2, reason: nil, source: .fallback))
    }
}

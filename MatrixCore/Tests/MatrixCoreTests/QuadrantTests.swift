import Testing
@testable import MatrixCore

@Suite("Quadrant")
struct QuadrantTests {
    @Test func rawValues() {
        #expect(Quadrant.q1.rawValue == 1)
        #expect(Quadrant.q4.rawValue == 4)
        #expect(Quadrant.allCases.count == 4)
    }

    @Test func names() {
        #expect(Quadrant.q1.name == "즉시 실행")
        #expect(Quadrant.q2.name == "계획")
        #expect(Quadrant.q3.name == "위임")
        #expect(Quadrant.q4.name == "제거")
    }

    @Test func subtitles() {
        #expect(Quadrant.q1.subtitle == "긴급 · 중요")
        #expect(Quadrant.q2.subtitle == "중요")
        #expect(Quadrant.q3.subtitle == "긴급")
        #expect(Quadrant.q4.subtitle == "긴급·중요 아님")
    }

    @Test func ordering() {
        #expect(Quadrant.q1 < Quadrant.q2)
        #expect(Quadrant.allCases.sorted() == [.q1, .q2, .q3, .q4])
    }
}

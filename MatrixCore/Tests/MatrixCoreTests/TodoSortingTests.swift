import Foundation
import Testing
@testable import MatrixCore

@Suite("TodoSorting")
struct TodoSortingTests {
    private func item(_ title: String, q: Quadrant = .q1, due: Date? = nil,
                      created: Date = Date(timeIntervalSince1970: 0),
                      done: Bool = false) -> TodoItem {
        let it = TodoItem(title: title, quadrant: q, dueDate: due, createdAt: created)
        if done { it.isDone = true }
        return it
    }

    @Test func displayOrder_dueDateAscending_nilsLast_thenCreatedAt() {
        let d1 = Date(timeIntervalSince1970: 1_000)
        let d2 = Date(timeIntervalSince1970: 2_000)
        let a = item("마감 늦음", due: d2)
        let b = item("마감 빠름", due: d1)
        let c = item("마감 없음·먼저 생성", created: Date(timeIntervalSince1970: 10))
        let d = item("마감 없음·나중 생성", created: Date(timeIntervalSince1970: 20))
        let sorted = TodoSorting.displayOrder([d, a, c, b])
        #expect(sorted.map(\.title) == ["마감 빠름", "마감 늦음", "마감 없음·먼저 생성", "마감 없음·나중 생성"])
    }

    @Test func priorityOrder_quadrantFirst_thenDisplayOrder() {
        let q2Item = item("계획 일", q: .q2, due: Date(timeIntervalSince1970: 1))
        let q1Late = item("급한 일 B", q: .q1, due: Date(timeIntervalSince1970: 500))
        let q1Early = item("급한 일 A", q: .q1, due: Date(timeIntervalSince1970: 100))
        let sorted = TodoSorting.priorityOrder([q2Item, q1Late, q1Early])
        #expect(sorted.map(\.title) == ["급한 일 A", "급한 일 B", "계획 일"])
    }

    @Test func quadrantAccessor_wrapsRawValue() {
        let it = item("아무거나", q: .q3)
        #expect(it.quadrantRaw == 3)
        it.quadrant = .q4
        #expect(it.quadrantRaw == 4)
        it.quadrantRaw = 99  // 저장 손상 시 안전한 기본값
        #expect(it.quadrant == .q2)
    }
}

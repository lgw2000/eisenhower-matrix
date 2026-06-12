import Foundation
import Testing
@testable import MatrixCore

@Suite("TodoItem 규칙")
struct TodoItemRulesTests {
    private let cal = Calendar.current
    private let now = Date(timeIntervalSince1970: 1_765_000_000)  // 임의 고정 시각

    @Test func overdue_yesterdayDue() {
        let item = TodoItem(title: "x", quadrant: .q1,
                            dueDate: cal.date(byAdding: .day, value: -1, to: now))
        #expect(item.isOverdue(now: now))
    }

    @Test func notOverdue_dueToday() {
        let item = TodoItem(title: "x", quadrant: .q1,
                            dueDate: cal.startOfDay(for: now))
        #expect(!item.isOverdue(now: now))
    }

    @Test func notOverdue_withoutDueDate() {
        #expect(!TodoItem(title: "x", quadrant: .q1).isOverdue(now: now))
    }

    @Test func notOverdue_whenDone() {
        let item = TodoItem(title: "x", quadrant: .q1,
                            dueDate: cal.date(byAdding: .day, value: -3, to: now))
        item.isDone = true
        #expect(!item.isOverdue(now: now))
    }
}

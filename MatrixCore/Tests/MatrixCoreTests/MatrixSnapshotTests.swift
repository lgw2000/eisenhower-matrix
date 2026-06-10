import Foundation
import Testing
@testable import MatrixCore

@Suite("MatrixSnapshot")
struct MatrixSnapshotTests {
    private func item(_ title: String, q: Quadrant, due: Date? = nil, done: Bool = false) -> TodoItem {
        let it = TodoItem(title: title, quadrant: q, dueDate: due)
        it.isDone = done
        return it
    }

    @Test func countsExcludeDone() {
        let items = [
            item("a", q: .q1), item("b", q: .q1), item("c", q: .q1, done: true),
            item("d", q: .q3)
        ]
        let snap = MatrixSnapshot(items: items)
        #expect(snap.count(for: .q1) == 2)
        #expect(snap.count(for: .q2) == 0)
        #expect(snap.count(for: .q3) == 1)
    }

    @Test func topIsLimitedToThree_sorted() {
        let items = (1...5).map { i in
            item("일\(i)", q: .q2, due: Date(timeIntervalSince1970: Double(i * 100)))
        }
        let snap = MatrixSnapshot(items: items)
        let top = snap.top(for: .q2)
        #expect(top.count == 3)
        #expect(top.map(\.title) == ["일1", "일2", "일3"])
    }

    @Test func nextUp_prefersQ1ThenDueDate() {
        let items = [
            item("계획 일", q: .q2, due: Date(timeIntervalSince1970: 1)),
            item("급한 일", q: .q1, due: Date(timeIntervalSince1970: 9_999)),
            item("끝난 급한 일", q: .q1, done: true)
        ]
        let snap = MatrixSnapshot(items: items)
        #expect(snap.nextUp?.title == "급한 일")
    }

    @Test func emptySnapshot() {
        let snap = MatrixSnapshot(items: [])
        #expect(snap.nextUp == nil)
        #expect(snap.count(for: .q1) == 0)
        #expect(snap.top(for: .q1).isEmpty)
    }
}

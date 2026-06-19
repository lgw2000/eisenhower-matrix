import Foundation
import Testing
@testable import MatrixCore

@Suite("Pin & Sorting")
struct PinSortingTests {
    private func item(_ title: String, q: Quadrant = .q1, due: Date? = nil,
                      created: Date = Date(timeIntervalSince1970: 0),
                      pinned: Date? = nil, sortIndex: Int? = nil) -> TodoItem {
        TodoItem(title: title, quadrant: q, dueDate: due,
                 sortIndex: sortIndex, pinnedAt: pinned, createdAt: created)
    }

    @Test func pinnedItemsComeFirst() {
        let a = item("일반")
        let b = item("고정", pinned: Date(timeIntervalSince1970: 100))
        #expect(TodoSorting.displayOrder([a, b]).map(\.title) == ["고정", "일반"])
    }

    @Test func pinnedOrderedByPinTime() {
        let a = item("먼저 고정", pinned: Date(timeIntervalSince1970: 100))
        let b = item("나중 고정", pinned: Date(timeIntervalSince1970: 200))
        #expect(TodoSorting.displayOrder([b, a]).map(\.title) == ["먼저 고정", "나중 고정"])
    }

    @Test func sortIndexBeatsDueDate() {
        let a = item("인덱스1·마감빠름", due: Date(timeIntervalSince1970: 100), sortIndex: 1)
        let b = item("인덱스0·마감없음", sortIndex: 0)
        #expect(TodoSorting.displayOrder([a, b]).map(\.title) == ["인덱스0·마감없음", "인덱스1·마감빠름"])
    }
}

@Suite("Recurrence & Store")
@MainActor
struct RecurrenceStoreTests {
    private func makeStore() throws -> TodoStore {
        TodoStore(container: try TodoStore.makeContainer(inMemory: true))
    }

    @Test func completeOrAdvance_recurring_rollsForward() throws {
        let store = try makeStore()
        // 미래 마감 → 한 회차만 전진(과거면 '미래 회차로 건너뜀' 로직이 동작)
        let due = Calendar.current.date(byAdding: .day, value: 5, to: .now)!
        let item = try store.add(title: "매일 운동", quadrant: .q2, dueDate: due)
        item.recurrence = .daily
        try store.save()
        let completed = try store.completeOrAdvance(item)
        #expect(completed == false)
        #expect(item.isDone == false)
        #expect(item.dueDate == Calendar.current.date(byAdding: .day, value: 1, to: due))
    }

    @Test func completeOrAdvance_pastRecurring_skipsToFuture() throws {
        let store = try makeStore()
        let pastDue = Calendar.current.date(byAdding: .day, value: -10, to: .now)!
        let item = try store.add(title: "밀린 반복", quadrant: .q1, dueDate: pastDue)
        item.recurrence = .daily
        try store.save()
        _ = try store.completeOrAdvance(item)
        // 다음 마감은 오늘 이후로 건너뛴다
        #expect((item.dueDate ?? .distantPast) >= Calendar.current.startOfDay(for: .now))
    }

    @Test func advanceRecurrence_respectsEndDate() throws {
        let store = try makeStore()
        let due = Calendar.current.date(byAdding: .day, value: 1, to: .now)!
        let item = try store.add(title: "곧 종료", quadrant: .q2, dueDate: due)
        item.recurrence = .daily
        item.recurrenceEndDate = due   // 다음 회차는 종료일을 넘김
        try store.save()
        try store.advanceRecurrence(item)
        #expect(item.isDone == true)
    }

    @Test func advanceRecurrence_usesInterval() throws {
        let store = try makeStore()
        let due = Calendar.current.date(byAdding: .day, value: 5, to: .now)!
        let item = try store.add(title: "격주", quadrant: .q2, dueDate: due)
        item.recurrence = .weekly
        item.recurrenceInterval = 2
        try store.save()
        try store.advanceRecurrence(item)
        #expect(item.dueDate == Calendar.current.date(byAdding: .weekOfYear, value: 2, to: due))
    }

    @Test func completeOrAdvance_nonRecurring_completes() throws {
        let store = try makeStore()
        let item = try store.add(title: "한 번만", quadrant: .q1)
        #expect(try store.completeOrAdvance(item) == true)
        #expect(item.isDone == true)
    }

    @Test func advanceRecurrence_resetsSubtasks() throws {
        let store = try makeStore()
        let item = try store.add(title: "체크리스트", quadrant: .q2,
                                 dueDate: Calendar.current.date(byAdding: .day, value: 5, to: .now)!)
        item.recurrence = .weekly
        item.subtasks = [Subtask(title: "A", isDone: true), Subtask(title: "B", isDone: true)]
        try store.save()
        try store.advanceRecurrence(item)
        #expect(item.subtasks.allSatisfy { !$0.isDone })
    }

    @Test func reorder_assignsSequentialIndices() throws {
        let store = try makeStore()
        let a = try store.add(title: "A", quadrant: .q1)
        let b = try store.add(title: "B", quadrant: .q1)
        let c = try store.add(title: "C", quadrant: .q1)
        try store.reorder([a, b, c], fromOffsets: IndexSet(integer: 2), toOffset: 0)
        #expect(c.sortIndex == 0)
        #expect(a.sortIndex == 1)
        #expect(b.sortIndex == 2)
    }

    @Test func deleteWithUndo_thenRestore_bringsItemBack() throws {
        let store = try makeStore()
        let item = try store.add(title: "삭제후복원", quadrant: .q3)
        let id = item.id
        try store.deleteWithUndo(item)
        #expect(store.pendingUndo != nil)
        if let snap = store.pendingUndo { try store.restore(snap) }
        #expect(store.todo(id: id) != nil)
    }

    @Test func togglePin_setsAndClears() throws {
        let store = try makeStore()
        let item = try store.add(title: "고정토글", quadrant: .q1)
        try store.togglePin(item)
        #expect(item.pinnedAt != nil)
        try store.togglePin(item)
        #expect(item.pinnedAt == nil)
    }

    @Test func autoPromote_imminentQ2_movesToQ1() throws {
        let store = try makeStore()
        let soon = try store.add(title: "임박", quadrant: .q2,
                                 dueDate: Calendar.current.startOfDay(for: .now))
        let later = try store.add(title: "여유", quadrant: .q2,
                                  dueDate: Calendar.current.date(byAdding: .day, value: 30, to: .now)!)
        let promoted = try store.autoPromoteDueSoon(withinDays: 1)
        #expect(promoted == 1)
        #expect(soon.quadrant == .q1)
        #expect(soon.wasAutoPromoted == true)
        #expect(later.quadrant == .q2)
    }

    @Test func autoPromote_doesNotRepromoteAfterManualMove() throws {
        let store = try makeStore()
        let item = try store.add(title: "임박", quadrant: .q2,
                                 dueDate: Calendar.current.startOfDay(for: .now))
        _ = try store.autoPromoteDueSoon(withinDays: 1)   // → Q1, 플래그 set
        try store.move(item, to: .q2)                      // 사용자가 되돌림
        let promoted = try store.autoPromoteDueSoon(withinDays: 1)
        #expect(promoted == 0)
        #expect(item.quadrant == .q2)
    }

    @Test func autoArchive_oldQ4_movesToCompleted() throws {
        let store = try makeStore()
        let old = try store.add(title: "오래된 제거", quadrant: .q4)
        old.createdAt = Calendar.current.date(byAdding: .day, value: -20, to: .now)!
        let fresh = try store.add(title: "최근 제거", quadrant: .q4)
        try store.save()
        let archived = try store.autoArchiveStaleQ4(olderThanDays: 14)
        #expect(archived == 1)
        #expect(old.isDone == true)
        #expect(fresh.isDone == false)
    }

    @Test func exportImport_roundTrip() throws {
        let store = try makeStore()
        _ = try store.add(title: "백업항목", quadrant: .q1, tags: ["t"])
        let data = try store.exportData()
        // 같은 스토어에 병합 import → 같은 id라 건너뜀 → 0 추가
        #expect(try store.importData(data, replace: false) == 0)
        // replace 로 가져오면 동일 항목 1개 복원
        #expect(try store.importData(data, replace: true) == 1)
    }
}

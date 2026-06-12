import Foundation
import Testing
@testable import MatrixCore

@Suite("TodoStore")
@MainActor
struct TodoStoreTests {
    private func makeStore() throws -> TodoStore {
        TodoStore(container: try TodoStore.makeContainer(inMemory: true))
    }

    @Test func addInsertsItem() throws {
        let store = try makeStore()
        let item = try store.add(title: "보고서", quadrant: .q1, tags: ["업무"])
        #expect(item.title == "보고서")
        #expect(store.incompleteTodos().count == 1)
        #expect(store.incompleteTodos(in: .q2).isEmpty)
    }

    @Test func toggleDoneSetsCompletedAt() throws {
        let store = try makeStore()
        let item = try store.add(title: "x", quadrant: .q2)
        try store.toggleDone(item)
        #expect(item.isDone)
        #expect(item.completedAt != nil)
        try store.toggleDone(item)
        #expect(!item.isDone)
        #expect(item.completedAt == nil)
    }

    @Test func toggleDoneById() throws {
        let store = try makeStore()
        let item = try store.add(title: "x", quadrant: .q3)
        let toggled = try store.toggleDone(id: item.id)
        #expect(toggled?.isDone == true)
        #expect(try store.toggleDone(id: UUID()) == nil)
    }

    @Test func deleteRemovesItem() throws {
        let store = try makeStore()
        let item = try store.add(title: "x", quadrant: .q4)
        try store.delete(item)
        #expect(store.incompleteTodos().isEmpty)
    }

    @Test func incompleteTodosExcludesDone_andSorts() throws {
        let store = try makeStore()
        try store.add(title: "늦은 일", quadrant: .q1, dueDate: Date(timeIntervalSince1970: 2_000))
        try store.add(title: "빠른 일", quadrant: .q1, dueDate: Date(timeIntervalSince1970: 1_000))
        let done = try store.add(title: "끝난 일", quadrant: .q1)
        try store.toggleDone(done)
        let items = store.incompleteTodos(in: .q1)
        #expect(items.map(\.title) == ["빠른 일", "늦은 일"])
    }

    @Test func todoByIdFindsItem() throws {
        let store = try makeStore()
        let item = try store.add(title: "찾기", quadrant: .q1)
        #expect(store.todo(id: item.id)?.title == "찾기")
        #expect(store.todo(id: UUID()) == nil)
    }

    @Test func moveChangesQuadrant() throws {
        let store = try makeStore()
        let item = try store.add(title: "이동", quadrant: .q2)
        try store.move(item, to: .q1)
        #expect(item.quadrant == .q1)
        #expect(store.incompleteTodos(in: .q1).count == 1)
        #expect(store.incompleteTodos(in: .q2).isEmpty)
    }
}

import SwiftUI
import SwiftData
import MatrixCore

struct QuadrantDetailView: View {
    @Environment(TodoStore.self) private var store
    let quadrant: Quadrant
    @Query private var todos: [TodoItem]
    @State private var editing: TodoItem?
    @State private var showingAdd = false

    init(quadrant: Quadrant) {
        self.quadrant = quadrant
        let raw = quadrant.rawValue
        _todos = Query(filter: #Predicate<TodoItem> { $0.quadrantRaw == raw })
    }

    private var pending: [TodoItem] { TodoSorting.displayOrder(todos.filter { !$0.isDone }) }
    private var done: [TodoItem] { todos.filter(\.isDone) }

    var body: some View {
        List {
            Section("미완료 \(pending.count)") {
                ForEach(pending) { item in
                    TodoListRow(item: item) { editing = $0 }
                }
                .onMove { source, destination in
                    try? store.reorder(pending, fromOffsets: source, toOffset: destination)
                }
            }
            if !done.isEmpty {
                Section("완료 \(done.count)") {
                    ForEach(done) { item in
                        TodoListRow(item: item) { editing = $0 }
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(AmbientBackground(intensity: 0.6))
        .undoToast()
        .navigationTitle("\(quadrant.name) — \(quadrant.subtitle)")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                EditButton()   // 편집 모드에서 드래그로 순서 변경 (평소 꾹누름은 고정 메뉴)
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showingAdd = true
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(item: $editing) { item in
            TodoEditorSheet(existing: item)
        }
        .sheet(isPresented: $showingAdd) {
            TodoEditorSheet(initialQuadrant: quadrant)
        }
    }

}

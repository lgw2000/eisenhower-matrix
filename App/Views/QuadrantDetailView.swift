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
                    row(item)
                }
            }
            if !done.isEmpty {
                Section("완료 \(done.count)") {
                    ForEach(done) { item in
                        row(item)
                    }
                }
            }
        }
        .navigationTitle("\(quadrant.name) — \(quadrant.subtitle)")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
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

    private func row(_ item: TodoItem) -> some View {
        HStack(spacing: 10) {
            Button {
                try? store.toggleDone(item)
                if item.isDone {
                    NotificationScheduler.cancel(id: item.id)
                }
            } label: {
                Image(systemName: item.isDone ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(quadrant.tint)
            }
            .buttonStyle(.borderless)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.title).strikethrough(item.isDone)
                HStack(spacing: 6) {
                    if let due = item.dueDate {
                        Label(due.formatted(date: .abbreviated, time: .omitted), systemImage: "calendar")
                    }
                    if item.reminderDate != nil {
                        Image(systemName: "bell")
                    }
                    ForEach(item.tags, id: \.self) { tag in
                        Text("#\(tag)")
                    }
                }
                .font(.caption2)
                .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .contentShape(Rectangle())
        .onTapGesture { editing = item }
        .swipeActions {
            Button(role: .destructive) {
                NotificationScheduler.cancel(id: item.id)
                try? store.delete(item)
            } label: {
                Label("삭제", systemImage: "trash")
            }
        }
    }
}

import SwiftUI
import SwiftData
import MatrixCore

/// 오늘 집중할 일 — 전략(매트릭스)과 별개로 '오늘 실행'에 집중하는 화면.
/// 지난 일 → 오늘 마감 → 즉시 실행(Q1) 순으로 모아 보여준다.
struct FocusView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(TodoStore.self) private var store
    @Query(filter: #Predicate<TodoItem> { !$0.isDone }) private var active: [TodoItem]
    @State private var editing: TodoItem?

    private var overdue: [TodoItem] {
        TodoSorting.displayOrder(active.filter { $0.isOverdue() })
    }
    private var dueToday: [TodoItem] {
        let cal = Calendar.current
        return TodoSorting.displayOrder(active.filter {
            guard let d = $0.dueDate else { return false }
            return cal.isDateInToday(d)
        })
    }
    private var focusQ1: [TodoItem] {
        let shown = Set((overdue + dueToday).map(\.id))
        return TodoSorting.displayOrder(active.filter { $0.quadrant == .q1 && !shown.contains($0.id) })
    }
    private var isEmpty: Bool { overdue.isEmpty && dueToday.isEmpty && focusQ1.isEmpty }

    var body: some View {
        NavigationStack {
            Group {
                if isEmpty {
                    ContentUnavailableView("오늘 집중할 일이 없어요",
                                           systemImage: "sun.max",
                                           description: Text("지난 일·오늘 마감·즉시 실행 항목이 없어요. 여유로운 하루예요!"))
                } else {
                    List {
                        section("지난 일", overdue, icon: "exclamationmark.circle.fill", tint: .red)
                        section("오늘 마감", dueToday, icon: "calendar", tint: Quadrant.q3.tint)
                        section("즉시 실행", focusQ1, icon: "flame.fill", tint: Quadrant.q1.tint)
                    }
                    .scrollContentBackground(.hidden)
                }
            }
            .background(AmbientBackground())
            .navigationTitle("오늘")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("완료") { dismiss() }
                }
            }
            .sheet(item: $editing) { TodoEditorSheet(existing: $0) }
            .undoToast()
            .infoToast()
        }
    }

    @ViewBuilder
    private func section(_ title: String, _ items: [TodoItem], icon: String, tint: Color) -> some View {
        if !items.isEmpty {
            Section {
                ForEach(items) { item in
                    TodoListRow(item: item, showsQuadrant: true) { editing = $0 }
                }
            } header: {
                Label("\(title) \(items.count)", systemImage: icon)
                    .foregroundStyle(tint)
            }
        }
    }
}

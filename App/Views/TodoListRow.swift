import SwiftUI
import MatrixCore

/// 상세·검색에서 공유하는 행. 탭=편집, 스와이프=삭제, 체크=토글(알림 동기화 포함).
struct TodoListRow: View {
    @Environment(TodoStore.self) private var store
    let item: TodoItem
    var showsQuadrant = false
    var onEdit: (TodoItem) -> Void

    var body: some View {
        HStack(spacing: 10) {
            Button {
                TodoActions.toggle(item, store: store)
            } label: {
                Image(systemName: item.isDone ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(item.quadrant.tint)
            }
            .buttonStyle(.borderless)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.title).strikethrough(item.isDone)
                HStack(spacing: 6) {
                    if showsQuadrant {
                        Text(item.quadrant.name)
                            .font(.caption2.bold())
                            .foregroundStyle(item.quadrant.tint)
                    }
                    if let due = item.dueDate {
                        Label(dueText(due), systemImage: "calendar")
                            .foregroundStyle(item.isOverdue() ? .red : .secondary)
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
        .onTapGesture { onEdit(item) }
        .swipeActions {
            Button(role: .destructive) {
                TodoActions.delete(item, store: store)
            } label: {
                Label("삭제", systemImage: "trash")
            }
        }
    }

    private func dueText(_ due: Date) -> String {
        let base = due.formatted(date: .abbreviated, time: .omitted)
        return item.isOverdue() ? "\(base) · 지남" : base
    }
}

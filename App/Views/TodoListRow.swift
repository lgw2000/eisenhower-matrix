import SwiftUI
import MatrixCore

/// 상세·검색에서 공유하는 행. 탭=편집, 스와이프=삭제, 체크=토글(알림 동기화 포함).
/// 하위작업이 있으면 진행 배지(2/3)를 탭해 펼쳐 인라인으로 체크할 수 있다.
struct TodoListRow: View {
    @Environment(TodoStore.self) private var store
    let item: TodoItem
    var showsQuadrant = false
    var onEdit: (TodoItem) -> Void
    @State private var expanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 10) {
                Button {
                    TodoActions.toggle(item, store: store)
                } label: {
                    Image(systemName: item.isDone ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(item.quadrant.tint)
                }
                .buttonStyle(.borderless)
                .accessibilityLabel(item.isDone ? "완료 취소" : "완료")
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 4) {
                        if item.pinnedAt != nil {
                            Image(systemName: "pin.fill")
                                .font(.caption2)
                                .foregroundStyle(ClaudePalette.accent)
                        }
                        Text(item.title).strikethrough(item.isDone)
                    }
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
                        if !item.delegatee.isEmpty {
                            Label(item.delegatee, systemImage: "person")
                        }
                        if let r = item.recurrenceSummary {
                            Label(r, systemImage: "repeat")
                        }
                        if let p = item.subtaskProgress {
                            Button {
                                expanded.toggle()
                            } label: {
                                Label("\(p.done)/\(p.total)",
                                      systemImage: expanded ? "chevron.down" : "checklist")
                            }
                            .buttonStyle(.plain)
                            .foregroundStyle(p.done == p.total ? item.quadrant.tint : .secondary)
                        }
                        if isStaleQ4 {
                            Text("오래됨 · 정리?")
                                .foregroundStyle(.orange)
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

            if expanded, !item.subtasks.isEmpty {
                subtaskChecklist
            }
        }
        .swipeActions(edge: .leading) {
            Button {
                TodoActions.toggle(item, store: store)
            } label: {
                Label(item.isDone ? "취소" : "완료",
                      systemImage: item.isDone ? "arrow.uturn.left" : "checkmark")
            }
            .tint(item.quadrant.tint)
        }
        .swipeActions(edge: .trailing) {
            Button(role: .destructive) {
                TodoActions.delete(item, store: store)
            } label: {
                Label("삭제", systemImage: "trash")
            }
            if item.dueDate != nil {
                Button {
                    TodoActions.deferToTomorrow(item, store: store)
                } label: {
                    Label("내일로", systemImage: "calendar.badge.clock")
                }
                .tint(.orange)
            }
        }
        .contextMenu {
            Button {
                TodoActions.togglePin(item, store: store)
            } label: {
                Label(item.pinnedAt == nil ? "상단 고정" : "고정 해제",
                      systemImage: item.pinnedAt == nil ? "pin" : "pin.slash")
            }
            if item.recurrence != .none {
                Button {
                    TodoActions.finishRecurring(item, store: store)
                } label: {
                    Label("반복 종료하고 완료", systemImage: "repeat.circle")
                }
            }
            Button {
                onEdit(item)
            } label: {
                Label("편집", systemImage: "pencil")
            }
            Button(role: .destructive) {
                TodoActions.delete(item, store: store)
            } label: {
                Label("삭제", systemImage: "trash")
            }
        }
    }

    /// 펼친 하위작업 체크리스트 — 탭하면 해당 하위작업 완료 토글.
    private var subtaskChecklist: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(item.subtasks) { sub in
                Button {
                    toggleSubtask(sub.id)
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: sub.isDone ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(sub.isDone ? item.quadrant.tint : .secondary)
                        Text(sub.title)
                            .strikethrough(sub.isDone)
                            .foregroundStyle(sub.isDone ? .secondary : .primary)
                        Spacer(minLength: 0)
                    }
                    .font(.subheadline)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.leading, 30)
        .padding(.bottom, 2)
    }

    private func toggleSubtask(_ id: UUID) {
        guard let idx = item.subtasks.firstIndex(where: { $0.id == id }) else { return }
        var subs = item.subtasks
        subs[idx].isDone.toggle()
        item.subtasks = subs          // 값 타입 배열 → 전체 재할당으로 SwiftData 변경 추적
        try? store.save()
        Haptics.tap()
    }

    /// '제거' 사분면(Q4)에서 N일 넘게 머문 미완료 항목 — 정리 넛지 대상.
    private var isStaleQ4: Bool {
        guard item.quadrant == .q4, !item.isDone,
              let cutoff = Calendar.current.date(byAdding: .day, value: -Tuning.staleQ4Days, to: .now)
        else { return false }
        return item.createdAt < cutoff
    }

    private func dueText(_ due: Date) -> String {
        let base = due.formatted(date: .abbreviated, time: .omitted)
        return item.isOverdue() ? "\(base) · 지남" : base
    }
}

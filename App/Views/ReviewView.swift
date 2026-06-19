import SwiftUI
import SwiftData
import MatrixCore

/// 인박스 분류 + 주간 리뷰를 한 화면에서. 빠르게 담아둔 항목을 분류하고,
/// 'Q1 과부하·지난 일·오래된 제거 항목'을 점검해 매트릭스를 건강하게 유지한다.
struct ReviewView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(TodoStore.self) private var store
    @Query(filter: #Predicate<TodoItem> { !$0.isDone }) private var active: [TodoItem]
    @State private var capture = ""

    private var inbox: [TodoItem] { active.filter { $0.needsReview } }
    private var q1: [TodoItem] { active.filter { !$0.needsReview && $0.quadrant == .q1 } }
    private var overdue: [TodoItem] { active.filter { !$0.needsReview && $0.isOverdue() } }
    private var staleQ4: [TodoItem] {
        guard let cutoff = Calendar.current.date(byAdding: .day, value: -Tuning.staleQ4Days, to: .now) else { return [] }
        return active.filter { !$0.needsReview && $0.quadrant == .q4 && $0.createdAt < cutoff }
    }
    private var nothingToReview: Bool {
        inbox.isEmpty && q1.isEmpty && overdue.isEmpty && staleQ4.isEmpty
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack {
                        Image(systemName: "tray.and.arrow.down")
                            .foregroundStyle(.secondary)
                        TextField("빠르게 담기 (인박스)", text: $capture)
                            .onSubmit(captureItem)
                        if !capture.trimmingCharacters(in: .whitespaces).isEmpty {
                            Button("담기", action: captureItem)
                        }
                    }
                } footer: {
                    Text("사분면을 정하지 않고 빠르게 담아두고, 아래 인박스에서 분류하세요.")
                }

                if !inbox.isEmpty {
                    Section("인박스 · 분류하기") {
                        ForEach(inbox) { item in
                            VStack(alignment: .leading, spacing: 8) {
                                Text(item.title).font(.body)
                                HStack(spacing: 6) {
                                    ForEach(Quadrant.allCases) { q in
                                        Button {
                                            classify(item, to: q)
                                        } label: {
                                            Text(q.name)
                                                .font(.caption.weight(.semibold))
                                                .padding(.horizontal, 9)
                                                .padding(.vertical, 6)
                                                .background(Capsule().fill(q.tint.opacity(0.15)))
                                                .foregroundStyle(q.tint)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                            .padding(.vertical, 2)
                        }
                    }
                }

                if !q1.isEmpty {
                    Section {
                        ForEach(q1) { item in
                            reviewRow(item, action: "계획으로", systemImage: "calendar") {
                                move(item, to: .q2)
                            }
                        }
                    } header: {
                        Text("‘즉시 실행’ 점검")
                    } footer: {
                        Text("정말 긴급하고 중요한가요? 아니라면 ‘계획’으로 옮겨 미리 처리하세요.")
                    }
                }

                if !overdue.isEmpty {
                    Section("지난 일") {
                        ForEach(overdue) { item in
                            reviewRow(item, action: "완료", systemImage: "checkmark") {
                                TodoActions.toggle(item, store: store)
                            }
                        }
                    }
                }

                if !staleQ4.isEmpty {
                    Section("오래된 ‘제거’ 항목") {
                        ForEach(staleQ4) { item in
                            reviewRow(item, action: "삭제", systemImage: "trash", role: .destructive) {
                                TodoActions.delete(item, store: store)
                            }
                        }
                    }
                }

                if nothingToReview {
                    ContentUnavailableView("리뷰할 항목이 없어요",
                                           systemImage: "checkmark.seal",
                                           description: Text("인박스가 비어 있고 정리할 것도 없어요. 잘 하고 있어요! 🎉"))
                }
            }
            .scrollContentBackground(.hidden)
            .background(AmbientBackground())
            .navigationTitle("리뷰")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("완료") { dismiss() }
                }
            }
            .undoToast()
        }
    }

    private func reviewRow(_ item: TodoItem,
                           action: String,
                           systemImage: String,
                           role: ButtonRole? = nil,
                           perform: @escaping () -> Void) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(item.title).font(.body).lineLimit(1)
                if let due = item.dueDate {
                    Text(due.formatted(date: .abbreviated, time: .omitted))
                        .font(.caption2)
                        .foregroundStyle(item.isOverdue() ? .red : .secondary)
                }
            }
            Spacer(minLength: 8)
            Button(role: role, action: perform) {
                Label(action, systemImage: systemImage).font(.caption.weight(.semibold))
            }
            .buttonStyle(.bordered)
            .tint(role == .destructive ? .red : ClaudePalette.accent)
        }
    }

    private func captureItem() {
        let t = capture.trimmingCharacters(in: .whitespaces)
        guard !t.isEmpty else { return }
        if let item = try? store.add(title: t, quadrant: .q2) {
            item.needsReview = true
            try? store.save()
            Haptics.tap()
        }
        capture = ""
    }

    private func classify(_ item: TodoItem, to q: Quadrant) {
        item.quadrant = q
        item.needsReview = false
        try? store.save()
        Haptics.tap()
    }

    private func move(_ item: TodoItem, to q: Quadrant) {
        try? store.move(item, to: q)
        Haptics.move()
    }
}

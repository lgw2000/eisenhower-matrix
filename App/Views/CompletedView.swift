import SwiftUI
import SwiftData
import MatrixCore

/// 완료한 할 일 보관함 — 전 사분면의 완료 항목을 최근 완료순으로 모아 본다.
/// 체크를 다시 누르면 미완료로 되돌아가고, 스와이프/꾹눌러 삭제(되돌리기 지원).
struct CompletedView: View {
    @Environment(\.dismiss) private var dismiss
    @Query(filter: #Predicate<TodoItem> { $0.isDone },
           sort: \TodoItem.completedAt, order: .reverse)
    private var done: [TodoItem]
    @State private var editing: TodoItem?

    var body: some View {
        NavigationStack {
            Group {
                if done.isEmpty {
                    ContentUnavailableView("완료한 할 일 없음",
                                           systemImage: "checkmark.circle",
                                           description: Text("할 일을 완료하면 여기에 모입니다."))
                } else {
                    List {
                        Section("완료 \(done.count)") {
                            ForEach(done) { item in
                                TodoListRow(item: item, showsQuadrant: true) { editing = $0 }
                            }
                        }
                    }
                    .scrollContentBackground(.hidden)
                }
            }
            .background(AmbientBackground())
            .navigationTitle("완료 보관함")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("완료") { dismiss() }
                }
            }
            .sheet(item: $editing) { TodoEditorSheet(existing: $0) }
            .undoToast()
        }
    }
}

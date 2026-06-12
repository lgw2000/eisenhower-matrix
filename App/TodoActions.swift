import Foundation
import MatrixCore

/// 토글·삭제 시 알림 동기화를 한 곳에서 처리한다 (스펙 §2.5).
@MainActor
enum TodoActions {
    /// 완료 토글: 완료 → 알림 취소, 완료 취소 → 미래 알림 재예약.
    static func toggle(_ item: TodoItem, store: TodoStore) {
        try? store.toggleDone(item)
        if item.isDone {
            NotificationScheduler.cancel(id: item.id)
        } else if let reminder = item.reminderDate, reminder > .now {
            NotificationScheduler.schedule(id: item.id, title: item.title,
                                           date: reminder, reason: item.llmReason)
        }
    }

    static func delete(_ item: TodoItem, store: TodoStore) {
        NotificationScheduler.cancel(id: item.id)
        try? store.delete(item)
    }
}

import Foundation
import MatrixCore
import UIKit

/// 가벼운 햅틱 피드백 모음.
enum Haptics {
    static func tap() { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
    static func move() { UIImpactFeedbackGenerator(style: .rigid).impactOccurred() }
    static func success() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
}

/// 토글·삭제 시 알림 동기화를 한 곳에서 처리한다 (스펙 §2.5).
@MainActor
enum TodoActions {
    /// 완료 토글: 완료 → 알림 취소, 완료 취소 → 미래 알림 재예약.
    static func toggle(_ item: TodoItem, store: TodoStore) {
        // 반복 일정을 완료하면 끝내지 않고 다음 회차로 굴린다(앱·위젯 공통 로직 store.completeOrAdvance).
        let willRoll = !item.isDone && item.recurrence != .none
            && (item.dueDate != nil || item.reminderDate != nil)
        let completed = (try? store.completeOrAdvance(item)) ?? item.isDone
        if willRoll {
            Haptics.success()
            store.infoMessage = "‘\(item.title)’ · \(item.recurrenceSummary ?? item.recurrence.label) 다음 회차로 넘어갔어요"
            if let reminder = item.reminderDate, reminder > .now {
                NotificationScheduler.schedule(id: item.id, title: item.title,
                                               date: reminder, reason: item.llmReason)
            }
        } else if completed {
            Haptics.success()
            NotificationScheduler.cancel(id: item.id)
        } else {
            Haptics.tap()
            if let reminder = item.reminderDate, reminder > .now {
                NotificationScheduler.schedule(id: item.id, title: item.title,
                                               date: reminder, reason: item.llmReason)
            }
        }
    }

    /// 반복을 끝내고 영구 완료 처리.
    static func finishRecurring(_ item: TodoItem, store: TodoStore) {
        item.recurrence = .none
        toggle(item, store: store)
    }

    /// 고정 토글 (+햅틱).
    static func togglePin(_ item: TodoItem, store: TodoStore) {
        Haptics.tap()
        try? store.togglePin(item)
    }

    /// 삭제하되 되돌릴 수 있도록 스냅샷을 남긴다.
    static func delete(_ item: TodoItem, store: TodoStore) {
        Haptics.move()
        NotificationScheduler.cancel(id: item.id)
        NotificationScheduler.cancelFollowUp(id: item.id)
        try? store.deleteWithUndo(item)
    }

    /// 삭제 되돌리기 — 항목 복원 + 미래 알림 재예약.
    static func restore(_ snapshot: DeletedTodo, store: TodoStore) {
        try? store.restore(snapshot)
        guard !snapshot.isDone else { return }
        if let reminder = snapshot.reminderDate, reminder > .now {
            NotificationScheduler.schedule(id: snapshot.id, title: snapshot.title,
                                           date: reminder, reason: snapshot.llmReason)
        }
        if let followUp = snapshot.followUpDate, followUp > .now {
            NotificationScheduler.scheduleFollowUp(id: snapshot.id, title: snapshot.title,
                                                   delegatee: snapshot.delegatee, date: followUp)
        }
    }

    /// 마감을 다음 날로 미룬다(스와이프 미루기).
    static func deferToTomorrow(_ item: TodoItem, store: TodoStore) {
        let cal = Calendar.current
        let base = item.dueDate ?? .now
        item.dueDate = cal.date(byAdding: .day, value: 1, to: base) ?? base
        try? store.save()
        Haptics.tap()
    }
}

import Foundation
import UserNotifications

enum NotificationScheduler {
    static let reminderCategory = "TODO_REMINDER"
    static let completeAction = "COMPLETE"
    static let snoozeAction = "SNOOZE_1H"

    /// 앱 시작 시 1회 — 알림 버튼(완료/1시간 미루기) 카테고리 등록.
    static func registerCategories() {
        let complete = UNNotificationAction(identifier: completeAction, title: "✓ 완료")
        let snooze = UNNotificationAction(identifier: snoozeAction, title: "1시간 미루기")
        let category = UNNotificationCategory(identifier: reminderCategory,
                                              actions: [complete, snooze],
                                              intentIdentifiers: [])
        UNUserNotificationCenter.current().setNotificationCategories([category])
    }

    static func requestAuthorizationIfNeeded() async {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .notDetermined else { return }
        _ = try? await center.requestAuthorization(options: [.alert, .sound, .badge])
    }

    /// reason: LLM 분류 이유 — 내가 쓴 이유를 되돌려주는 넛지 문구 (스펙 §2.3).
    static func schedule(id: UUID, title: String, date: Date, reason: String? = nil) {
        let content = UNMutableNotificationContent()
        content.title = "할 일 알림"
        content.body = title
        if let reason, !reason.isEmpty {
            content.body += "\n'\(reason)' — 지금 5분만 시작해볼까요?"
        }
        content.sound = .default
        content.categoryIdentifier = reminderCategory
        content.userInfo = ["todoID": id.uuidString]
        let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        let request = UNNotificationRequest(identifier: id.uuidString, content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }

    static func cancel(id: UUID) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [id.uuidString])
    }
}

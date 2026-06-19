import Foundation
import UserNotifications

/// 앱·위젯이 공유하는 알림 스케줄러.
public enum NotificationScheduler {
    public static let reminderCategory = "TODO_REMINDER"
    public static let completeAction = "COMPLETE"
    public static let snooze10Action = "SNOOZE_10M"
    public static let snoozeAction = "SNOOZE_1H"
    public static let snoozeTomorrowAction = "SNOOZE_TOMORROW"
    public static let summaryIdentifier = "daily-summary"
    public static let weeklyReviewIdentifier = "weekly-review"

    /// 앱 시작 시 1회 — 알림 버튼(완료/미루기) 카테고리 등록.
    public static func registerCategories() {
        let complete = UNNotificationAction(identifier: completeAction, title: "✓ 완료")
        let snooze10 = UNNotificationAction(identifier: snooze10Action, title: "10분 미루기")
        let snooze1H = UNNotificationAction(identifier: snoozeAction, title: "1시간 미루기")
        let tomorrow = UNNotificationAction(identifier: snoozeTomorrowAction, title: "내일 아침")
        let category = UNNotificationCategory(identifier: reminderCategory,
                                              actions: [complete, snooze10, snooze1H, tomorrow],
                                              intentIdentifiers: [])
        UNUserNotificationCenter.current().setNotificationCategories([category])
    }

    public static func requestAuthorizationIfNeeded() async {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .notDetermined else { return }
        _ = try? await center.requestAuthorization(options: [.alert, .sound, .badge])
    }

    /// 미루기 액션별 새 알림 시각.
    public static func snoozeDate(for actionID: String) -> Date {
        let cal = Calendar.current
        switch actionID {
        case snooze10Action:
            return Date.now.addingTimeInterval(600)
        case snoozeTomorrowAction:
            let tomorrow = cal.date(byAdding: .day, value: 1, to: .now) ?? .now
            return cal.date(bySettingHour: 9, minute: 0, second: 0, of: tomorrow) ?? tomorrow
        default:
            return Date.now.addingTimeInterval(3600)  // 1시간
        }
    }

    /// reason: LLM 분류 이유 — 내가 쓴 이유를 되돌려주는 넛지 문구 (스펙 §2.3).
    public static func schedule(id: UUID, title: String, date: Date, reason: String? = nil) {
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

    public static func cancel(id: UUID) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [id.uuidString])
    }

    /// 매일 지정 시각에 반복되는 아침 요약 알림. body는 호출 시점 스냅샷(앱 열 때마다 갱신).
    public static func scheduleDailySummary(hour: Int, body: String) {
        cancelDailySummary()
        let content = UNMutableNotificationContent()
        content.title = "오늘의 매트릭스"
        content.body = body
        content.sound = .default
        var comps = DateComponents()
        comps.hour = hour
        comps.minute = 0
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
        let request = UNNotificationRequest(identifier: summaryIdentifier, content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }

    public static func cancelDailySummary() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [summaryIdentifier])
    }

    /// 매주 일요일 오전 9시 주간 리뷰 넛지. userInfo로 리뷰 화면 라우팅.
    public static func scheduleWeeklyReview() {
        cancelWeeklyReview()
        let content = UNMutableNotificationContent()
        content.title = "이번 주 리뷰"
        content.body = "인박스 분류와 ‘즉시 실행’ 점검으로 한 주를 정리해볼까요?"
        content.sound = .default
        content.userInfo = ["route": "review"]
        var comps = DateComponents()
        comps.weekday = 1   // 일요일
        comps.hour = 9
        comps.minute = 0
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
        let request = UNNotificationRequest(identifier: weeklyReviewIdentifier, content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }

    public static func cancelWeeklyReview() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [weeklyReviewIdentifier])
    }

    /// 위임(Q3) 팔로업 알림 — "위임한 일 확인할 시간".
    public static func scheduleFollowUp(id: UUID, title: String, delegatee: String, date: Date) {
        let content = UNMutableNotificationContent()
        content.title = "위임 확인"
        content.body = delegatee.isEmpty ? title : "\(title) — \(delegatee)"
        content.sound = .default
        content.userInfo = ["todoID": id.uuidString]
        let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        let req = UNNotificationRequest(identifier: "followup-\(id.uuidString)", content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(req)
    }

    public static func cancelFollowUp(id: UUID) {
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: ["followup-\(id.uuidString)"])
    }
}

import MatrixCore
import SwiftUI
import UserNotifications

extension Notification.Name {
    /// 주간 리뷰 알림 등에서 리뷰 화면을 열도록 알리는 내부 이벤트.
    static let openReview = Notification.Name("openReview")
}

final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        NotificationScheduler.registerCategories()
        return true
    }

    // 앱이 포그라운드일 때도 배너 표시
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound])
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        let userInfo = response.notification.request.content.userInfo
        let actionID = response.actionIdentifier
        // 주간 리뷰 등 라우팅 알림 → 리뷰 화면 열기 (todoID 없음)
        if userInfo["route"] as? String == "review" {
            NotificationCenter.default.post(name: .openReview, object: nil)
            completionHandler()
            return
        }
        Task { @MainActor in
            defer { completionHandler() }
            guard let idString = userInfo["todoID"] as? String,
                  let id = UUID(uuidString: idString),
                  let container = try? TodoStore.makeContainer() else { return }
            let store = TodoStore(container: container)
            switch actionID {
            case NotificationScheduler.completeAction:
                if let item = store.todo(id: id), !item.isDone {
                    TodoActions.toggle(item, store: store)
                }
            case NotificationScheduler.snooze10Action,
                 NotificationScheduler.snoozeAction,
                 NotificationScheduler.snoozeTomorrowAction:
                if let item = store.todo(id: id), !item.isDone {
                    let snoozed = NotificationScheduler.snoozeDate(for: actionID)
                    item.reminderDate = snoozed
                    try? store.save()
                    NotificationScheduler.schedule(id: id, title: item.title,
                                                   date: snoozed,
                                                   reason: item.llmReason)
                }
            default:
                break  // 기본 탭 → 앱 열기 (시스템 기본 동작)
            }
        }
    }
}

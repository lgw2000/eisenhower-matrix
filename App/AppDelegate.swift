import MatrixCore
import SwiftUI
import UserNotifications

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
            case NotificationScheduler.snoozeAction:
                if let item = store.todo(id: id), !item.isDone {
                    let snoozed = Date.now.addingTimeInterval(3600)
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

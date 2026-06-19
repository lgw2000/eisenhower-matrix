import AppIntents
import Foundation
import MatrixCore
import UserNotifications

struct ToggleTodoIntent: AppIntent {
    static let title: LocalizedStringResource = "할 일 완료 전환"
    static let description = IntentDescription("매트릭스의 할 일 완료 상태를 전환합니다.")
    static var isDiscoverable: Bool { false }

    @Parameter(title: "할 일 ID")
    var todoID: String

    init() {}

    init(id: UUID) {
        self.todoID = id.uuidString
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        guard let uuid = UUID(uuidString: todoID) else { return .result() }
        let store = TodoStore(container: try TodoStore.makeContainer())
        guard let item = store.todo(id: uuid) else { return .result() }
        // 앱과 동일하게: 반복 일정은 완료 대신 다음 회차로 굴린다.
        let completed = try store.completeOrAdvance(item)
        if completed {
            NotificationScheduler.cancel(id: uuid)
        } else if item.recurrence != .none, let reminder = item.reminderDate, reminder > .now {
            NotificationScheduler.schedule(id: uuid, title: item.title, date: reminder, reason: item.llmReason)
        }
        return .result()
    }
}

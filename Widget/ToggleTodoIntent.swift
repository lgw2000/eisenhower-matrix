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
        if let item = try store.toggleDone(id: uuid), item.isDone {
            UNUserNotificationCenter.current()
                .removePendingNotificationRequests(withIdentifiers: [uuid.uuidString])
        }
        return .result()
    }
}

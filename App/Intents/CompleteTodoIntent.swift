import AppIntents
import MatrixCore

/// 할 일을 완료 처리한다(반복 일정은 다음 회차로 굴림).
/// TodoEntity를 입력으로 받아, 음성으로 제목을 말하면 후보가 여럿일 때 Siri가 되묻고,
/// 단축어에서는 '할 일 찾기' 결과를 그대로 연결할 수 있다.
struct CompleteTodoIntent: AppIntent {
    static let title: LocalizedStringResource = "할 일 완료"
    static let description = IntentDescription("할 일을 완료합니다. 반복 일정이면 다음 회차로 넘어가요.")

    @Parameter(title: "할 일", requestValueDialog: "어떤 할 일을 완료할까요?")
    var todo: TodoEntity

    static var parameterSummary: some ParameterSummary {
        Summary("\(\.$todo) 완료")
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let store = TodoStore(container: try TodoStore.makeContainer())
        guard let item = store.todo(id: todo.id) else {
            return .result(dialog: "'\(todo.title)'을(를) 찾을 수 없어요. 이미 완료했거나 삭제됐을 수 있어요.")
        }
        guard !item.isDone else {
            return .result(dialog: "'\(item.title)'은(는) 이미 완료한 일이에요.")
        }
        let wasRecurring = item.recurrence != .none && (item.dueDate != nil || item.reminderDate != nil)
        let completed = (try? store.completeOrAdvance(item)) ?? false
        if completed {
            NotificationScheduler.cancel(id: item.id)
            return .result(dialog: "'\(item.title)'을(를) 완료했어요.")
        } else if wasRecurring {
            // 다음 회차로 굴러간 알림을 재예약한다(앱·위젯 완료 경로와 동일하게).
            if let rem = item.reminderDate, rem > .now {
                await NotificationScheduler.requestAuthorizationIfNeeded()
                NotificationScheduler.schedule(id: item.id, title: item.title,
                                               date: rem, reason: item.llmReason)
            }
            let summary = item.recurrenceSummary ?? item.recurrence.label
            return .result(dialog: "'\(item.title)'을(를) 다음 회차(\(summary))로 넘겼어요.")
        } else {
            return .result(dialog: "'\(item.title)' 상태를 바꿨어요.")
        }
    }
}

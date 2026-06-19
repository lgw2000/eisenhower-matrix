import AppIntents
import MatrixCore

/// 할 일의 마감을 N일 미룬다. 마감↔알림 간격은 유지한다.
/// 엔티티를 입력으로 받아 '할 일 찾기' → '미루기' 식 단축어 연결에 쓴다.
struct DeferTodoIntent: AppIntent {
    static let title: LocalizedStringResource = "마감 미루기"
    static let description = IntentDescription("할 일의 마감을 지정한 일수만큼 미룹니다. 알림이 있으면 같은 간격으로 함께 밀려요.")

    @Parameter(title: "할 일")
    var todo: TodoEntity

    @Parameter(title: "며칠", default: 1, inclusiveRange: (1, 365))
    var days: Int

    static var parameterSummary: some ParameterSummary {
        Summary("\(\.$todo) 마감을 \(\.$days)일 미루기")
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let store = TodoStore(container: try TodoStore.makeContainer())
        guard let item = store.todo(id: todo.id) else {
            return .result(dialog: "그 할 일을 찾을 수 없어요. 이미 삭제됐을 수 있어요.")
        }
        let step = max(1, days)
        let cal = Calendar.current

        if let due = item.dueDate {
            // 마감이 있으면 마감을 미루고, 알림이 있으면 마감↔알림 간격을 유지한다.
            guard let newDue = cal.date(byAdding: .day, value: step, to: due) else {
                return .result(dialog: "마감을 미루지 못했어요.")
            }
            if let rem = item.reminderDate {
                item.reminderDate = newDue.addingTimeInterval(rem.timeIntervalSince(due))
            }
            item.dueDate = newDue
            try store.save()
            await rescheduleReminder(item)
            let when = newDue.formatted(date: .abbreviated, time: .omitted)
            return .result(dialog: "'\(item.title)' 마감을 \(when)로 미뤘어요.")
        } else if let rem = item.reminderDate {
            // 마감 없이 알림만 있으면 알림 자체를 미룬다(가짜 마감을 만들지 않는다).
            guard let newRem = cal.date(byAdding: .day, value: step, to: rem) else {
                return .result(dialog: "알림을 미루지 못했어요.")
            }
            item.reminderDate = newRem
            try store.save()
            await rescheduleReminder(item)
            let when = newRem.formatted(date: .abbreviated, time: .shortened)
            return .result(dialog: "'\(item.title)' 알림을 \(when)로 미뤘어요.")
        } else {
            return .result(dialog: "'\(item.title)'은(는) 마감도 알림도 없어 미룰 게 없어요.")
        }
    }

    /// 미래로 옮겨진 알림을 다시 예약한다(동일 id라 기존 요청을 덮어쓴다).
    @MainActor
    private func rescheduleReminder(_ item: TodoItem) async {
        guard let rem = item.reminderDate, rem > .now else { return }
        await NotificationScheduler.requestAuthorizationIfNeeded()
        NotificationScheduler.schedule(id: item.id, title: item.title,
                                       date: rem, reason: item.llmReason)
    }
}

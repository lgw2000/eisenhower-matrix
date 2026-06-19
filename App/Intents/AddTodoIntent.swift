import AppIntents
import MatrixCore

struct AddTodoIntent: AppIntent {
    static let title: LocalizedStringResource = "할 일 추가"
    static let description = IntentDescription("D.Matrix에 할 일을 추가합니다. 사분면을 지정하지 않으면 LLM 모드 설정에 따라 자동 분류합니다.")

    @Parameter(title: "할 일", requestValueDialog: "무엇을 추가할까요?")
    var taskTitle: String

    @Parameter(title: "사분면")
    var quadrant: QuadrantAppEnum?

    @Parameter(title: "마감일")
    var dueDate: Date?

    @Parameter(title: "알림")
    var reminderDate: Date?

    @Parameter(title: "반복")
    var recurrence: RecurrenceAppEnum?

    @Parameter(title: "태그 (쉼표로 구분)")
    var tags: String?

    @Parameter(title: "메모")
    var note: String?

    static var parameterSummary: some ParameterSummary {
        Summary("\(\.$taskTitle) 추가") {
            \.$quadrant
            \.$dueDate
            \.$reminderDate
            \.$recurrence
            \.$tags
            \.$note
        }
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        guard !taskTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw $taskTitle.needsValueError("무엇을 추가할까요?")
        }
        let settings = AppSettings.shared
        let resolution = await QuadrantResolver.resolve(
            manual: quadrant?.quadrant,
            llmEnabled: settings.llmModeEnabled
        ) {
            // Siri 인텐트 실행 버짓(~10초) 안에 폴백 다이얼로그까지 보장하기 위해 8초로 제한 (스펙 §7)
            try await OllamaClient(settings: settings, timeout: 8)
                .classify(title: taskTitle, note: note ?? "", dueDate: dueDate)
        }

        let tagList = (tags ?? "")
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }

        let store = TodoStore(container: try TodoStore.makeContainer())
        let item = try store.add(title: taskTitle, quadrant: resolution.quadrant,
                                 note: note ?? "", dueDate: dueDate, reminderDate: reminderDate,
                                 tags: tagList, llmReason: resolution.reason)
        if let recurrence { item.recurrence = recurrence.recurrence }
        // 실제 분류 없이 기본 사분면으로 떨어진 경우(LLM 꺼짐·실패)는 인박스로 보낸다.
        if resolution.source == .llmDisabledDefault || resolution.source == .fallback {
            item.needsReview = true
        }
        try store.save()

        if let reminderDate, reminderDate > .now {
            await NotificationScheduler.requestAuthorizationIfNeeded()
            NotificationScheduler.schedule(id: item.id, title: item.title,
                                           date: reminderDate, reason: item.llmReason)
        }

        var extras: [String] = []
        if let dueDate { extras.append("마감 \(dueDate.formatted(date: .abbreviated, time: .omitted))") }
        if reminderDate != nil { extras.append("알림 설정") }
        if let recurrence, recurrence != .none { extras.append(recurrence.recurrence.label) }
        let suffix = extras.isEmpty ? "" : " (\(extras.joined(separator: " · ")))"

        let dialog: IntentDialog
        switch resolution.source {
        case .manual, .llmDisabledDefault:
            dialog = "'\(taskTitle)'을(를) '\(resolution.quadrant.name)'에 추가했어요.\(suffix)"
        case .llm:
            dialog = "AI가 분류해서 '\(taskTitle)'을(를) '\(resolution.quadrant.name)'에 추가했어요.\(suffix)"
        case .fallback:
            dialog = "서버 연결에 실패해서 '\(taskTitle)'을(를) '\(resolution.quadrant.name)'에 추가했어요.\(suffix)"
        }
        return .result(dialog: dialog)
    }
}

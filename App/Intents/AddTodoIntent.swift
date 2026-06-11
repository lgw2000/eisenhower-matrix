import AppIntents
import MatrixCore

struct AddTodoIntent: AppIntent {
    static let title: LocalizedStringResource = "할 일 추가"
    static let description = IntentDescription("아이젠하워 매트릭스에 할 일을 추가합니다. 사분면을 지정하지 않으면 LLM 모드 설정에 따라 자동 분류합니다.")

    @Parameter(title: "할 일", requestValueDialog: "무엇을 추가할까요?")
    var taskTitle: String

    @Parameter(title: "사분면")
    var quadrant: QuadrantAppEnum?

    static var parameterSummary: some ParameterSummary {
        Summary("\(\.$taskTitle) 추가") {
            \.$quadrant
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
                .classify(title: taskTitle, note: "", dueDate: nil)
        }

        let store = TodoStore(container: try TodoStore.makeContainer())
        try store.add(title: taskTitle, quadrant: resolution.quadrant, llmReason: resolution.reason)

        let dialog: IntentDialog
        switch resolution.source {
        case .manual, .llmDisabledDefault:
            dialog = "'\(taskTitle)'을(를) '\(resolution.quadrant.name)'에 추가했어요."
        case .llm:
            dialog = "AI가 분류해서 '\(taskTitle)'을(를) '\(resolution.quadrant.name)'에 추가했어요."
        case .fallback:
            dialog = "서버 연결에 실패해서 '\(taskTitle)'을(를) '\(resolution.quadrant.name)'에 추가했어요."
        }
        return .result(dialog: dialog)
    }
}

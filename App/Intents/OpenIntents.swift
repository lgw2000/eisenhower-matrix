import AppIntents
import MatrixCore

/// 특정 사분면 화면으로 앱을 연다. ('할 일 찾기'→'앱에서 열기' 체인이나 "계획 열어줘"에 사용)
struct OpenQuadrantIntent: AppIntent {
    static let title: LocalizedStringResource = "사분면 열기"
    static let description = IntentDescription("선택한 사분면 화면으로 앱을 엽니다.")
    static let openAppWhenRun = true

    @Parameter(title: "사분면")
    var quadrant: QuadrantAppEnum

    static var parameterSummary: some ParameterSummary {
        Summary("\(\.$quadrant) 열기")
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        AppNavigator.shared.request(.quadrant(quadrant.quadrant))
        return .result()
    }
}

/// 특정 할 일이 속한 사분면으로 앱을 연다. ('할 일 찾기' 결과를 앱에서 바로 열기)
struct OpenTodoIntent: AppIntent {
    static let title: LocalizedStringResource = "할 일 열기"
    static let description = IntentDescription("선택한 할 일이 있는 화면으로 앱을 엽니다.")
    static let openAppWhenRun = true

    @Parameter(title: "할 일", requestValueDialog: "어떤 할 일을 열까요?")
    var todo: TodoEntity

    static var parameterSummary: some ParameterSummary {
        Summary("\(\.$todo) 열기")
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        AppNavigator.shared.request(.item(todo.id))
        return .result()
    }
}

/// 인박스(분류 대기) 리뷰 화면으로 앱을 연다.
struct OpenInboxIntent: AppIntent {
    static let title: LocalizedStringResource = "인박스 열기"
    static let description = IntentDescription("분류 대기 중인 할 일을 정리하는 리뷰 화면을 엽니다.")
    static let openAppWhenRun = true

    static var parameterSummary: some ParameterSummary {
        Summary("인박스 열기")
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        AppNavigator.shared.request(.inbox)
        return .result()
    }
}

/// 오늘 집중 화면으로 앱을 연다.
struct OpenTodayIntent: AppIntent {
    static let title: LocalizedStringResource = "오늘 화면 열기"
    static let description = IntentDescription("오늘 집중할 일 화면으로 앱을 엽니다.")
    static let openAppWhenRun = true

    static var parameterSummary: some ParameterSummary {
        Summary("오늘 화면 열기")
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        AppNavigator.shared.request(.today)
        return .result()
    }
}

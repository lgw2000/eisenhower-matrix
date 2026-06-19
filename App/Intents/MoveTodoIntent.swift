import AppIntents
import MatrixCore

/// 할 일을 다른 사분면으로 옮긴다. 인박스(분류 대기) 항목이면 분류 완료로 표시한다.
struct MoveTodoIntent: AppIntent {
    static let title: LocalizedStringResource = "사분면 이동"
    static let description = IntentDescription("할 일을 다른 사분면으로 옮깁니다. 인박스 항목은 분류 완료로 처리돼요.")

    @Parameter(title: "할 일")
    var todo: TodoEntity

    @Parameter(title: "옮길 사분면")
    var quadrant: QuadrantAppEnum

    static var parameterSummary: some ParameterSummary {
        Summary("\(\.$todo)을(를) \(\.$quadrant)으로 이동")
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let store = TodoStore(container: try TodoStore.makeContainer())
        guard let item = store.todo(id: todo.id) else {
            return .result(dialog: "그 할 일을 찾을 수 없어요. 이미 삭제됐을 수 있어요.")
        }
        let target = quadrant.quadrant
        guard item.quadrant != target else {
            return .result(dialog: "'\(item.title)'은(는) 이미 '\(target.name)'에 있어요.")
        }
        // 인박스에서 사분면으로 옮기면 분류 완료. move() 전에 꺼서 단일 저장으로 끝낸다.
        item.needsReview = false
        try store.move(item, to: target)
        return .result(dialog: "'\(item.title)'을(를) '\(target.name)'으로 옮겼어요.")
    }
}

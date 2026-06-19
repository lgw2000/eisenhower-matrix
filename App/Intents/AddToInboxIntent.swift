import AppIntents
import MatrixCore

/// 사분면을 정하지 않고 인박스에 빠르게 담는다. 나중에 리뷰에서 분류.
struct AddToInboxIntent: AppIntent {
    static let title: LocalizedStringResource = "인박스에 담기"
    static let description = IntentDescription("사분면을 정하지 않고 인박스에 빠르게 담습니다. 나중에 리뷰에서 분류하세요.")

    @Parameter(title: "할 일", requestValueDialog: "무엇을 담을까요?")
    var taskTitle: String

    static var parameterSummary: some ParameterSummary {
        Summary("\(\.$taskTitle) 인박스에 담기")
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let t = taskTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { throw $taskTitle.needsValueError("무엇을 담을까요?") }
        let store = TodoStore(container: try TodoStore.makeContainer())
        let item = try store.add(title: t, quadrant: .q2)
        item.needsReview = true
        try store.save()
        return .result(dialog: "'\(t)'을(를) 인박스에 담았어요. 나중에 리뷰에서 분류하세요.")
    }
}

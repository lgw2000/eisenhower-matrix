import AppIntents
import MatrixCore

/// 오늘 집중할 일(지난 일 · 오늘 마감 · 즉시 실행)을 알려준다.
struct GetTodayIntent: AppIntent {
    static let title: LocalizedStringResource = "오늘 할 일"
    static let description = IntentDescription("지난 일·오늘 마감·즉시 실행을 모아 알려줍니다.")

    static var parameterSummary: some ParameterSummary {
        Summary("오늘 할 일 보기")
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog & ShowsSnippetView {
        let store = TodoStore(container: try TodoStore.makeContainer())
        let all = store.incompleteTodos()   // 전 사분면, 우선순위 정렬
        let cal = Calendar.current
        let overdue = all.filter { $0.isOverdue() }
        let today = all.filter { item in
            guard let d = item.dueDate else { return false }
            return cal.isDateInToday(d)
        }
        let shownIDs = Set((overdue + today).map(\.id))
        let q1 = all.filter { $0.quadrant == .q1 && !shownIDs.contains($0.id) }
        let focus = overdue + today + q1
        let snaps = focus.prefix(5).map(TodoSnapshot.init)

        guard !focus.isEmpty else {
            return .result(dialog: "오늘 집중할 일이 없어요. 여유로운 하루예요!",
                           view: TodoSnippetView(items: []))
        }
        var parts: [String] = []
        if !overdue.isEmpty { parts.append("지난 일 \(overdue.count)") }
        if !today.isEmpty { parts.append("오늘 마감 \(today.count)") }
        if !q1.isEmpty { parts.append("즉시 실행 \(q1.count)") }
        let head = parts.isEmpty ? "오늘 집중할 일 \(focus.count)개" : parts.joined(separator: ", ")
        let titles = snaps.map(\.title).joined(separator: ", ")
        return .result(dialog: "\(head). \(titles)",
                       view: TodoSnippetView(items: Array(snaps)))
    }
}

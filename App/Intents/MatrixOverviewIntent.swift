import AppIntents
import MatrixCore

/// 매트릭스 현황을 음성으로 요약한다 — 사분면별 남은 개수 + 다음 할 일.
struct MatrixOverviewIntent: AppIntent {
    static let title: LocalizedStringResource = "매트릭스 현황"
    static let description = IntentDescription("사분면별 남은 할 일 개수와 다음 할 일을 알려줍니다.")

    static var parameterSummary: some ParameterSummary {
        Summary("매트릭스 현황 보기")
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog & ShowsSnippetView {
        let snapshot = MatrixSnapshot.load()
        let total = Quadrant.allCases.reduce(0) { $0 + snapshot.count(for: $1) }
        guard total > 0 else {
            return .result(dialog: "남은 할 일이 없어요. 매트릭스가 깨끗해요!",
                           view: TodoSnippetView(items: []))
        }
        let counts = Quadrant.allCases
            .map { "\($0.name) \(snapshot.count(for: $0))" }
            .joined(separator: ", ")
        var dialog = "남은 할 일 \(total)개 — \(counts)."
        if let next = snapshot.nextUp {
            dialog += " 다음 할 일은 '\(next.title)'예요."
        }

        // 스니펫: 다음 할 일 + 즉시 실행(Q1) 상위를 합쳐 최대 5개.
        var items: [TodoSnapshot] = []
        if let next = snapshot.nextUp { items.append(next) }
        for t in snapshot.top(for: .q1) where !items.contains(where: { $0.id == t.id }) {
            items.append(t)
        }
        return .result(dialog: "\(dialog)", view: TodoSnippetView(items: Array(items.prefix(5))))
    }
}

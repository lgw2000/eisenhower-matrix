import AppIntents
import MatrixCore
import SwiftUI

/// 사분면·마감 기준·태그로 할 일을 찾아 엔티티 배열로 돌려준다.
/// 반환값이 [TodoEntity]라 단축어에서 '각 항목 반복', '완료 처리' 등 다음 액션으로 바로 연결된다(파워유저 빌딩블록).
struct FindTodosIntent: AppIntent {
    static let title: LocalizedStringResource = "할 일 찾기"
    static let description = IntentDescription("사분면·마감 기준·태그로 할 일을 찾습니다. 결과를 다른 단축어 동작으로 넘길 수 있어요.")

    @Parameter(title: "사분면")
    var quadrant: QuadrantAppEnum?

    @Parameter(title: "마감 기준", default: .all)
    var dateFilter: TodoDateFilterAppEnum

    @Parameter(title: "태그")
    var tag: String?

    @Parameter(title: "완료 포함", default: false)
    var includeDone: Bool

    @Parameter(title: "최대 개수", default: 25, inclusiveRange: (1, 100))
    var limit: Int

    static var parameterSummary: some ParameterSummary {
        Summary("\(\.$dateFilter) 할 일 찾기") {
            \.$quadrant
            \.$tag
            \.$includeDone
            \.$limit
        }
    }

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<[TodoEntity]> & ProvidesDialog & ShowsSnippetView {
        let store = TodoStore(container: try TodoStore.makeContainer())
        var items = includeDone ? store.allTodos(in: quadrant?.quadrant)
                                : store.incompleteTodos(in: quadrant?.quadrant)

        items = items.filter { Self.matchesDate($0, filter: dateFilter) }

        if let tag = tag?.trimmingCharacters(in: .whitespacesAndNewlines), !tag.isEmpty {
            items = items.filter { item in
                item.tags.contains { $0.localizedCaseInsensitiveContains(tag) }
            }
        }

        let limited = Array(items.prefix(max(1, limit)))
        let entities = limited.map(TodoEntity.init)
        let snaps = limited.prefix(5).map(TodoSnapshot.init)

        guard !entities.isEmpty else {
            return .result(value: [],
                           dialog: "조건에 맞는 할 일이 없어요.",
                           view: TodoSnippetView(items: []))
        }
        let titles = snaps.map(\.title).joined(separator: ", ")
        let more = entities.count > snaps.count ? " 외 \(entities.count - snaps.count)개" : ""
        return .result(value: entities,
                       dialog: "\(entities.count)개 찾았어요. \(titles)\(more)",
                       view: TodoSnippetView(items: Array(snaps)))
    }

    /// 마감 기준 필터 평가. now는 호출 시점 1회만 계산해 일관성 유지.
    private static func matchesDate(_ item: TodoItem, filter: TodoDateFilterAppEnum, now: Date = .now) -> Bool {
        let cal = Calendar.current
        switch filter {
        case .all:
            return true
        case .overdue:
            // 완료 여부는 소스(allTodos/incompleteTodos)에서 이미 거르므로 여기선 '지난 마감'만 본다.
            // (isOverdue()는 완료 항목을 무조건 제외해 '완료 포함 + 마감 지남' 조합이 항상 비던 문제 해결.)
            guard let d = item.dueDate else { return false }
            return d < cal.startOfDay(for: now)
        case .today:
            guard let d = item.dueDate else { return false }
            return cal.isDateInToday(d)
        case .week:
            guard let d = item.dueDate else { return false }
            let start = cal.startOfDay(for: now)
            guard let end = cal.date(byAdding: .day, value: 7, to: start) else { return false }
            return d >= start && d < end
        case .scheduled:
            return item.dueDate != nil
        case .unscheduled:
            return item.dueDate == nil
        }
    }
}

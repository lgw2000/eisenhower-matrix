import AppIntents
import MatrixCore

/// Siri·단축어에서 개별 할 일을 1급 객체로 다루기 위한 엔티티.
/// 완료·미루기·이동 인텐트의 입력으로 연결하거나, 단축어 자동화의 변수(제목·마감일·태그 등)로 쓸 수 있다.
struct TodoEntity: AppEntity, Identifiable {
    let id: UUID

    @Property(title: "제목")
    var title: String

    @Property(title: "사분면")
    var quadrant: QuadrantAppEnum

    @Property(title: "마감일")
    var dueDate: Date?

    @Property(title: "마감 지남")
    var isOverdue: Bool

    @Property(title: "완료됨")
    var isDone: Bool

    @Property(title: "태그")
    var tags: [String]

    init(_ item: TodoItem) {
        id = item.id
        title = item.title
        quadrant = QuadrantAppEnum(rawValue: item.quadrant.rawValue) ?? .q2
        dueDate = item.dueDate
        isOverdue = item.isOverdue()
        isDone = item.isDone
        tags = item.tags
    }

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "할 일"
    static let defaultQuery = TodoEntityQuery()

    var displayRepresentation: DisplayRepresentation {
        var parts: [String] = [quadrant.quadrant.name]
        if isDone {
            parts.append("완료")
        } else if isOverdue {
            parts.append("지남")
        } else if let dueDate {
            parts.append(dueDate.formatted(date: .abbreviated, time: .omitted))
        }
        return DisplayRepresentation(
            title: "\(title)",
            subtitle: "\(parts.joined(separator: " · "))"
        )
    }
}

/// 할 일 엔티티를 id·검색어로 해소(resolve)한다.
/// - `entities(for:)`: 단축어가 저장한 id로 다시 찾기.
/// - `entities(matching:)`: 음성/타이핑한 제목으로 매칭(여러 개면 Siri가 되묻기).
/// - `suggestedEntities()`: 매개변수 입력 시 추천 목록.
struct TodoEntityQuery: EntityStringQuery {
    @MainActor
    func entities(for identifiers: [UUID]) async throws -> [TodoEntity] {
        let store = TodoStore(container: try TodoStore.makeContainer())
        return identifiers.compactMap { store.todo(id: $0).map(TodoEntity.init) }
    }

    @MainActor
    func entities(matching string: String) async throws -> [TodoEntity] {
        let store = TodoStore(container: try TodoStore.makeContainer())
        let query = string.trimmingCharacters(in: .whitespacesAndNewlines)
        // 완료 항목까지 검색하되 미완료를 앞에 둔다 — 완료한 일도 이동/열기로 다룰 수 있게.
        let items = store.allTodos()
        let matched = query.isEmpty ? items : items.filter { $0.title.localizedCaseInsensitiveContains(query) }
        return Self.incompleteFirst(matched).prefix(12).map(TodoEntity.init)
    }

    @MainActor
    func suggestedEntities() async throws -> [TodoEntity] {
        let store = TodoStore(container: try TodoStore.makeContainer())
        return Self.incompleteFirst(store.allTodos()).prefix(12).map(TodoEntity.init)
    }

    /// 그룹 내 정렬(우선순위/표시순)은 유지한 채 미완료를 완료보다 앞으로 보낸다.
    private static func incompleteFirst(_ items: [TodoItem]) -> [TodoItem] {
        items.filter { !$0.isDone } + items.filter { $0.isDone }
    }
}

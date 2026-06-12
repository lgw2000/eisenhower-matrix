import Foundation
import Observation
import SwiftData
import os
#if os(iOS)
import WidgetKit
#endif

@MainActor
@Observable
public final class TodoStore {
    public let container: ModelContainer
    private var context: ModelContext { container.mainContext }

    public init(container: ModelContainer) {
        self.container = container
    }

    /// App Group 컨테이너(기본) 또는 인메모리(테스트) 컨테이너 생성.
    /// nonisolated: 위젯 TimelineProvider 등 어떤 스레드에서든 호출 가능.
    public nonisolated static func makeContainer(inMemory: Bool = false) throws -> ModelContainer {
        let schema = Schema([TodoItem.self])
        let config: ModelConfiguration
        if inMemory {
            config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        } else if FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: AppGroup.id) != nil {
            // App Group 권한이 있을 때만 shared container 사용
            config = ModelConfiguration(schema: schema, groupContainer: .identifier(AppGroup.id))
        } else {
            // 시뮬레이터 비서명 환경 등 App Group 접근 불가 시 기본 경로 사용
            Logger(subsystem: "com.gunwoo.eisenhower", category: "store")
                .fault("App Group \(AppGroup.id, privacy: .public) 사용 불가 — 로컬 저장소로 폴백. 위젯과 데이터가 공유되지 않습니다.")
            config = ModelConfiguration(schema: schema)
        }
        return try ModelContainer(for: schema, configurations: [config])
    }

    @discardableResult
    public func add(title: String,
                    quadrant: Quadrant,
                    note: String = "",
                    dueDate: Date? = nil,
                    reminderDate: Date? = nil,
                    tags: [String] = [],
                    llmReason: String? = nil) throws -> TodoItem {
        let item = TodoItem(title: title, quadrant: quadrant, note: note,
                            dueDate: dueDate, reminderDate: reminderDate,
                            tags: tags, llmReason: llmReason)
        context.insert(item)
        try save()
        return item
    }

    public func toggleDone(_ item: TodoItem) throws {
        item.isDone.toggle()
        item.completedAt = item.isDone ? .now : nil
        try save()
    }

    @discardableResult
    public func toggleDone(id: UUID) throws -> TodoItem? {
        let descriptor = FetchDescriptor<TodoItem>(predicate: #Predicate { $0.id == id })
        guard let item = try context.fetch(descriptor).first else { return nil }
        try toggleDone(item)
        return item
    }

    public func delete(_ item: TodoItem) throws {
        context.delete(item)
        try save()
    }

    /// id로 항목 조회 (알림 액션·딥링크·드래그에서 사용).
    public func todo(id: UUID) -> TodoItem? {
        let descriptor = FetchDescriptor<TodoItem>(predicate: #Predicate { $0.id == id })
        return (try? context.fetch(descriptor))?.first
    }

    /// 사분면 이동 (드래그&드롭·승격 제안에서 사용).
    public func move(_ item: TodoItem, to quadrant: Quadrant) throws {
        item.quadrant = quadrant
        try save()
    }

    public func incompleteTodos(in quadrant: Quadrant? = nil) -> [TodoItem] {
        let descriptor = FetchDescriptor<TodoItem>(predicate: #Predicate { !$0.isDone })
        let items = (try? context.fetch(descriptor)) ?? []
        if let quadrant {
            return TodoSorting.displayOrder(items.filter { $0.quadrant == quadrant })
        }
        return TodoSorting.priorityOrder(items)
    }

    /// 변경 저장 + 위젯 갱신. 편집 화면에서 모델을 직접 수정한 뒤에도 호출한다.
    public func save() throws {
        try context.save()
        reloadWidgets()
    }

    private func reloadWidgets() {
        #if os(iOS)
        WidgetCenter.shared.reloadAllTimelines()
        #endif
    }
}

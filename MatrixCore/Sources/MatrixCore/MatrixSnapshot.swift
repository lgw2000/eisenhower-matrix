import Foundation
import SwiftData

/// 위젯·인텐트에서 쓰는 불변 표시용 항목.
public struct TodoSnapshot: Identifiable, Hashable, Sendable {
    public let id: UUID
    public let title: String
    public let quadrant: Quadrant
    public let dueDate: Date?
    public let isPinned: Bool
    public let isRecurring: Bool
    public let subtaskTotal: Int
    public let subtaskDone: Int

    public init(item: TodoItem) {
        self.id = item.id
        self.title = item.title
        self.quadrant = item.quadrant
        self.dueDate = item.dueDate
        self.isPinned = item.pinnedAt != nil
        self.isRecurring = item.recurrence != .none
        self.subtaskTotal = item.subtasks.count
        self.subtaskDone = item.subtasks.filter(\.isDone).count
    }
}

/// 매트릭스 전체의 읽기 전용 스냅샷 (미완료 항목 기준).
public struct MatrixSnapshot: Sendable {
    public let counts: [Quadrant: Int]
    public let top: [Quadrant: [TodoSnapshot]]
    public let nextUp: TodoSnapshot?

    public init(items: [TodoItem]) {
        let incomplete = items.filter { !$0.isDone }
        var counts: [Quadrant: Int] = [:]
        var top: [Quadrant: [TodoSnapshot]] = [:]
        for q in Quadrant.allCases {
            let qItems = TodoSorting.displayOrder(incomplete.filter { $0.quadrant == q })
            counts[q] = qItems.count
            top[q] = qItems.prefix(3).map(TodoSnapshot.init)
        }
        self.counts = counts
        self.top = top
        self.nextUp = TodoSorting.priorityOrder(incomplete).first.map(TodoSnapshot.init)
    }

    public func count(for quadrant: Quadrant) -> Int { counts[quadrant] ?? 0 }
    public func top(for quadrant: Quadrant) -> [TodoSnapshot] { top[quadrant] ?? [] }

    public static let empty = MatrixSnapshot(items: [])

    /// 위젯 갤러리 미리보기용 샘플.
    public static var placeholder: MatrixSnapshot {
        MatrixSnapshot(items: [
            TodoItem(title: "보고서 마감", quadrant: .q1, dueDate: .now),
            TodoItem(title: "운동 계획 세우기", quadrant: .q2),
            TodoItem(title: "회의 일정 조율", quadrant: .q3),
            TodoItem(title: "SNS 둘러보기", quadrant: .q4)
        ])
    }

    /// App Group 컨테이너에서 직접 읽는다 (위젯 TimelineProvider용, 어떤 스레드에서든 호출 가능).
    public static func load() -> MatrixSnapshot {
        guard let container = try? TodoStore.makeContainer() else { return .empty }
        let context = ModelContext(container)
        let items = (try? context.fetch(FetchDescriptor<TodoItem>())) ?? []
        return MatrixSnapshot(items: items)
    }
}

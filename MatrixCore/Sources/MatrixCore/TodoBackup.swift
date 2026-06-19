import Foundation

/// 백업/복원용 직렬화 표현 (@Model 은 Codable 이 아니므로 DTO로 변환).
public struct TodoDTO: Codable, Sendable {
    public var id: UUID
    public var title: String
    public var quadrantRaw: Int
    public var isDone: Bool
    public var completedAt: Date?
    public var note: String
    public var dueDate: Date?
    public var reminderDate: Date?
    public var tags: [String]
    public var createdAt: Date
    public var llmReason: String?
    public var sortIndex: Int?
    public var pinnedAt: Date?
    public var recurrenceRaw: String
    public var recurrenceInterval: Int
    public var recurrenceEndDate: Date?
    public var subtasks: [Subtask]
    public var needsReview: Bool
    public var wasAutoPromoted: Bool
    public var delegatee: String
    public var followUpDate: Date?

    public init(_ item: TodoItem) {
        id = item.id; title = item.title; quadrantRaw = item.quadrantRaw
        isDone = item.isDone; completedAt = item.completedAt; note = item.note
        dueDate = item.dueDate; reminderDate = item.reminderDate; tags = item.tags
        createdAt = item.createdAt; llmReason = item.llmReason; sortIndex = item.sortIndex
        pinnedAt = item.pinnedAt; recurrenceRaw = item.recurrenceRaw
        recurrenceInterval = item.recurrenceInterval; recurrenceEndDate = item.recurrenceEndDate
        subtasks = item.subtasks; needsReview = item.needsReview
        wasAutoPromoted = item.wasAutoPromoted; delegatee = item.delegatee; followUpDate = item.followUpDate
    }

    public func makeItem() -> TodoItem {
        let item = TodoItem(title: title,
                            quadrant: Quadrant(rawValue: quadrantRaw) ?? .q2,
                            note: note, dueDate: dueDate, reminderDate: reminderDate,
                            tags: tags, llmReason: llmReason, sortIndex: sortIndex,
                            pinnedAt: pinnedAt,
                            recurrence: Recurrence(rawValue: recurrenceRaw) ?? .none,
                            recurrenceInterval: recurrenceInterval, recurrenceEndDate: recurrenceEndDate,
                            subtasks: subtasks, needsReview: needsReview,
                            wasAutoPromoted: wasAutoPromoted,
                            delegatee: delegatee, followUpDate: followUpDate,
                            createdAt: createdAt)
        item.id = id
        item.isDone = isDone
        item.completedAt = completedAt
        return item
    }
}

public struct TodoBackup: Codable, Sendable {
    public var version: Int
    public var exportedAt: Date
    public var todos: [TodoDTO]

    public init(version: Int = 1, exportedAt: Date, todos: [TodoDTO]) {
        self.version = version
        self.exportedAt = exportedAt
        self.todos = todos
    }
}

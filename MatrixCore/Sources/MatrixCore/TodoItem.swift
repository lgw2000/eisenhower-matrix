import Foundation
import SwiftData

@Model
public final class TodoItem {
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

    /// 손상된 rawValue는 Q2(계획)로 안전하게 매핑한다.
    public var quadrant: Quadrant {
        get { Quadrant(rawValue: quadrantRaw) ?? .q2 }
        set { quadrantRaw = newValue.rawValue }
    }

    public init(title: String,
                quadrant: Quadrant,
                note: String = "",
                dueDate: Date? = nil,
                reminderDate: Date? = nil,
                tags: [String] = [],
                llmReason: String? = nil,
                createdAt: Date = .now) {
        self.id = UUID()
        self.title = title
        self.quadrantRaw = quadrant.rawValue
        self.isDone = false
        self.completedAt = nil
        self.note = note
        self.dueDate = dueDate
        self.reminderDate = reminderDate
        self.tags = tags
        self.createdAt = createdAt
        self.llmReason = llmReason
    }
}

public extension TodoItem {
    /// 마감일이 오늘 이전이고 아직 미완료면 true (마감 = 날짜 단위).
    func isOverdue(now: Date = .now) -> Bool {
        guard let dueDate, !isDone else { return false }
        return dueDate < Calendar.current.startOfDay(for: now)
    }
}

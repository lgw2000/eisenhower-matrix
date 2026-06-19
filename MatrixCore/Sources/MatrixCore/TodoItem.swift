import Foundation
import SwiftData

/// 반복 주기.
public enum Recurrence: String, Codable, CaseIterable, Sendable {
    case none, daily, weekly, monthly, yearly

    public var label: String {
        switch self {
        case .none: return "반복 안 함"
        case .daily: return "매일"
        case .weekly: return "매주"
        case .monthly: return "매월"
        case .yearly: return "매년"
        }
    }

    /// 간격(N)과 함께 쓰는 단위 명칭. 예: 2"주"마다.
    public var unitWord: String {
        switch self {
        case .none: return ""
        case .daily: return "일"
        case .weekly: return "주"
        case .monthly: return "개월"
        case .yearly: return "년"
        }
    }

    /// 다음 회차로 넘길 때 더할 달력 단위.
    public var component: Calendar.Component? {
        switch self {
        case .none: return nil
        case .daily: return .day
        case .weekly: return .weekOfYear
        case .monthly: return .month
        case .yearly: return .year
        }
    }
}

/// 하위 작업(체크리스트 항목). Codable 값 타입으로 TodoItem 안에 저장된다.
public struct Subtask: Codable, Hashable, Identifiable, Sendable {
    public var id: UUID
    public var title: String
    public var isDone: Bool

    public init(id: UUID = UUID(), title: String, isDone: Bool = false) {
        self.id = id
        self.title = title
        self.isDone = isDone
    }
}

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
    /// 수동 정렬 순서. nil = 아직 수동 정렬 안 함(마감일·생성순 자동). 드래그 재정렬 시 0,1,2…로 채운다.
    public var sortIndex: Int?
    /// 상단 고정 시각. nil = 미고정. 고정된 항목은 목록 최상단에 표시된다.
    public var pinnedAt: Date?
    /// 반복 주기 rawValue (기본 none).
    public var recurrenceRaw: String = Recurrence.none.rawValue
    /// 반복 간격 N (예: 2 → 2주마다). 기본 1.
    public var recurrenceInterval: Int = 1
    /// 반복 종료일. 이 날짜를 넘기면 반복을 끝내고 완료 처리. nil = 무한 반복.
    public var recurrenceEndDate: Date?
    /// 하위 작업 목록.
    public var subtasks: [Subtask] = []
    /// 분류 대기(인박스) 여부. true면 아직 사분면을 확정하지 않은 빠른 캡처 항목 → 리뷰에서 분류.
    public var needsReview: Bool = false
    /// 마감 임박으로 Q1에 자동 승격된 적이 있는지. true면 다시 자동 승격하지 않는다(사용자 수동 변경 존중).
    public var wasAutoPromoted: Bool = false
    /// 위임 대상(Q3 '위임'). 비어 있으면 미지정.
    public var delegatee: String = ""
    /// 위임 팔로업 알림 날짜. nil = 없음.
    public var followUpDate: Date?

    /// 손상된 rawValue는 Q2(계획)로 안전하게 매핑한다.
    public var quadrant: Quadrant {
        get { Quadrant(rawValue: quadrantRaw) ?? .q2 }
        set { quadrantRaw = newValue.rawValue }
    }

    public var recurrence: Recurrence {
        get { Recurrence(rawValue: recurrenceRaw) ?? .none }
        set { recurrenceRaw = newValue.rawValue }
    }

    public init(title: String,
                quadrant: Quadrant,
                note: String = "",
                dueDate: Date? = nil,
                reminderDate: Date? = nil,
                tags: [String] = [],
                llmReason: String? = nil,
                sortIndex: Int? = nil,
                pinnedAt: Date? = nil,
                recurrence: Recurrence = .none,
                recurrenceInterval: Int = 1,
                recurrenceEndDate: Date? = nil,
                subtasks: [Subtask] = [],
                needsReview: Bool = false,
                wasAutoPromoted: Bool = false,
                delegatee: String = "",
                followUpDate: Date? = nil,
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
        self.sortIndex = sortIndex
        self.pinnedAt = pinnedAt
        self.recurrenceRaw = recurrence.rawValue
        self.recurrenceInterval = recurrenceInterval
        self.recurrenceEndDate = recurrenceEndDate
        self.subtasks = subtasks
        self.needsReview = needsReview
        self.wasAutoPromoted = wasAutoPromoted
        self.delegatee = delegatee
        self.followUpDate = followUpDate
    }
}

public extension TodoItem {
    /// 마감일이 오늘 이전이고 아직 미완료면 true (마감 = 날짜 단위).
    func isOverdue(now: Date = .now) -> Bool {
        guard let dueDate, !isDone else { return false }
        return dueDate < Calendar.current.startOfDay(for: now)
    }

    /// 완료한 하위 작업 수 / 전체. 하위 작업이 없으면 nil.
    var subtaskProgress: (done: Int, total: Int)? {
        guard !subtasks.isEmpty else { return nil }
        return (subtasks.filter(\.isDone).count, subtasks.count)
    }

    /// 사람이 읽는 반복 요약. 예: "매주", "2주마다". 반복 없으면 nil.
    var recurrenceSummary: String? {
        guard recurrence != .none else { return nil }
        let n = max(1, recurrenceInterval)
        return n <= 1 ? recurrence.label : "\(n)\(recurrence.unitWord)마다"
    }
}

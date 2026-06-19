import Foundation

public enum TodoSorting {
    /// 고정(pinnedAt) 최상단 → 수동 정렬(sortIndex) → 마감일 오름차순 → 마감일 없으면 생성순.
    /// sortIndex 가 nil 인 항목(수동 정렬 전·신규)은 뒤로 보내 기존 자동 정렬 동작을 유지한다.
    public static func displayOrder(_ items: [TodoItem]) -> [TodoItem] {
        items.sorted { a, b in
            // 1) 고정된 항목을 최상단으로, 고정끼리는 먼저 고정한 순서
            let ap = a.pinnedAt, bp = b.pinnedAt
            if (ap != nil) != (bp != nil) { return ap != nil }
            if let ap, let bp, ap != bp { return ap < bp }
            // 2) 수동 정렬
            let ai = a.sortIndex ?? Int.max
            let bi = b.sortIndex ?? Int.max
            if ai != bi { return ai < bi }
            switch (a.dueDate, b.dueDate) {
            case let (l?, r?) where l != r:
                return l < r
            case (.some, nil):
                return true
            case (nil, .some):
                return false
            default:
                return a.createdAt < b.createdAt
            }
        }
    }

    /// 사분면 우선순위(Q1→Q4), 사분면 안에서는 displayOrder.
    public static func priorityOrder(_ items: [TodoItem]) -> [TodoItem] {
        Quadrant.allCases.flatMap { q in
            displayOrder(items.filter { $0.quadrant == q })
        }
    }
}

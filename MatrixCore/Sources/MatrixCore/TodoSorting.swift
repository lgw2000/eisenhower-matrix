import Foundation

public enum TodoSorting {
    /// 마감일 오름차순, 마감일 없는 항목은 뒤에 생성순.
    public static func displayOrder(_ items: [TodoItem]) -> [TodoItem] {
        items.sorted { a, b in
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

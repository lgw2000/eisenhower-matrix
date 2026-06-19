import AppIntents

/// 할 일 찾기에서 쓰는 마감일 기준 필터.
enum TodoDateFilterAppEnum: String, AppEnum {
    case all          // 전체
    case overdue      // 마감 지남
    case today        // 오늘 마감
    case week         // 이번 주 안(오늘 포함 7일)
    case scheduled    // 마감일 있는 것만
    case unscheduled  // 마감일 없는 것만

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "마감 기준"

    static let caseDisplayRepresentations: [TodoDateFilterAppEnum: DisplayRepresentation] = [
        .all: "전체",
        .overdue: "마감 지남",
        .today: "오늘 마감",
        .week: "이번 주",
        .scheduled: "마감일 있음",
        .unscheduled: "마감일 없음"
    ]
}

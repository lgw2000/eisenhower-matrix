import AppIntents
import MatrixCore

enum QuadrantAppEnum: Int, AppEnum {
    case q1 = 1
    case q2 = 2
    case q3 = 3
    case q4 = 4

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "사분면"

    static let caseDisplayRepresentations: [QuadrantAppEnum: DisplayRepresentation] = [
        .q1: "즉시 실행 (긴급하고 중요)",
        .q2: "계획 (중요)",
        .q3: "위임 (긴급)",
        .q4: "제거 (긴급·중요 아님)"
    ]

    var quadrant: Quadrant {
        Quadrant(rawValue: rawValue) ?? .q2
    }
}

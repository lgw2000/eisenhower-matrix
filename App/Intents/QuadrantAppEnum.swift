import AppIntents
import MatrixCore

enum QuadrantAppEnum: Int, AppEnum {
    case q1 = 1
    case q2 = 2
    case q3 = 3
    case q4 = 4

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "사분면"

    // 제목은 짧게(Siri 음성 인식·매칭에 유리), 부제로 설명 — 단축어 피커에선 둘 다 표시.
    static let caseDisplayRepresentations: [QuadrantAppEnum: DisplayRepresentation] = [
        .q1: DisplayRepresentation(title: "즉시 실행", subtitle: "긴급하고 중요"),
        .q2: DisplayRepresentation(title: "계획", subtitle: "중요"),
        .q3: DisplayRepresentation(title: "위임", subtitle: "긴급"),
        .q4: DisplayRepresentation(title: "제거", subtitle: "긴급·중요 아님")
    ]

    var quadrant: Quadrant {
        Quadrant(rawValue: rawValue) ?? .q2
    }
}

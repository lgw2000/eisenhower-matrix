import AppIntents
import MatrixCore

enum RecurrenceAppEnum: String, AppEnum {
    case none, daily, weekly, monthly, yearly

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "반복"

    static let caseDisplayRepresentations: [RecurrenceAppEnum: DisplayRepresentation] = [
        .none: "반복 안 함",
        .daily: "매일",
        .weekly: "매주",
        .monthly: "매월",
        .yearly: "매년"
    ]

    var recurrence: Recurrence {
        Recurrence(rawValue: rawValue) ?? .none
    }
}

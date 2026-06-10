import Foundation

public enum ClassifierPrompt {
    public static let system = """
    너는 아이젠하워 매트릭스 분류 도우미다. 주어진 할 일을 아래 기준으로 분류한다.
    1: 긴급하고 중요함 (즉시 실행) — 마감 임박, 위기, 책임·목표에 직결
    2: 중요하지만 긴급하지 않음 (계획) — 장기 목표, 자기계발, 관계, 예방, 건강
    3: 긴급하지만 중요하지 않음 (위임) — 타인의 요청, 일부 회의·연락, 사소하지만 급한 일
    4: 긴급하지도 중요하지도 않음 (제거) — 시간 낭비, 불필요한 활동
    반드시 다음 형식의 JSON으로만 답한다: {"quadrant": 1~4 사이의 정수, "reason": "한 문장 이유(한국어)"}
    """

    public static func user(title: String, note: String, dueDate: Date?, now: Date = .now) -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        var lines = ["오늘 날짜: \(formatter.string(from: now))", "할 일 제목: \(title)"]
        if !note.isEmpty {
            lines.append("메모: \(note)")
        }
        if let dueDate {
            lines.append("마감일: \(formatter.string(from: dueDate))")
        }
        return lines.joined(separator: "\n")
    }
}

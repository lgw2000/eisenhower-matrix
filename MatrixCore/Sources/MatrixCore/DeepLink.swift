import Foundation

/// 위젯·알림에서 앱 화면으로 진입하는 딥링크. 스킴: eisenhower://
public enum DeepLink: Equatable, Sendable {
    case quadrant(Quadrant)
    case item(UUID)
    case inbox
    case review
    case today

    public init?(url: URL) {
        guard url.scheme == "eisenhower" else { return nil }
        switch url.host() {
        case "quadrant":
            guard let raw = Int(url.lastPathComponent),
                  let q = Quadrant(rawValue: raw) else { return nil }
            self = .quadrant(q)
        case "item":
            guard let id = UUID(uuidString: url.lastPathComponent) else { return nil }
            self = .item(id)
        case "inbox":
            self = .inbox
        case "review":
            self = .review
        case "today":
            self = .today
        default:
            return nil
        }
    }

    public static func quadrantURL(_ q: Quadrant) -> URL {
        URL(string: "eisenhower://quadrant/\(q.rawValue)")!
    }
}

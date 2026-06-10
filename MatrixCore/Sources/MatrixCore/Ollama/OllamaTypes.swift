import Foundation

public struct QuadrantSuggestion: Equatable, Sendable {
    public let quadrant: Quadrant
    public let reason: String

    public init(quadrant: Quadrant, reason: String) {
        self.quadrant = quadrant
        self.reason = reason
    }
}

public enum OllamaError: LocalizedError, Equatable {
    case invalidURL
    case modelNotSet
    case serverError(Int)
    case invalidResponse

    public var errorDescription: String? {
        switch self {
        case .invalidURL: return "서버 URL이 올바르지 않습니다."
        case .modelNotSet: return "설정에서 모델명을 지정해 주세요."
        case .serverError(let code): return "서버 오류 (HTTP \(code))"
        case .invalidResponse: return "서버 응답을 해석할 수 없습니다."
        }
    }
}

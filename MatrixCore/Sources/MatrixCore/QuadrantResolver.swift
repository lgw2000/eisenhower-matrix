import Foundation

public struct QuadrantResolution: Equatable, Sendable {
    public enum Source: Equatable, Sendable {
        case manual            // 사용자가 직접 지정
        case llm               // LLM 분류 성공
        case llmDisabledDefault // LLM 모드 꺼짐 → 기본 Q2
        case fallback          // LLM 호출 실패 → 기본 Q2
    }

    public let quadrant: Quadrant
    public let reason: String?
    public let source: Source

    public init(quadrant: Quadrant, reason: String?, source: Source) {
        self.quadrant = quadrant
        self.reason = reason
        self.source = source
    }
}

/// Siri(AddTodoIntent)에서 쓰는 사분면 결정 규칙. 스펙 §6.
public enum QuadrantResolver {
    public static func resolve(manual: Quadrant?,
                               llmEnabled: Bool,
                               classify: () async throws -> QuadrantSuggestion) async -> QuadrantResolution {
        if let manual {
            return QuadrantResolution(quadrant: manual, reason: nil, source: .manual)
        }
        guard llmEnabled else {
            return QuadrantResolution(quadrant: .q2, reason: nil, source: .llmDisabledDefault)
        }
        do {
            let suggestion = try await classify()
            return QuadrantResolution(quadrant: suggestion.quadrant, reason: suggestion.reason, source: .llm)
        } catch {
            return QuadrantResolution(quadrant: .q2, reason: nil, source: .fallback)
        }
    }
}

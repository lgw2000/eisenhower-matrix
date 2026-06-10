import Foundation
import SwiftUI

/// 아이젠하워 매트릭스 사분면. rawValue 1~4는 저장 포맷이자 LLM 응답 포맷.
public enum Quadrant: Int, CaseIterable, Codable, Sendable, Identifiable, Comparable, Hashable {
    case q1 = 1  // 긴급 + 중요
    case q2 = 2  // 중요
    case q3 = 3  // 긴급
    case q4 = 4  // 둘 다 아님

    public var id: Int { rawValue }

    public var name: String {
        switch self {
        case .q1: return "즉시 실행"
        case .q2: return "계획"
        case .q3: return "위임"
        case .q4: return "제거"
        }
    }

    public var subtitle: String {
        switch self {
        case .q1: return "긴급 · 중요"
        case .q2: return "중요"
        case .q3: return "긴급"
        case .q4: return "긴급·중요 아님"
        }
    }

    public var tint: Color {
        switch self {
        case .q1: return .red
        case .q2: return .blue
        case .q3: return .orange
        case .q4: return .gray
        }
    }

    public static func < (lhs: Quadrant, rhs: Quadrant) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

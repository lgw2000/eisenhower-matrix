import MatrixCore
import SwiftUI

/// 거의 무채색의 밝은 스튜디오 배경 — 색은 카드의 '잉크'가 전담한다 (스펙 §8).
struct AmbientBackground: View {
    @Environment(\.colorScheme) private var colorScheme
    var intensity: Double = 1.0  // 기존 호출부 호환용 (시각적으론 미세 차이만)

    var body: some View {
        ZStack {
            Color(.secondarySystemBackground)
            LinearGradient(
                colors: colorScheme == .dark
                    ? [Color.white.opacity(0.06 * intensity), .clear]
                    : [Color.white.opacity(0.85 * intensity), .clear],
                startPoint: .top, endPoint: .center)
        }
        .ignoresSafeArea()
    }
}

/// 유리 아래에서 비쳐 보이는 채도 높은 "잉크" 면.
/// 위쪽은 진하고 아래로 갈수록 사라져 하단 콘텐츠의 대비를 지킨다.
/// 라이트 모드는 흰 배경이 색을 희석하므로 잉크를 더 진하고 덜 흐리게 깐다.
struct InkBackdrop: View {
    @Environment(\.colorScheme) private var colorScheme
    let tint: Color
    var cornerRadius: CGFloat = 24

    private var isDark: Bool { colorScheme == .dark }

    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius)
            .fill(
                LinearGradient(
                    stops: isDark
                        ? [
                            .init(color: tint.opacity(0.95), location: 0),
                            .init(color: tint.opacity(0.45), location: 0.32),
                            .init(color: tint.opacity(0.07), location: 0.62),
                            .init(color: .clear, location: 1)
                        ]
                        : [
                            .init(color: tint, location: 0),
                            .init(color: tint.opacity(0.92), location: 0.18),
                            .init(color: tint.opacity(0.30), location: 0.45),
                            .init(color: tint.opacity(0.05), location: 0.75),
                            .init(color: .clear, location: 1)
                        ],
                    startPoint: .top, endPoint: .bottom))
            .blur(radius: isDark ? 10 : 2)
            .padding(isDark ? 6 : 3)
    }
}

/// 좌상단에서 비치는 유리 글레어 (빛 반사 테두리).
struct GlassGlare: View {
    var cornerRadius: CGFloat = 24

    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius)
            .strokeBorder(
                LinearGradient(colors: [.white.opacity(0.7), .white.opacity(0.05), .clear],
                               startPoint: .topLeading, endPoint: .bottomTrailing),
                lineWidth: 1.2)
    }
}

/// 투명 유리 카드: 잉크를 유리 '아래'에 깔고 무색 .clear 유리로 덮는다.
/// 유리에 tint를 입히지 않는다 — 색은 굴절로만 비친다 (스펙 §8).
struct InkGlassCard<Content: View>: View {
    let tint: Color
    var cornerRadius: CGFloat = 24
    @ViewBuilder var content: () -> Content

    var body: some View {
        ZStack {
            InkBackdrop(tint: tint, cornerRadius: cornerRadius)
            content()
                .glassEffect(.regular.interactive(), in: .rect(cornerRadius: cornerRadius))
            GlassGlare(cornerRadius: cornerRadius)
                .allowsHitTesting(false)
        }
        .shadow(color: .black.opacity(0.10), radius: 14, y: 8)
        .shadow(color: tint.opacity(0.20), radius: 22, y: 10)
    }
}

import MatrixCore
import SwiftUI

/// 거의 무채색의 밝은 스튜디오 배경 — 색은 카드의 '잉크'가 전담한다 (스펙 §8).
struct AmbientBackground: View {
    @Environment(\.colorScheme) private var colorScheme
    var intensity: Double = 1.0  // 기존 호출부 호환용 (시각적으론 미세 차이만)

    var body: some View {
        ZStack {
            Color(.systemBackground)
            // 4 사분면 색이 화면 네 구역에서 번지는 컬러 풍경 — 유리가 굴절·블러할 배경
            RadialGradient(
                colors: [Quadrant.q1.tint.opacity((colorScheme == .dark ? 0.60 : 0.50) * intensity), .clear],
                center: UnitPoint(x: 0.22, y: 0.24), startRadius: 0, endRadius: 460)
            RadialGradient(
                colors: [Quadrant.q2.tint.opacity((colorScheme == .dark ? 0.60 : 0.50) * intensity), .clear],
                center: UnitPoint(x: 0.80, y: 0.24), startRadius: 0, endRadius: 460)
            RadialGradient(
                colors: [Quadrant.q3.tint.opacity((colorScheme == .dark ? 0.58 : 0.48) * intensity), .clear],
                center: UnitPoint(x: 0.22, y: 0.66), startRadius: 0, endRadius: 460)
            RadialGradient(
                colors: [Quadrant.q4.tint.opacity((colorScheme == .dark ? 0.42 : 0.34) * intensity), .clear],
                center: UnitPoint(x: 0.80, y: 0.66), startRadius: 0, endRadius: 460)
            LinearGradient(
                colors: colorScheme == .dark
                    ? [Color.white.opacity(0.03 * intensity), .clear]
                    : [Color.white.opacity(0.20 * intensity), .clear],
                startPoint: .top, endPoint: .center)
        }
        .ignoresSafeArea()
    }
}

/// 유리 아래 놓인 색 종이.
struct QuadrantPaperPanel<Content: View>: View {
    @Environment(\.colorScheme) private var colorScheme
    let tint: Color
    var cornerRadius: CGFloat = 20
    @ViewBuilder var content: () -> Content

    private var isDark: Bool { colorScheme == .dark }
    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            shape
                .fill(
                    LinearGradient(
                        stops: [
                            .init(color: tint.opacity(isDark ? 0.90 : 0.82), location: 0),
                            .init(color: tint.opacity(isDark ? 0.58 : 0.50), location: 0.48),
                            .init(color: tint.opacity(isDark ? 0.14 : 0.16), location: 1)
                        ],
                        startPoint: .top,
                        endPoint: .bottom))
            shape
                .fill(
                    LinearGradient(
                        colors: [.white.opacity(isDark ? 0.05 : 0.20), .clear],
                        startPoint: .topLeading,
                        endPoint: .center))
            content()
        }
        .clipShape(shape)
        .overlay {
            shape
                .strokeBorder(.white.opacity(isDark ? 0.10 : 0.26), lineWidth: 0.8)
        }
        .shadow(color: tint.opacity(isDark ? 0.14 : 0.12), radius: 8, y: 4)
    }
}

private enum LiquidGlassOptics {
    static let parameterStrength = 0.75
    static let specularOpacity = 0.25
    static let specularSaturation = 0.75
    static let colorReflectionStrength = 3.5
    static let whiteSpecularStrength = 2.4
    static let paperEmissionStrength = 0.72
    static let refractionLevel = 0.0
    static let progressiveBlurStrength = 0.0
    static let glassBackgroundOpacity = 0.0

    static func innerRadius(outer: CGFloat, bezelWidth: CGFloat) -> CGFloat {
        max(8, outer - bezelWidth)
    }

    static func convexSquircleHeight(_ x: Double) -> Double {
        pow(max(0, 1 - pow(1 - x, 4)), 0.25)
    }

    static func rimOpacity(sample: Int, sampleCount: Int) -> Double {
        let x = (Double(sample) + 0.5) / Double(sampleCount)
        let delta = 0.01
        let left = convexSquircleHeight(max(0, x - delta))
        let right = convexSquircleHeight(min(1, x + delta))
        let slope = abs((right - left) / (2 * delta))
        let normalized = min(1, slope / 3.6)
        return 0.035 + normalized * 0.16
    }

    static func lightAxis(touchPoint: CGPoint?, size: CGSize) -> (start: UnitPoint, end: UnitPoint) {
        let angle: CGFloat
        if let touchPoint {
            angle = atan2(touchPoint.y - size.height / 2, touchPoint.x - size.width / 2)
        } else {
            angle = -.pi / 3
        }
        let x = cos(angle) * 0.5
        let y = sin(angle) * 0.5
        return (
            UnitPoint(x: 0.5 - x, y: 0.5 - y),
            UnitPoint(x: 0.5 + x, y: 0.5 + y)
        )
    }
}

/// Convex squircle 베젤을 여러 샘플로 근사한 유리 색수차/스펙큘러 레이어.
struct LiquidGlassOpticsLayer: View {
    let tint: Color
    var cornerRadius: CGFloat = 24
    var bezelWidth: CGFloat = 6
    var strength: Double = 1
    var touchPoint: CGPoint?

    private let sampleCount = 7

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
    }

    var body: some View {
        GeometryReader { proxy in
            let axis = LiquidGlassOptics.lightAxis(touchPoint: touchPoint, size: proxy.size)
            ZStack {
                ForEach(0..<sampleCount, id: \.self) { sample in
                    let inset = CGFloat(sample) * max(0.7, bezelWidth / CGFloat(sampleCount))
                    let opacity = LiquidGlassOptics.rimOpacity(sample: sample, sampleCount: sampleCount)
                        * LiquidGlassOptics.parameterStrength
                        * LiquidGlassOptics.specularOpacity
                        * strength
                    RoundedRectangle(cornerRadius: max(1, cornerRadius - inset), style: .continuous)
                        .inset(by: inset)
                        .strokeBorder(
                            LinearGradient(
                                stops: [
                                    .init(color: tint.opacity(opacity * LiquidGlassOptics.specularSaturation), location: 0),
                                    .init(color: tint.opacity(opacity * LiquidGlassOptics.colorReflectionStrength * LiquidGlassOptics.specularSaturation), location: 0.16),
                                    .init(color: .white.opacity(opacity * 1.85 * LiquidGlassOptics.whiteSpecularStrength), location: 0.34),
                                    .init(color: .white.opacity(opacity * 0.34 * LiquidGlassOptics.whiteSpecularStrength), location: 0.58),
                                    .init(color: tint.opacity(opacity * 1.25 * LiquidGlassOptics.colorReflectionStrength * LiquidGlassOptics.specularSaturation), location: 1)
                                ],
                                startPoint: axis.start,
                                endPoint: axis.end),
                            lineWidth: sample == 0 ? 1.5 : 0.8)
                }
                shape
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                .white.opacity(0.42 * LiquidGlassOptics.specularOpacity * LiquidGlassOptics.whiteSpecularStrength * strength),
                                tint.opacity(0.40 * LiquidGlassOptics.parameterStrength * LiquidGlassOptics.specularOpacity * LiquidGlassOptics.specularSaturation * LiquidGlassOptics.colorReflectionStrength * strength),
                                .clear
                            ],
                            startPoint: axis.start,
                            endPoint: .center),
                        lineWidth: 0.9)
            }
            .saturation(LiquidGlassOptics.specularSaturation)
            .animation(.snappy(duration: 0.18), value: touchPoint)
        }
    }
}

/// 유리 아래의 사분면 종이가 자기 색으로 베젤을 밝히는 레이어.
struct QuadrantPaperLightLayer: View {
    @Environment(\.colorScheme) private var colorScheme
    let tint: Color
    var cornerRadius: CGFloat
    var glassPadding: CGFloat

    private var isDark: Bool { colorScheme == .dark }
    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
    }

    var body: some View {
        let strength = LiquidGlassOptics.paperEmissionStrength
        ZStack {
            shape
                .strokeBorder(
                    tint.opacity((isDark ? 0.32 : 0.42) * strength),
                    lineWidth: glassPadding * 2.8)
                .blur(radius: glassPadding * 1.15)
            shape
                .strokeBorder(
                    tint.opacity((isDark ? 0.18 : 0.30) * strength),
                    lineWidth: max(1, glassPadding * 0.42))
            shape
                .inset(by: glassPadding * 0.5)
                .strokeBorder(
                    tint.opacity((isDark ? 0.10 : 0.16) * strength),
                    lineWidth: max(1, glassPadding * 0.55))
        }
        .clipShape(shape)
    }
}

/// 좌상단에서 비치는 유리 글레어 (빛 반사 테두리).
struct GlassGlare: View {
    let tint: Color
    var cornerRadius: CGFloat = 24

    var body: some View {
        LiquidGlassOpticsLayer(tint: tint, cornerRadius: cornerRadius, bezelWidth: 6, strength: 0.8)
    }
}

/// 색 종이를 그보다 '큰' 투명 리퀴드 글래스가 덮는 카드.
/// 종이는 inset 되어 유리보다 작고, 유리(.clear)는 종이와 배경을 실제로 굴절시킨다.
struct ClearGlassCard<Content: View>: View {
    @Environment(\.colorScheme) private var colorScheme
    let tint: Color
    var cornerRadius: CGFloat = 26
    var paperInset: CGFloat = 16
    var touchPoint: CGPoint?
    @ViewBuilder var content: () -> Content

    private var isDark: Bool { colorScheme == .dark }
    private var cardShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
    }
    private var paperShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: max(8, cornerRadius - paperInset), style: .continuous)
    }

    var body: some View {
        ZStack {
            // 1) 유리 림이 굴절할 부드러운 색 헤일로 (카드 전체 영역)
            cardShape
                .fill(tint.opacity(isDark ? 0.24 : 0.20))
                .blur(radius: 16)

            // 2) 유리 '아래' 놓인 색 종이 — inset 되어 유리보다 작다
            paperShape
                .fill(
                    LinearGradient(
                        stops: [
                            .init(color: tint.opacity(isDark ? 0.96 : 0.94), location: 0),
                            .init(color: tint.opacity(isDark ? 0.64 : 0.68), location: 0.5),
                            .init(color: tint.opacity(isDark ? 0.30 : 0.42), location: 1)
                        ],
                        startPoint: .top, endPoint: .bottom))
                .overlay(
                    paperShape.fill(
                        LinearGradient(colors: [.white.opacity(isDark ? 0.06 : 0.24), .clear],
                                       startPoint: .topLeading, endPoint: .center)))
                .padding(paperInset)
                .shadow(color: .black.opacity(isDark ? 0.34 : 0.18), radius: 5, y: 3)

            // 2.5) 종이 가장자리 굴절 링 — 유리가 종이 경계를 굴절시켜 밝게 빛나는 테두리
            paperShape
                .strokeBorder(
                    LinearGradient(
                        colors: [.white.opacity(isDark ? 0.45 : 0.85), .white.opacity(0.12)],
                        startPoint: .topLeading, endPoint: .bottomTrailing),
                    lineWidth: 1.5)
                .blur(radius: 0.8)
                .padding(paperInset)
                .allowsHitTesting(false)

            // 3) 종이를 덮는 더 큰 리퀴드 글래스 (.regular = 프로스트, 배경을 실제 블러·굴절)
            Color.clear
                .glassEffect(.regular.interactive(), in: cardShape)

            // 3.5) 프로스트가 빼앗은 채도를 되살리는 옅은 색 워시 (특히 라이트 모드)
            cardShape
                .fill(
                    LinearGradient(
                        colors: [
                            tint.opacity(isDark ? 0.20 : 0.30),
                            tint.opacity(isDark ? 0.08 : 0.14)
                        ],
                        startPoint: .top, endPoint: .bottom))
                .allowsHitTesting(false)

            // 4) 내용(텍스트)은 유리 위에 또렷하게 — 종이 영역 안쪽에 정렬
            content()
                .padding(paperInset)

            // 5) 두꺼운 유리 가장자리 베벨 (밝은 좌상단 → 어두운 우하단)
            cardShape
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            .white.opacity(isDark ? 0.55 : 0.95),
                            .white.opacity(0.10),
                            tint.opacity(0.30),
                            .black.opacity(isDark ? 0.32 : 0.14)
                        ],
                        startPoint: .topLeading, endPoint: .bottomTrailing),
                    lineWidth: 1.4)
                .allowsHitTesting(false)

            // 6) 유리 표면 좌상단 스펙큘러 시트 (빛 반사) — screen 블렌드로 밝게
            cardShape
                .fill(
                    LinearGradient(
                        colors: [
                            .white.opacity(isDark ? 0.40 : 0.60),
                            .white.opacity(0.08),
                            .clear
                        ],
                        startPoint: .topLeading, endPoint: .center))
                .blendMode(.screen)
                .allowsHitTesting(false)

            // 6b) 상단 곡면 하이라이트 라인 — 유리 윗면이 빛을 받는 얇고 밝은 띠
            cardShape
                .inset(by: 1.5)
                .trim(from: 0.0, to: 0.5)
                .stroke(
                    LinearGradient(
                        colors: [.white.opacity(isDark ? 0.7 : 0.95), .white.opacity(0)],
                        startPoint: .leading, endPoint: .trailing),
                    style: StrokeStyle(lineWidth: 1.2, lineCap: .round))
                .rotationEffect(.degrees(180))
                .blur(radius: 0.4)
                .allowsHitTesting(false)

            // 7) 빛을 따라 도는 동적 스펙큘러 림 (터치 반응)
            LiquidGlassOpticsLayer(tint: tint, cornerRadius: cornerRadius,
                                   bezelWidth: 8, strength: 1, touchPoint: touchPoint)
                .allowsHitTesting(false)
        }
        .compositingGroup()
        .shadow(color: .black.opacity(isDark ? 0.20 : 0.08), radius: 9, y: 5)
        .shadow(color: tint.opacity(isDark ? 0.16 : 0.12), radius: 14, y: 7)
    }
}

/// 같은 '종이+유리' 문법을 작은 inset 으로 쓰는 변형 (AI 제안 박스 등).
struct InkGlassCard<Content: View>: View {
    let tint: Color
    var cornerRadius: CGFloat = 18
    @ViewBuilder var content: () -> Content

    var body: some View {
        ClearGlassCard(tint: tint, cornerRadius: cornerRadius, paperInset: 6) {
            content()
        }
    }
}

/// 유리 표면에 새겨진(letterpress) 음각 글자 — 위쪽 어두운 가장자리 + 아래쪽 밝은
/// 가장자리로 '파인' 느낌. 유리 안 색종이 위에서 또렷하게 읽힌다.
struct EngravedGlassText: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme
    var strong: Bool = false  // 제목처럼 강조할 때

    func body(content: Content) -> some View {
        let isDark = colorScheme == .dark
        if isDark {
            // 어두운 프로스트 위: 흰 음각 글자
            content
                .foregroundStyle(
                    LinearGradient(colors: [.white, .white.opacity(0.78)],
                                   startPoint: .top, endPoint: .bottom))
                .shadow(color: .black.opacity(strong ? 0.55 : 0.4), radius: 0.5, x: 0, y: -0.7)
                .shadow(color: .white.opacity(strong ? 0.55 : 0.4), radius: 0.6, x: 0, y: 0.8)
        } else {
            // 밝은 프로스트 위: 어두운 음각 글자 (위 밝은 하이라이트로 '파인' 느낌)
            content
                .foregroundStyle(
                    LinearGradient(colors: [.black.opacity(0.74), .black.opacity(0.56)],
                                   startPoint: .top, endPoint: .bottom))
                .shadow(color: .white.opacity(strong ? 0.9 : 0.7), radius: 0.5, x: 0, y: 0.8)
                .shadow(color: .black.opacity(0.18), radius: 0.5, x: 0, y: -0.5)
        }
    }
}

extension View {
    /// 유리에 새겨진 듯한 음각 글자 효과.
    func engravedOnGlass(strong: Bool = false) -> some View {
        modifier(EngravedGlassText(strong: strong))
    }
}

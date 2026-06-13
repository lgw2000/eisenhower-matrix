import MatrixCore
import SwiftUI

/// 거의 무채색의 밝은 스튜디오 배경 — 색은 카드의 '잉크'가 전담한다 (스펙 §8).
struct AmbientBackground: View {
    @Environment(\.colorScheme) private var colorScheme
    var intensity: Double = 1.0  // 기존 호출부 호환용 (시각적으론 미세 차이만)

    var body: some View {
        ZStack {
            Color(.systemBackground)
            LinearGradient(
                colors: colorScheme == .dark
                    ? [Color.white.opacity(0.04 * intensity), Color.gray.opacity(0.03 * intensity), .clear]
                    : [Color.white.opacity(0.98 * intensity), Color.gray.opacity(0.025 * intensity), .clear],
                startPoint: .top, endPoint: .center)
            RadialGradient(
                colors: [
                    Color.gray.opacity((colorScheme == .dark ? 0.06 : 0.025) * intensity),
                    .clear
                ],
                center: .bottomLeading,
                startRadius: 12,
                endRadius: 420)
            RadialGradient(
                colors: [
                    Color.gray.opacity((colorScheme == .dark ? 0.05 : 0.02) * intensity),
                    .clear
                ],
                center: .topTrailing,
                startRadius: 24,
                endRadius: 460)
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

/// 각 사분면에 맞게 붙는 투명한 개별 글래스 카드.
struct ClearGlassCard<Content: View>: View {
    @Environment(\.colorScheme) private var colorScheme
    let tint: Color
    var cornerRadius: CGFloat = 24
    var glassPadding: CGFloat = 6
    var touchPoint: CGPoint?
    @ViewBuilder var content: () -> Content

    private var isDark: Bool { colorScheme == .dark }
    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
    }
    private var paperRadius: CGFloat {
        LiquidGlassOptics.innerRadius(outer: cornerRadius, bezelWidth: glassPadding)
    }

    var body: some View {
        cardSurface
            .shadow(color: .black.opacity(isDark ? 0.12 : 0.045), radius: 7, y: 4)
            .shadow(color: tint.opacity(isDark ? 0.12 : 0.10), radius: 10, y: 5)
    }

    private var cardSurface: some View {
        ZStack {
            shape
                .fill(Color(.systemBackground).opacity(LiquidGlassOptics.glassBackgroundOpacity))
            QuadrantPaperPanel(tint: tint, cornerRadius: paperRadius) {
                content()
            }
            .padding(glassPadding)
            QuadrantPaperLightLayer(
                tint: tint,
                cornerRadius: cornerRadius,
                glassPadding: glassPadding)
                .allowsHitTesting(false)
            shape
                .fill(
                    LinearGradient(
                        colors: [
                            .white.opacity(isDark ? 0.05 : 0.11),
                            .clear,
                            .white.opacity(isDark ? 0.02 : 0.05)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing))
                .allowsHitTesting(false)
            LiquidGlassOpticsLayer(
                tint: tint,
                cornerRadius: cornerRadius,
                bezelWidth: glassPadding + 2,
                strength: 1,
                touchPoint: touchPoint)
                .allowsHitTesting(false)
        }
        .clipShape(shape)
    }
}

/// 투명 유리 카드: 잉크를 유리 '아래'에 깔고 무색 .clear 유리로 덮는다.
/// 유리에 tint를 입히지 않는다 — 색은 굴절로만 비친다 (스펙 §8).
struct InkGlassCard<Content: View>: View {
    let tint: Color
    var cornerRadius: CGFloat = 24
    @ViewBuilder var content: () -> Content

    var body: some View {
        ClearGlassCard(tint: tint, cornerRadius: cornerRadius, glassPadding: 4) {
            content()
        }
    }
}

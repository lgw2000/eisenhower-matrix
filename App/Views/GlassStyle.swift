import MatrixCore
import SwiftUI

/// 사분면 4색이 은은하게 섞인 앰비언트 배경 — 유리가 굴절할 빛을 제공한다.
struct AmbientBackground: View {
    @Environment(\.colorScheme) private var colorScheme
    var intensity: Double = 1.0

    var body: some View {
        ZStack {
            Color(.systemBackground)
            MeshGradient(
                width: 3, height: 3,
                points: [
                    [0, 0], [0.5, 0], [1, 0],
                    [0, 0.5], [0.5, 0.5], [1, 0.5],
                    [0, 1], [0.5, 1], [1, 1]
                ],
                colors: [
                    Quadrant.q1.tint, neutral, Quadrant.q2.tint,
                    neutral, neutral, neutral,
                    Quadrant.q3.tint, neutral, Quadrant.q4.tint
                ]
            )
            .opacity((colorScheme == .dark ? 0.14 : 0.20) * intensity)
        }
        .ignoresSafeArea()
    }

    private var neutral: Color { Color(.systemBackground) }
}

/// "종이" 레이어 — 유리 슬래브 안에 떠 있는 인쇄물.
struct PaperPanel: View {
    var cornerRadius: CGFloat = 18

    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius)
            .fill(Color(.systemBackground).opacity(0.92))
            .shadow(color: .black.opacity(0.12), radius: 1, y: 1)
    }
}

/// 투명 유리 슬래브 — 콘텐츠를 감싸고 터치에 반응하며 떠 있는 그림자를 드리운다.
struct GlassSlab: ViewModifier {
    let tint: Color
    var cornerRadius: CGFloat = 24

    func body(content: Content) -> some View {
        content
            .glassEffect(.regular.tint(tint.opacity(0.25)).interactive(),
                         in: .rect(cornerRadius: cornerRadius))
            .shadow(color: tint.opacity(0.25), radius: 12, y: 6)
    }
}

extension View {
    func glassSlab(tint: Color, cornerRadius: CGFloat = 24) -> some View {
        modifier(GlassSlab(tint: tint, cornerRadius: cornerRadius))
    }
}

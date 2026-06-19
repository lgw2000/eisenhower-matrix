import SwiftUI
import MatrixCore

/// 첫 실행 안내 — 아이젠하워 방법 + 핵심 기능 소개.
struct OnboardingView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage(SettingsKeys.onboardingDone, store: AppSettings.shared.defaults)
    private var onboardingDone = false

    private struct Page: Identifiable {
        let id = UUID()
        let icon: String
        let tint: Color
        let title: String
        let body: String
    }

    private let pages: [Page] = [
        Page(icon: "square.grid.2x2.fill", tint: ClaudePalette.accent,
             title: "아이젠하워 매트릭스",
             body: "할 일을 ‘긴급함 × 중요함’ 4사분면으로 나눠 무엇부터 할지 결정하세요."),
        Page(icon: "hand.draw.fill", tint: Quadrant.q2.tint,
             title: "끌어서 옮기기",
             body: "할 일을 길게 눌러 다른 사분면으로 끌어다 놓으면 분류가 바뀝니다. 길게 눌러 ‘상단 고정’도 할 수 있어요."),
        Page(icon: "tray.full.fill", tint: Quadrant.q3.tint,
             title: "인박스 · 리뷰",
             body: "메뉴 > 리뷰에서 빠르게 담은 항목을 분류하고, ‘즉시 실행’이 너무 많지 않은지 점검하세요."),
        Page(icon: "repeat", tint: Quadrant.q1.tint,
             title: "반복 · 하위 작업 · 알림",
             body: "반복 일정, 하위 작업 체크리스트, 아침 요약·주간 리뷰 알림으로 꾸준히 관리하세요."),
    ]

    var body: some View {
        VStack(spacing: 0) {
            TabView {
                ForEach(pages) { page in
                    VStack(spacing: 20) {
                        Image(systemName: page.icon)
                            .font(.system(size: 64))
                            .foregroundStyle(page.tint)
                        Text(page.title)
                            .font(.title2.bold())
                            .multilineTextAlignment(.center)
                        Text(page.body)
                            .font(.body)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 32)
                    }
                    .padding()
                }
            }
            .tabViewStyle(.page)
            .indexViewStyle(.page(backgroundDisplayMode: .always))

            Button {
                onboardingDone = true
                dismiss()
            } label: {
                Text("시작하기")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Capsule().fill(ClaudePalette.accent))
                    .foregroundStyle(.white)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
        .background(AmbientBackground())
        .interactiveDismissDisabled()
    }
}

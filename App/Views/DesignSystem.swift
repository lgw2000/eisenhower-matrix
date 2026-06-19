import MatrixCore
import SwiftUI

// 이 파일은 (구) 리퀴드 글래스 스타일을 대체하는 Claude 스타일 디자인 시스템이다.
// 파일명은 xcodegen 프로젝트 참조 호환을 위해 그대로 둔다.

// MARK: - Claude 디자인 토큰
/// 하이브리드 베이스: 라이트 = 따뜻한 아이보리 종이, 다크 = 순검정.
/// 4 사분면 색(Quadrant.tint)은 그대로 두고, 카드의 옅은 색 워시·테두리·포인트로만 드러낸다.
enum ClaudePalette {
    /// 클로드 시그니처 클레이/테라코타 포인트색.
    static let accent = Color(red: 0.79, green: 0.39, blue: 0.26)   // #C96442

    /// 화면 베이스 배경.
    static func background(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? .black
                        : Color(red: 0.980, green: 0.976, blue: 0.961)  // #FAF9F5 아이보리
    }

    /// 카드·표면.
    static func surface(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(red: 0.110, green: 0.110, blue: 0.118)  // #1C1C1E
                        : .white
    }

    /// 헤어라인 테두리.
    static func hairline(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.white.opacity(0.12)
                        : Color(red: 0.906, green: 0.894, blue: 0.859)  // #E7E4DB 웜그레이
    }

    /// 본문 글자 (따뜻한 톤).
    static func ink(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(red: 0.93, green: 0.92, blue: 0.90)
                        : Color(red: 0.16, green: 0.15, blue: 0.14)
    }

    /// 보조 글자.
    static func secondaryInk(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.white.opacity(0.55) : Color.black.opacity(0.48)
    }
}

/// 깔끔한 단색 배경 — 라이트는 따뜻한 아이보리, 다크는 순검정.
struct AmbientBackground: View {
    @Environment(\.colorScheme) private var scheme
    var intensity: Double = 1.0  // 기존 호출부 호환용 (현재 미사용)

    var body: some View {
        ClaudePalette.background(scheme)
            .ignoresSafeArea()
    }
}

/// Claude 스타일 사분면 카드 — 중성 표면 + 사분면 색 옅은 워시 + 사분면 색 헤어라인.
/// 글래스·굴절 없이 차분하고 종이 같은 면. 드래그 타깃이면 테두리가 또렷해진다.
struct QuadrantCard<Content: View>: View {
    @Environment(\.colorScheme) private var scheme
    let tint: Color
    var cornerRadius: CGFloat = 20
    var isTargeted: Bool = false
    @ViewBuilder var content: () -> Content

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
    }
    private var borderColor: Color {
        isTargeted ? tint.opacity(0.95)
                   : tint.opacity(scheme == .dark ? 0.34 : 0.28)
    }

    var body: some View {
        ZStack {
            shape.fill(ClaudePalette.surface(scheme))
            shape.fill(tint.opacity(scheme == .dark ? 0.16 : 0.07))
            content()
        }
        .clipShape(shape)
        .overlay(shape.strokeBorder(borderColor, lineWidth: isTargeted ? 2 : 1))
        .shadow(color: .black.opacity(scheme == .dark ? 0 : 0.05),
                radius: isTargeted ? 10 : 6, y: 3)
        .animation(.easeOut(duration: 0.15), value: isTargeted)
    }
}

/// 작은 inset 으로 쓰는 부드러운 색 카드 (AI 제안 박스 등).
struct ClaudeCard<Content: View>: View {
    @Environment(\.colorScheme) private var scheme
    var tint: Color = ClaudePalette.accent
    var cornerRadius: CGFloat = 14
    @ViewBuilder var content: () -> Content

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
    }

    var body: some View {
        content()
            .background(shape.fill(tint.opacity(scheme == .dark ? 0.18 : 0.08)))
            .background(shape.fill(ClaudePalette.surface(scheme)))
            .clipShape(shape)
            .overlay(shape.strokeBorder(tint.opacity(scheme == .dark ? 0.34 : 0.26), lineWidth: 1))
    }
}

/// 삭제 직후 하단에 잠깐 떠서 '되돌리기'를 제공하는 토스트.
struct UndoToast: ViewModifier {
    @Environment(TodoStore.self) private var store
    @Environment(\.colorScheme) private var scheme

    func body(content: Content) -> some View {
        content.overlay(alignment: .bottom) {
            if let undo = store.pendingUndo {
                HStack(spacing: 12) {
                    Image(systemName: "trash")
                        .foregroundStyle(ClaudePalette.secondaryInk(scheme))
                    Text("‘\(undo.title)’ 삭제됨")
                        .font(.subheadline)
                        .foregroundStyle(ClaudePalette.ink(scheme))
                        .lineLimit(1)
                    Spacer(minLength: 8)
                    Button("되돌리기") {
                        TodoActions.restore(undo, store: store)
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(ClaudePalette.accent)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(Capsule().fill(ClaudePalette.surface(scheme)))
                .overlay(Capsule().strokeBorder(ClaudePalette.hairline(scheme), lineWidth: 1))
                .shadow(color: .black.opacity(scheme == .dark ? 0.40 : 0.15), radius: 12, y: 5)
                .padding(.horizontal, 16)
                .padding(.bottom, 12)
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .task(id: undo.id) {
                    try? await Task.sleep(for: .seconds(4))
                    if store.pendingUndo?.id == undo.id { store.clearUndo() }
                }
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: store.pendingUndo?.id)
    }
}

extension View {
    /// 삭제 시 하단에 '되돌리기' 토스트를 띄운다.
    func undoToast() -> some View { modifier(UndoToast()) }
}

/// 짧은 안내 토스트(반복 굴림 등) — store.infoMessage 를 상단에 잠깐 보여준다.
struct InfoToast: ViewModifier {
    @Environment(TodoStore.self) private var store
    @Environment(\.colorScheme) private var scheme

    func body(content: Content) -> some View {
        content.overlay(alignment: .top) {
            if let msg = store.infoMessage {
                Text(msg)
                    .font(.subheadline)
                    .foregroundStyle(ClaudePalette.ink(scheme))
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Capsule().fill(ClaudePalette.surface(scheme)))
                    .overlay(Capsule().strokeBorder(ClaudePalette.hairline(scheme), lineWidth: 1))
                    .shadow(color: .black.opacity(scheme == .dark ? 0.40 : 0.12), radius: 10, y: 4)
                    .padding(.horizontal, 24)
                    .padding(.top, 8)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .task(id: msg) {
                        try? await Task.sleep(for: .seconds(2))
                        if store.infoMessage == msg { store.infoMessage = nil }
                    }
            }
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.85), value: store.infoMessage)
    }
}

extension View {
    /// 짧은 상태 안내 토스트.
    func infoToast() -> some View { modifier(InfoToast()) }
}

/// 흩어져 있던 임계값을 한 곳에 모은 튜닝 상수.
enum Tuning {
    /// Q1(즉시 실행)이 이 수 이상이면 '불끄기 과부하' 경고.
    static let q1OverloadThreshold = 5
    /// Q4('제거')에서 이 일수 넘게 머문 항목은 정리 넛지 대상.
    static let staleQ4Days = 14
    /// Q2(계획) 항목의 마감이 이 일수 안으로 다가오면 Q1으로 자동 승격(오늘·내일·지남).
    static let promoteWithinDays = 1
}

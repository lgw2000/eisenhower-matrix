# Liquid Glass r2: "잉크 언더 글래스" 구현 계획

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans. Steps use checkbox syntax.

**Goal:** 1차 글래스("림에 색칠" 느낌)를 스펙 §8 개정 컨셉으로 교체 — 무색 `.clear` 유리 아래에 채도 높은 잉크가 깔려 굴절되는 구조 (스펙: `docs/superpowers/specs/2026-06-12-liquid-glass-redesign.md` §8)

**Architecture:** GlassStyle.swift를 v2로 전면 교체 (AmbientBackground 무채색화, InkBackdrop/GlassGlare/InkGlassCard 신설, PaperPanel·GlassSlab 폐기). 사용처 4곳(카드·칩·에디터 버튼·AI 박스)과 위젯 셀을 새 문법으로 교체.

---

## 공통 사항

- 디렉토리/브랜치: `/Users/igeon-u/Documents/아이젠아워매트릭스앱`, `feat/nudge-features`
- 명령 prefix `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer`, 빌드 전 `xcodegen generate`
- 빌드 destination: `platform=iOS Simulator,id=CB468BB4-FAF0-4A19-A5AB-82DB4BA79BFF` (iPhone 17 Pro, iOS 26.4)
- 패키지 테스트 45개 회귀 확인
- 커밋 트레일러: `Co-Authored-By: Claude Fable 5 <noreply@anthropic.com>`

---

### Task 1: GlassStyle v2 + 앱 화면 교체

**Files:**
- Modify: `App/Views/GlassStyle.swift` (전체 교체)
- Modify: `App/Views/QuadrantCardView.swift` (QuadrantCardView.body 교체)
- Modify: `App/Views/MatrixView.swift` (칩 교체)
- Modify: `App/Views/TodoEditorSheet.swift` (사분면 버튼·AI 박스 교체)

- [ ] **Step 1: GlassStyle.swift 전체 교체**

```swift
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
struct InkBackdrop: View {
    let tint: Color
    var cornerRadius: CGFloat = 24

    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius)
            .fill(
                LinearGradient(
                    stops: [
                        .init(color: tint.opacity(0.95), location: 0),
                        .init(color: tint.opacity(0.45), location: 0.32),
                        .init(color: tint.opacity(0.07), location: 0.62),
                        .init(color: .clear, location: 1)
                    ],
                    startPoint: .top, endPoint: .bottom))
            .blur(radius: 10)
            .padding(6)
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
                .glassEffect(.clear.interactive(), in: .rect(cornerRadius: cornerRadius))
            GlassGlare(cornerRadius: cornerRadius)
                .allowsHitTesting(false)
        }
        .shadow(color: .black.opacity(0.10), radius: 14, y: 8)
        .shadow(color: tint.opacity(0.20), radius: 22, y: 10)
    }
}
```

- [ ] **Step 2: QuadrantCardView.body 교체** (TodoRowCompact·dropDestination은 그대로):

```swift
    var body: some View {
        NavigationLink(value: quadrant) {
            InkGlassCard(tint: quadrant.tint) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(quadrant.name)
                            .font(.headline)
                            .foregroundStyle(.white)
                        Spacer()
                        Text("\(items.count)")
                            .font(.subheadline.bold())
                            .foregroundStyle(.white.opacity(0.9))
                    }
                    Text(quadrant.subtitle)
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.85))
                    Divider()
                        .padding(.top, 2)
                    ForEach(items.prefix(4)) { item in
                        TodoRowCompact(item: item)
                    }
                    if items.isEmpty {
                        Text("비어 있음")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 0)
                }
                .padding(14)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
        }
        .buttonStyle(.plain)
        .dropDestination(for: String.self) { ids, _ in
            var moved = false
            for idString in ids {
                guard let id = UUID(uuidString: idString),
                      let item = store.todo(id: id),
                      item.quadrant != quadrant else { continue }
                try? store.move(item, to: quadrant)
                moved = true
            }
            return moved
        }
    }
```

- [ ] **Step 3: MatrixView 칩 교체** — tagFilterBar의 버튼 라벨(글래스 칩 블록)을:

```swift
                        ZStack {
                            if selectedTag == tag {
                                Capsule()
                                    .fill(Color.accentColor.opacity(0.85))
                                    .blur(radius: 4)
                                    .padding(2)
                            }
                            Text("#\(tag)")
                                .font(.caption)
                                .foregroundStyle(selectedTag == tag ? .white : .primary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .glassEffect(.clear.interactive(), in: .capsule)
                        }
```

- [ ] **Step 4: TodoEditorSheet 교체** — (a) `quadrantButton(_:)` 전체 교체 (선택 시 잉크 필이 유리 아래 깔리는 레퍼런스 문법):

```swift
    private func quadrantButton(_ q: Quadrant) -> some View {
        Button {
            quadrant = q
        } label: {
            ZStack {
                if quadrant == q {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(LinearGradient(colors: [q.tint, q.tint.opacity(0.65)],
                                             startPoint: .topLeading, endPoint: .bottomTrailing))
                        .blur(radius: 3)
                        .padding(3)
                }
                VStack(spacing: 2) {
                    Text(q.name).font(.subheadline.bold())
                    Text(q.subtitle).font(.caption2)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .foregroundStyle(quadrant == q ? AnyShapeStyle(.white) : AnyShapeStyle(q.tint))
                .glassEffect(.clear.interactive(), in: .rect(cornerRadius: 12))
            }
        }
        .buttonStyle(.plain)
    }
```

(b) `aiSuggestionSection`의 제안 박스 — 기존 `.background(PaperPanel...)` + `.glassSlab(...)` 두 modifier를 제거하고, 제안 VStack 전체를 `InkGlassCard`로 감싼다:

```swift
            if let suggestion {
                InkGlassCard(tint: suggestion.quadrant.tint, cornerRadius: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("제안: \(suggestion.quadrant.name) (\(suggestion.quadrant.subtitle))")
                            .font(.subheadline.bold())
                            .foregroundStyle(.white)
                        Text(suggestion.reason)
                            .font(.caption)
                            .foregroundStyle(.primary)
                        Button("이 사분면 적용") {
                            quadrant = suggestion.quadrant
                        }
                        .font(.caption.bold())
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
```

- [ ] **Step 5: 빌드 + 테스트** — `PaperPanel`/`glassSlab` 참조가 모두 사라졌는지 `grep -rn "PaperPanel\|glassSlab" App/ Widget/`으로 확인 (0건이어야 함), 빌드 SUCCEEDED, 테스트 45개.

- [ ] **Step 6: 커밋**

```bash
git add App EisenhowerMatrix.xcodeproj
git commit -m "feat: 잉크 언더 글래스 r2 — 무색 유리 아래 채도 높은 잉크 (앱 화면)"
```

---

### Task 2: 위젯 r2 + 스모크 스크린샷

**Files:**
- Modify: `Widget/MatrixWidgetViews.swift`

- [ ] **Step 1: medium/large 셀 배경 교체** — 기존 4겹 ZStack 배경을 (cornerRadius: medium 10, large 10 유지):

```swift
        .background {
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color(.systemBackground).opacity(0.45))
                RoundedRectangle(cornerRadius: 10)
                    .fill(
                        LinearGradient(
                            stops: [
                                .init(color: q.tint.opacity(0.90), location: 0),
                                .init(color: q.tint.opacity(0.35), location: 0.45),
                                .init(color: q.tint.opacity(0.05), location: 1)
                            ],
                            startPoint: .top, endPoint: .bottom))
                RoundedRectangle(cornerRadius: 10)
                    .strokeBorder(
                        LinearGradient(colors: [.white.opacity(0.8), .white.opacity(0.08)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing),
                        lineWidth: 1)
            }
        }
```

그리고 두 셀의 헤더 텍스트 색을 잉크 위에서 읽히도록 교체:
- `Text(q.name)`: `.foregroundStyle(q.tint)` → `.foregroundStyle(.white)`
- 카운트 `Text("\(snapshot.count(for: q))")`: `.foregroundStyle(.secondary)` → `.foregroundStyle(.white.opacity(0.85))`
- 항목 행 텍스트·토글 버튼 색은 그대로 (하단 옅은 영역).

- [ ] **Step 2: SmallMatrixView 배경 교체** — 기존 4겹 ZStack을 같은 문법으로 (cornerRadius 14, tint는 `Color.red`):

```swift
        .background {
            ZStack {
                RoundedRectangle(cornerRadius: 14)
                    .fill(Color(.systemBackground).opacity(0.45))
                RoundedRectangle(cornerRadius: 14)
                    .fill(
                        LinearGradient(
                            stops: [
                                .init(color: Color.red.opacity(0.85), location: 0),
                                .init(color: Color.red.opacity(0.30), location: 0.4),
                                .init(color: Color.red.opacity(0.04), location: 1)
                            ],
                            startPoint: .top, endPoint: .bottom))
                RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(
                        LinearGradient(colors: [.white.opacity(0.8), .white.opacity(0.08)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing),
                        lineWidth: 1)
            }
        }
```

라벨 `Label("즉시 실행", ...)`의 `.foregroundStyle(.red)` → `.foregroundStyle(.white)`.

- [ ] **Step 3: 빌드 + 스모크** — 빌드 SUCCEEDED 후 iPhone 17 Pro에서 실행, **할 일이 보이는 상태가 중요하므로** 다음으로 샘플 데이터를 주입한다: 앱 실행 → `simctl openurl`로 검증 불가하므로, 대신 라이트/다크 빈 화면 + 사분면 상세 화면 스크린샷:

```bash
SIM=CB468BB4-FAF0-4A19-A5AB-82DB4BA79BFF
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcrun simctl boot $SIM 2>/dev/null || true
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcrun simctl install $SIM build/Build/Products/Debug-iphonesimulator/EisenhowerMatrix.app
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcrun simctl launch $SIM com.gunwoo.eisenhower
sleep 6
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcrun simctl io $SIM screenshot /tmp/ink-light.png
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcrun simctl ui $SIM appearance dark
sleep 2
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcrun simctl io $SIM screenshot /tmp/ink-dark.png
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcrun simctl ui $SIM appearance light
```

Read로 확인: 카드 상단이 선명한 사분면 색(잉크)으로 빛나고 아래로 갈수록 사라지는지, 흰 글레어 라인이 좌상단에 보이는지, "겉에 칠한 색" 느낌이 아닌지. 텍스트 대비 문제가 보이면 잉크 stops의 opacity를 ±0.1 내에서 조정 후 재촬영하고 보고. 파일 삭제 금지.

- [ ] **Step 4: 커밋**

```bash
git add Widget EisenhowerMatrix.xcodeproj
git commit -m "feat: 위젯 잉크 언더 글래스 r2 — 잉크 그라데이션 + 글레어"
```

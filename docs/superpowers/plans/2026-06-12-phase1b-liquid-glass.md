# Liquid Glass 리디자인 구현 계획 (Phase 1b)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 앱·위젯에 "유리 슬래브 안의 종이" Liquid Glass 디자인 적용 (스펙: `docs/superpowers/specs/2026-06-12-liquid-glass-redesign.md`)

**Architecture:** 재사용 컴포넌트(AmbientBackground·PaperPanel·GlassSlab)를 `App/Views/GlassStyle.swift`에 모으고 각 화면이 가져다 쓴다. 위젯은 glassEffect 미지원이라 머티리얼 조합으로 동일 컨셉 구현. 배포 타겟 iOS 26.0 상향 (MatrixCore 패키지는 불변).

**Tech Stack:** iOS 26 SwiftUI (`glassEffect`/`GlassEffectContainer`/`MeshGradient`) + 기존 스택

---

## 공통 사항

- 작업 디렉토리: `/Users/igeon-u/Documents/아이젠아워매트릭스앱`, 브랜치 `feat/nudge-features`
- 모든 명령에 `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer` prefix
- **시뮬레이터가 바뀐다**: 이번 단계부터 **iPhone 17 Pro (iOS 26.4)** 사용 —
  `-destination 'platform=iOS Simulator,id=CB468BB4-FAF0-4A19-A5AB-82DB4BA79BFF'`
- **앱 빌드**: `xcodegen generate` 후
  `DEVELOPER_DIR=... xcodebuild -project EisenhowerMatrix.xcodeproj -scheme EisenhowerMatrix -destination 'platform=iOS Simulator,id=CB468BB4-FAF0-4A19-A5AB-82DB4BA79BFF' -derivedDataPath build build CODE_SIGNING_ALLOWED=NO`
- 패키지 테스트: `swift test --package-path MatrixCore` (45개, 회귀 확인용)
- **API 주의**: 아래 글래스 API 시그니처(`glassEffect(_:in:)`, `Glass.regular.tint(_).interactive()`, `GlassEffectContainer`)가 SDK와 미세하게 다르면 **의미를 유지한 채 최소 수정**하고 보고서에 명시하라. 컴파일 안 되는 부분을 통째로 삭제하는 것은 금지.
- 커밋 트레일러: `Co-Authored-By: Claude Fable 5 <noreply@anthropic.com>`

---

### Task 1: 배포 타겟 iOS 26 상향

**Files:**
- Modify: `project.yml`

- [ ] **Step 1**: `project.yml`의 `options.deploymentTarget.iOS`를 `"17.0"` → `"26.0"`으로 변경.

- [ ] **Step 2**: 앱 빌드 (iPhone 17 Pro destination). 기대: `** BUILD SUCCEEDED **`.
  (iOS 17 전용 분기가 없으므로 에러가 없어야 정상. deprecation 경고는 기록만.)

- [ ] **Step 3**: 커밋

```bash
git add project.yml EisenhowerMatrix.xcodeproj
git commit -m "feat: 배포 타겟 iOS 26.0 상향 (Liquid Glass 준비)"
```

---

### Task 2: 디자인 시스템 + 앱 화면 글래스화

**Files:**
- Create: `App/Views/GlassStyle.swift`
- Modify: `App/Views/QuadrantCardView.swift` (전체 교체)
- Modify: `App/Views/MatrixView.swift` (배경·컨테이너·칩)
- Modify: `App/Views/QuadrantDetailView.swift` (배경)
- Modify: `App/Views/TodoEditorSheet.swift` (사분면 버튼·AI 박스)

- [ ] **Step 1: GlassStyle.swift 작성**

```swift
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
```

- [ ] **Step 2: QuadrantCardView 전체 교체** — "유리 슬래브 안의 종이" 구조 (기존 dropDestination·TodoRowCompact 로직 유지):

```swift
import SwiftUI
import MatrixCore

struct QuadrantCardView: View {
    @Environment(TodoStore.self) private var store
    let quadrant: Quadrant
    let items: [TodoItem]  // 미완료, 정렬 완료

    var body: some View {
        NavigationLink(value: quadrant) {
            ZStack {
                PaperPanel()
                    .padding(8)
                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(quadrant.name)
                            .font(.headline)
                            .foregroundStyle(quadrant.tint)
                        Spacer()
                        Text("\(items.count)")
                            .font(.subheadline.bold())
                            .foregroundStyle(.secondary)
                    }
                    Text(quadrant.subtitle)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Divider()
                    ForEach(items.prefix(4)) { item in
                        TodoRowCompact(item: item)
                    }
                    if items.isEmpty {
                        Text("비어 있음")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                    Spacer(minLength: 0)
                }
                .padding(16)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .buttonStyle(.plain)
        .glassSlab(tint: quadrant.tint)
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
}

struct TodoRowCompact: View {
    @Environment(TodoStore.self) private var store
    let item: TodoItem

    var body: some View {
        HStack(spacing: 6) {
            Button {
                TodoActions.toggle(item, store: store)
            } label: {
                Image(systemName: item.isDone ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(item.quadrant.tint)
            }
            .buttonStyle(.borderless)
            Text(item.title)
                .font(.caption)
                .strikethrough(item.isDone)
                .lineLimit(1)
            if item.isOverdue() {
                Image(systemName: "exclamationmark.circle.fill")
                    .font(.caption2)
                    .foregroundStyle(.red)
            }
        }
        .draggable(item.id.uuidString)
    }
}
```

- [ ] **Step 3: MatrixView 수정** — 세 군데:

(a) Grid를 `GlassEffectContainer`로 감싼다 (검색 분기 안 기존 Grid 블록):

```swift
                    GlassEffectContainer(spacing: 12) {
                        Grid(horizontalSpacing: 12, verticalSpacing: 12) {
                            GridRow {
                                QuadrantCardView(quadrant: .q1, items: items(in: .q1))
                                QuadrantCardView(quadrant: .q2, items: items(in: .q2))
                            }
                            GridRow {
                                QuadrantCardView(quadrant: .q3, items: items(in: .q3))
                                QuadrantCardView(quadrant: .q4, items: items(in: .q4))
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.bottom, 8)
                    }
```

(b) `VStack(spacing: 8) { ... }` 직후(같은 체인 맨 앞)에 배경 추가:

```swift
            .background(AmbientBackground())
```

(c) `tagFilterBar`의 칩 버튼 라벨을 글래스로 교체 — 기존 `Text("#\(tag)")...background(Capsule()...)` 블록을:

```swift
                        Text("#\(tag)")
                            .font(.caption)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .glassEffect(
                                .regular
                                    .tint(selectedTag == tag ? Color.accentColor.opacity(0.45) : Color.clear.opacity(0))
                                    .interactive(),
                                in: .capsule)
```

(d) `searchResultsList`의 `List`에 modifier 추가:

```swift
        .scrollContentBackground(.hidden)
```

- [ ] **Step 4: QuadrantDetailView 배경** — `List { ... }` 체인에 추가 (`.navigationTitle` 앞):

```swift
        .scrollContentBackground(.hidden)
        .background(AmbientBackground(intensity: 0.6))
```

- [ ] **Step 5: TodoEditorSheet 글래스화** — 두 군데:

(a) `quadrantButton(_:)` 전체 교체:

```swift
    private func quadrantButton(_ q: Quadrant) -> some View {
        Button {
            quadrant = q
        } label: {
            VStack(spacing: 2) {
                Text(q.name).font(.subheadline.bold())
                Text(q.subtitle).font(.caption2)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
        }
        .buttonStyle(.plain)
        .foregroundStyle(q.tint.opacity(quadrant == q ? 1.0 : 0.7))
        .glassEffect(.regular.tint(q.tint.opacity(quadrant == q ? 0.45 : 0.15)).interactive(),
                     in: .rect(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(.white.opacity(quadrant == q ? 0.5 : 0), lineWidth: 1)
        )
    }
```

(b) `aiSuggestionSection`의 제안 박스 — `.background(RoundedRectangle(cornerRadius: 8).fill(Color(.systemGray6)))`를 다음으로 교체:

```swift
                .background(PaperPanel(cornerRadius: 10).padding(2))
                .glassSlab(tint: suggestion.quadrant.tint, cornerRadius: 12)
```

- [ ] **Step 6: 빌드 + 테스트** — 앱 빌드 SUCCEEDED + 패키지 테스트 45개.

- [ ] **Step 7: 커밋**

```bash
git add App EisenhowerMatrix.xcodeproj
git commit -m "feat: Liquid Glass 디자인 — 유리 슬래브 안의 종이 (앱 화면)"
```

---

### Task 3: 위젯 머티리얼 글래스 + 스모크

**Files:**
- Modify: `Widget/MatrixWidgetViews.swift`

- [ ] **Step 1: 셀 배경 교체** — `MediumMatrixView.quadrantCell`과 `LargeMatrixView.quadrantCell`의 `.background(RoundedRectangle(...).fill(q.tint.opacity(0.12)))`를 (cornerRadius는 각각 기존 값 8/10 유지):

```swift
        .background {
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color(.systemBackground).opacity(0.55))   // 종이
                RoundedRectangle(cornerRadius: 10)
                    .fill(.ultraThinMaterial)                        // 유리
                RoundedRectangle(cornerRadius: 10)
                    .fill(q.tint.opacity(0.10))                      // 색 비침
                RoundedRectangle(cornerRadius: 10)
                    .strokeBorder(
                        LinearGradient(colors: [.white.opacity(0.55), .white.opacity(0.05)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing),
                        lineWidth: 1)                                // 유리 모서리 하이라이트
            }
        }
```

- [ ] **Step 2: SmallMatrixView 패널화** — 최상위 `VStack` 체인의 `.frame(maxWidth: .infinity, alignment: .leading)` 뒤에 추가:

```swift
        .padding(10)
        .background {
            ZStack {
                RoundedRectangle(cornerRadius: 14)
                    .fill(Color(.systemBackground).opacity(0.55))
                RoundedRectangle(cornerRadius: 14)
                    .fill(.ultraThinMaterial)
                RoundedRectangle(cornerRadius: 14)
                    .fill(Color.red.opacity(0.08))
                RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(
                        LinearGradient(colors: [.white.opacity(0.55), .white.opacity(0.05)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing),
                        lineWidth: 1)
            }
        }
```

- [ ] **Step 3: 빌드 + 스모크 스크린샷**

앱 빌드 후 iPhone 17 Pro에서 실행, 샘플 데이터를 넣고 라이트/다크 스크린샷:

```bash
SIM=CB468BB4-FAF0-4A19-A5AB-82DB4BA79BFF
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcrun simctl boot $SIM 2>/dev/null || true
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcrun simctl install $SIM build/Build/Products/Debug-iphonesimulator/EisenhowerMatrix.app
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcrun simctl launch $SIM com.gunwoo.eisenhower
sleep 6
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcrun simctl io $SIM screenshot /tmp/glass-light.png
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcrun simctl ui $SIM appearance dark
sleep 2
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcrun simctl io $SIM screenshot /tmp/glass-dark.png
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcrun simctl ui $SIM appearance light
```

두 스크린샷을 Read 도구로 열어 카드가 유리+종이 질감으로 보이는지, 다크 모드에서 깨지지 않는지 확인. 파일은 삭제하지 말 것 (컨트롤러가 사용자에게 전송).

- [ ] **Step 4: 커밋**

```bash
git add Widget EisenhowerMatrix.xcodeproj
git commit -m "feat: 위젯 머티리얼 글래스 — 종이+유리 셀 배경"
```

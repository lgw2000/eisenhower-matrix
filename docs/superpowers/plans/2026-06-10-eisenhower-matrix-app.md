# 아이젠하워 매트릭스 iOS 앱 구현 계획

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 홈/잠금화면 위젯, Siri(App Intents), 원격 Ollama LLM 사분면 분류를 갖춘 아이젠하워 매트릭스 iOS 앱 (스펙: `docs/superpowers/specs/2026-06-10-eisenhower-matrix-app-design.md`)

**Architecture:** 로컬 Swift 패키지 `MatrixCore`(SwiftData 모델·저장소·Ollama 클라이언트·설정)를 앱 타겟과 위젯 익스텐션이 공유한다. App Group `group.com.example.eisenhower`로 데이터를 공유하고, XcodeGen으로 프로젝트를 생성한다. 핵심 로직은 전부 MatrixCore에 두고 `swift test`(macOS)로 TDD한다.

**Tech Stack:** Swift / SwiftUI / SwiftData / WidgetKit / AppIntents / UserNotifications / Swift Testing / XcodeGen

---

## 공통 사항 (모든 태스크에 적용)

- 작업 디렉토리: `/Users/USER/Documents/아이젠아워매트릭스앱`
- 이 머신의 활성 개발자 디렉토리가 CommandLineTools라서 **모든** `swift` / `xcodebuild` / `xcrun` 명령 앞에 반드시 `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer`를 붙인다.
- 패키지 테스트 실행 명령 (이하 "**패키지 테스트**"로 지칭):
  ```bash
  DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test --package-path MatrixCore
  ```
- 시뮬레이터 빌드 명령 (이하 "**앱 빌드**"로 지칭, Task 9부터 사용):
  ```bash
  xcodegen generate
  DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild \
    -project EisenhowerMatrix.xcodeproj -scheme EisenhowerMatrix \
    -destination 'platform=iOS Simulator,name=iPhone 16 Pro' \
    -derivedDataPath build build CODE_SIGNING_ALLOWED=NO
  ```
  기대 출력: `** BUILD SUCCEEDED **`
- 커밋 메시지 끝에 항상 다음을 붙인다:
  ```
  Co-Authored-By: Claude Fable 5 <noreply@anthropic.com>
  ```

## 파일 구조 (최종)

```
project.yml                          # XcodeGen 프로젝트 정의
.gitignore
MatrixCore/
  Package.swift
  Sources/MatrixCore/
    AppGroup.swift                   # App Group ID 상수
    Quadrant.swift                   # 사분면 enum (+SwiftUI tint)
    TodoItem.swift                   # SwiftData @Model
    TodoSorting.swift                # 정렬·우선순위 로직
    MatrixSnapshot.swift             # 위젯/인텐트용 읽기 스냅샷
    TodoStore.swift                  # 저장소 (ModelContainer 래퍼)
    AppSettings.swift                # App Group UserDefaults 설정
    QuadrantResolver.swift           # 수동/LLM/폴백 사분면 결정 로직
    Ollama/ClassifierPrompt.swift    # LLM 프롬프트 빌더
    Ollama/OllamaClient.swift        # /api/chat, /api/tags 클라이언트
  Tests/MatrixCoreTests/
    QuadrantTests.swift
    TodoSortingTests.swift
    MatrixSnapshotTests.swift
    TodoStoreTests.swift
    AppSettingsTests.swift
    ClassifierPromptTests.swift
    OllamaClientTests.swift
    QuadrantResolverTests.swift
    MockURLProtocol.swift
App/
  EisenhowerMatrixApp.swift          # @main
  NotificationScheduler.swift        # 로컬 알림 예약/취소
  Views/
    MatrixView.swift                 # 메인 2×2 매트릭스 화면
    QuadrantCardView.swift           # 사분면 카드 (+간단 행 뷰)
    QuadrantDetailView.swift         # 사분면 상세 목록
    TodoEditorSheet.swift            # 추가/편집 시트 (+AI 분류 제안)
    SettingsView.swift               # 설정 (LLM 모드, Ollama URL/모델)
  Intents/
    QuadrantAppEnum.swift            # AppEnum (Siri 파라미터)
    AddTodoIntent.swift              # Siri 할 일 추가
    GetTodosIntent.swift             # Siri 할 일 조회
    MatrixShortcuts.swift            # AppShortcutsProvider (한국어 문구)
Widget/
  MatrixWidgetBundle.swift           # @main WidgetBundle
  MatrixProvider.swift               # TimelineProvider
  MatrixWidgetViews.swift            # 홈 3종 + 잠금화면 3종 뷰
  ToggleTodoIntent.swift             # 위젯 완료 체크 인텐트
```

(`App/Info.plist`, `App/EisenhowerMatrix.entitlements`, `Widget/Info.plist`, `Widget/MatrixWidget.entitlements`는 `xcodegen generate`가 project.yml의 `info.properties` / `entitlements.properties`에서 자동 생성한다.)

---

### Task 1: 저장소 초기화 (.gitignore)

**Files:**
- Create: `.gitignore`

- [ ] **Step 1: .gitignore 작성**

```gitignore
.DS_Store
build/
xcuserdata/
*.xcuserstate
MatrixCore/.build/
MatrixCore/.swiftpm/
```

- [ ] **Step 2: 커밋**

```bash
git add .gitignore
git commit -m "chore: .gitignore 추가"
```

---

### Task 2: MatrixCore 패키지 골격 + Quadrant enum

**Files:**
- Create: `MatrixCore/Package.swift`
- Create: `MatrixCore/Sources/MatrixCore/AppGroup.swift`
- Create: `MatrixCore/Sources/MatrixCore/Quadrant.swift`
- Test: `MatrixCore/Tests/MatrixCoreTests/QuadrantTests.swift`

- [ ] **Step 1: Package.swift 작성**

```swift
// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "MatrixCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "MatrixCore", targets: ["MatrixCore"])
    ],
    targets: [
        .target(
            name: "MatrixCore",
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        .testTarget(
            name: "MatrixCoreTests",
            dependencies: ["MatrixCore"],
            swiftSettings: [.swiftLanguageMode(.v5)]
        )
    ]
)
```

- [ ] **Step 2: 실패하는 테스트 작성** — `MatrixCore/Tests/MatrixCoreTests/QuadrantTests.swift`

```swift
import Testing
@testable import MatrixCore

@Suite("Quadrant")
struct QuadrantTests {
    @Test func rawValues() {
        #expect(Quadrant.q1.rawValue == 1)
        #expect(Quadrant.q4.rawValue == 4)
        #expect(Quadrant.allCases.count == 4)
    }

    @Test func names() {
        #expect(Quadrant.q1.name == "즉시 실행")
        #expect(Quadrant.q2.name == "계획")
        #expect(Quadrant.q3.name == "위임")
        #expect(Quadrant.q4.name == "제거")
    }

    @Test func subtitles() {
        #expect(Quadrant.q1.subtitle == "긴급 · 중요")
        #expect(Quadrant.q2.subtitle == "중요")
        #expect(Quadrant.q3.subtitle == "긴급")
        #expect(Quadrant.q4.subtitle == "긴급·중요 아님")
    }

    @Test func ordering() {
        #expect(Quadrant.q1 < Quadrant.q2)
        #expect(Quadrant.allCases.sorted() == [.q1, .q2, .q3, .q4])
    }
}
```

- [ ] **Step 3: 테스트 실패 확인**

패키지 테스트 실행. 기대: 컴파일 에러 `cannot find 'Quadrant' in scope` (소스가 없으므로 실패).

빈 소스 디렉토리면 패키지 자체가 빌드되지 않으므로 Step 4의 파일을 만들기 전 실패 확인은 컴파일 에러로 충분하다.

- [ ] **Step 4: 구현** — `MatrixCore/Sources/MatrixCore/AppGroup.swift`

```swift
import Foundation

public enum AppGroup {
    public static let id = "group.com.example.eisenhower"
}
```

`MatrixCore/Sources/MatrixCore/Quadrant.swift`:

```swift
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
```

- [ ] **Step 5: 테스트 통과 확인**

패키지 테스트 실행. 기대: `Test run with 4 tests ... passed`

- [ ] **Step 6: 커밋**

```bash
git add MatrixCore
git commit -m "feat: MatrixCore 패키지 골격과 Quadrant enum"
```

---

### Task 3: TodoItem 모델 + TodoSorting

**Files:**
- Create: `MatrixCore/Sources/MatrixCore/TodoItem.swift`
- Create: `MatrixCore/Sources/MatrixCore/TodoSorting.swift`
- Test: `MatrixCore/Tests/MatrixCoreTests/TodoSortingTests.swift`

- [ ] **Step 1: 실패하는 테스트 작성** — `MatrixCore/Tests/MatrixCoreTests/TodoSortingTests.swift`

```swift
import Foundation
import Testing
@testable import MatrixCore

@Suite("TodoSorting")
struct TodoSortingTests {
    private func item(_ title: String, q: Quadrant = .q1, due: Date? = nil,
                      created: Date = Date(timeIntervalSince1970: 0),
                      done: Bool = false) -> TodoItem {
        let it = TodoItem(title: title, quadrant: q, dueDate: due, createdAt: created)
        if done { it.isDone = true }
        return it
    }

    @Test func displayOrder_dueDateAscending_nilsLast_thenCreatedAt() {
        let d1 = Date(timeIntervalSince1970: 1_000)
        let d2 = Date(timeIntervalSince1970: 2_000)
        let a = item("마감 늦음", due: d2)
        let b = item("마감 빠름", due: d1)
        let c = item("마감 없음·먼저 생성", created: Date(timeIntervalSince1970: 10))
        let d = item("마감 없음·나중 생성", created: Date(timeIntervalSince1970: 20))
        let sorted = TodoSorting.displayOrder([d, a, c, b])
        #expect(sorted.map(\.title) == ["마감 빠름", "마감 늦음", "마감 없음·먼저 생성", "마감 없음·나중 생성"])
    }

    @Test func priorityOrder_quadrantFirst_thenDisplayOrder() {
        let q2Item = item("계획 일", q: .q2, due: Date(timeIntervalSince1970: 1))
        let q1Late = item("급한 일 B", q: .q1, due: Date(timeIntervalSince1970: 500))
        let q1Early = item("급한 일 A", q: .q1, due: Date(timeIntervalSince1970: 100))
        let sorted = TodoSorting.priorityOrder([q2Item, q1Late, q1Early])
        #expect(sorted.map(\.title) == ["급한 일 A", "급한 일 B", "계획 일"])
    }

    @Test func quadrantAccessor_wrapsRawValue() {
        let it = item("아무거나", q: .q3)
        #expect(it.quadrantRaw == 3)
        it.quadrant = .q4
        #expect(it.quadrantRaw == 4)
        it.quadrantRaw = 99  // 저장 손상 시 안전한 기본값
        #expect(it.quadrant == .q2)
    }
}
```

- [ ] **Step 2: 테스트 실패 확인**

패키지 테스트 실행. 기대: 컴파일 에러 `cannot find 'TodoItem' in scope`

- [ ] **Step 3: 구현** — `MatrixCore/Sources/MatrixCore/TodoItem.swift`

```swift
import Foundation
import SwiftData

@Model
public final class TodoItem {
    public var id: UUID
    public var title: String
    public var quadrantRaw: Int
    public var isDone: Bool
    public var completedAt: Date?
    public var note: String
    public var dueDate: Date?
    public var reminderDate: Date?
    public var tags: [String]
    public var createdAt: Date
    public var llmReason: String?

    /// 손상된 rawValue는 Q2(계획)로 안전하게 매핑한다.
    public var quadrant: Quadrant {
        get { Quadrant(rawValue: quadrantRaw) ?? .q2 }
        set { quadrantRaw = newValue.rawValue }
    }

    public init(title: String,
                quadrant: Quadrant,
                note: String = "",
                dueDate: Date? = nil,
                reminderDate: Date? = nil,
                tags: [String] = [],
                llmReason: String? = nil,
                createdAt: Date = .now) {
        self.id = UUID()
        self.title = title
        self.quadrantRaw = quadrant.rawValue
        self.isDone = false
        self.completedAt = nil
        self.note = note
        self.dueDate = dueDate
        self.reminderDate = reminderDate
        self.tags = tags
        self.createdAt = createdAt
        self.llmReason = llmReason
    }
}
```

`MatrixCore/Sources/MatrixCore/TodoSorting.swift`:

```swift
import Foundation

public enum TodoSorting {
    /// 마감일 오름차순, 마감일 없는 항목은 뒤에 생성순.
    public static func displayOrder(_ items: [TodoItem]) -> [TodoItem] {
        items.sorted { a, b in
            switch (a.dueDate, b.dueDate) {
            case let (l?, r?) where l != r:
                return l < r
            case (.some, nil):
                return true
            case (nil, .some):
                return false
            default:
                return a.createdAt < b.createdAt
            }
        }
    }

    /// 사분면 우선순위(Q1→Q4), 사분면 안에서는 displayOrder.
    public static func priorityOrder(_ items: [TodoItem]) -> [TodoItem] {
        Quadrant.allCases.flatMap { q in
            displayOrder(items.filter { $0.quadrant == q })
        }
    }
}
```

- [ ] **Step 4: 테스트 통과 확인**

패키지 테스트 실행. 기대: 전체 통과 (7 tests passed)

- [ ] **Step 5: 커밋**

```bash
git add MatrixCore
git commit -m "feat: TodoItem SwiftData 모델과 TodoSorting 정렬 로직"
```

---

### Task 4: MatrixSnapshot (위젯/인텐트용 읽기 모델)

**Files:**
- Create: `MatrixCore/Sources/MatrixCore/MatrixSnapshot.swift`
- Test: `MatrixCore/Tests/MatrixCoreTests/MatrixSnapshotTests.swift`

- [ ] **Step 1: 실패하는 테스트 작성** — `MatrixCore/Tests/MatrixCoreTests/MatrixSnapshotTests.swift`

```swift
import Foundation
import Testing
@testable import MatrixCore

@Suite("MatrixSnapshot")
struct MatrixSnapshotTests {
    private func item(_ title: String, q: Quadrant, due: Date? = nil, done: Bool = false) -> TodoItem {
        let it = TodoItem(title: title, quadrant: q, dueDate: due)
        it.isDone = done
        return it
    }

    @Test func countsExcludeDone() {
        let items = [
            item("a", q: .q1), item("b", q: .q1), item("c", q: .q1, done: true),
            item("d", q: .q3)
        ]
        let snap = MatrixSnapshot(items: items)
        #expect(snap.count(for: .q1) == 2)
        #expect(snap.count(for: .q2) == 0)
        #expect(snap.count(for: .q3) == 1)
    }

    @Test func topIsLimitedToThree_sorted() {
        let items = (1...5).map { i in
            item("일\(i)", q: .q2, due: Date(timeIntervalSince1970: Double(i * 100)))
        }
        let snap = MatrixSnapshot(items: items)
        let top = snap.top(for: .q2)
        #expect(top.count == 3)
        #expect(top.map(\.title) == ["일1", "일2", "일3"])
    }

    @Test func nextUp_prefersQ1ThenDueDate() {
        let items = [
            item("계획 일", q: .q2, due: Date(timeIntervalSince1970: 1)),
            item("급한 일", q: .q1, due: Date(timeIntervalSince1970: 9_999)),
            item("끝난 급한 일", q: .q1, done: true)
        ]
        let snap = MatrixSnapshot(items: items)
        #expect(snap.nextUp?.title == "급한 일")
    }

    @Test func emptySnapshot() {
        let snap = MatrixSnapshot(items: [])
        #expect(snap.nextUp == nil)
        #expect(snap.count(for: .q1) == 0)
        #expect(snap.top(for: .q1).isEmpty)
    }
}
```

- [ ] **Step 2: 테스트 실패 확인**

패키지 테스트 실행. 기대: 컴파일 에러 `cannot find 'MatrixSnapshot' in scope`

- [ ] **Step 3: 구현** — `MatrixCore/Sources/MatrixCore/MatrixSnapshot.swift`

```swift
import Foundation
import SwiftData

/// 위젯·인텐트에서 쓰는 불변 표시용 항목.
public struct TodoSnapshot: Identifiable, Hashable, Sendable {
    public let id: UUID
    public let title: String
    public let quadrant: Quadrant
    public let dueDate: Date?

    public init(item: TodoItem) {
        self.id = item.id
        self.title = item.title
        self.quadrant = item.quadrant
        self.dueDate = item.dueDate
    }
}

/// 매트릭스 전체의 읽기 전용 스냅샷 (미완료 항목 기준).
public struct MatrixSnapshot: Sendable {
    public let counts: [Quadrant: Int]
    public let top: [Quadrant: [TodoSnapshot]]
    public let nextUp: TodoSnapshot?

    public init(items: [TodoItem]) {
        let incomplete = items.filter { !$0.isDone }
        var counts: [Quadrant: Int] = [:]
        var top: [Quadrant: [TodoSnapshot]] = [:]
        for q in Quadrant.allCases {
            let qItems = TodoSorting.displayOrder(incomplete.filter { $0.quadrant == q })
            counts[q] = qItems.count
            top[q] = qItems.prefix(3).map(TodoSnapshot.init)
        }
        self.counts = counts
        self.top = top
        self.nextUp = TodoSorting.priorityOrder(incomplete).first.map(TodoSnapshot.init)
    }

    public func count(for quadrant: Quadrant) -> Int { counts[quadrant] ?? 0 }
    public func top(for quadrant: Quadrant) -> [TodoSnapshot] { top[quadrant] ?? [] }

    public static let empty = MatrixSnapshot(items: [])

    /// 위젯 갤러리 미리보기용 샘플.
    public static var placeholder: MatrixSnapshot {
        MatrixSnapshot(items: [
            TodoItem(title: "보고서 마감", quadrant: .q1, dueDate: .now),
            TodoItem(title: "운동 계획 세우기", quadrant: .q2),
            TodoItem(title: "회의 일정 조율", quadrant: .q3),
            TodoItem(title: "SNS 둘러보기", quadrant: .q4)
        ])
    }

    /// App Group 컨테이너에서 직접 읽는다 (위젯 TimelineProvider용, 어떤 스레드에서든 호출 가능).
    public static func load() -> MatrixSnapshot {
        guard let container = try? TodoStore.makeContainer() else { return .empty }
        let context = ModelContext(container)
        let items = (try? context.fetch(FetchDescriptor<TodoItem>())) ?? []
        return MatrixSnapshot(items: items)
    }
}
```

주의: `load()`는 Task 5의 `TodoStore.makeContainer()`를 참조하므로 **Task 5 전까지 컴파일되지 않는다**. 이 Step에서는 `load()` 메서드를 **제외하고** 작성하고, Task 5의 구현 단계에서 추가한다.

- [ ] **Step 4: 테스트 통과 확인**

패키지 테스트 실행. 기대: 전체 통과

- [ ] **Step 5: 커밋**

```bash
git add MatrixCore
git commit -m "feat: MatrixSnapshot 위젯용 읽기 모델"
```

---

### Task 5: TodoStore (저장소)

**Files:**
- Create: `MatrixCore/Sources/MatrixCore/TodoStore.swift`
- Modify: `MatrixCore/Sources/MatrixCore/MatrixSnapshot.swift` (`load()` 추가 — Task 4에 명시된 코드 그대로)
- Test: `MatrixCore/Tests/MatrixCoreTests/TodoStoreTests.swift`

- [ ] **Step 1: 실패하는 테스트 작성** — `MatrixCore/Tests/MatrixCoreTests/TodoStoreTests.swift`

```swift
import Foundation
import Testing
@testable import MatrixCore

@Suite("TodoStore")
@MainActor
struct TodoStoreTests {
    private func makeStore() throws -> TodoStore {
        TodoStore(container: try TodoStore.makeContainer(inMemory: true))
    }

    @Test func addInsertsItem() throws {
        let store = try makeStore()
        let item = try store.add(title: "보고서", quadrant: .q1, tags: ["업무"])
        #expect(item.title == "보고서")
        #expect(store.incompleteTodos().count == 1)
        #expect(store.incompleteTodos(in: .q2).isEmpty)
    }

    @Test func toggleDoneSetsCompletedAt() throws {
        let store = try makeStore()
        let item = try store.add(title: "x", quadrant: .q2)
        try store.toggleDone(item)
        #expect(item.isDone)
        #expect(item.completedAt != nil)
        try store.toggleDone(item)
        #expect(!item.isDone)
        #expect(item.completedAt == nil)
    }

    @Test func toggleDoneById() throws {
        let store = try makeStore()
        let item = try store.add(title: "x", quadrant: .q3)
        let toggled = try store.toggleDone(id: item.id)
        #expect(toggled?.isDone == true)
        #expect(try store.toggleDone(id: UUID()) == nil)
    }

    @Test func deleteRemovesItem() throws {
        let store = try makeStore()
        let item = try store.add(title: "x", quadrant: .q4)
        try store.delete(item)
        #expect(store.incompleteTodos().isEmpty)
    }

    @Test func incompleteTodosExcludesDone_andSorts() throws {
        let store = try makeStore()
        try store.add(title: "늦은 일", quadrant: .q1, dueDate: Date(timeIntervalSince1970: 2_000))
        try store.add(title: "빠른 일", quadrant: .q1, dueDate: Date(timeIntervalSince1970: 1_000))
        let done = try store.add(title: "끝난 일", quadrant: .q1)
        try store.toggleDone(done)
        let items = store.incompleteTodos(in: .q1)
        #expect(items.map(\.title) == ["빠른 일", "늦은 일"])
    }
}
```

- [ ] **Step 2: 테스트 실패 확인**

패키지 테스트 실행. 기대: 컴파일 에러 `cannot find 'TodoStore' in scope`

- [ ] **Step 3: 구현** — `MatrixCore/Sources/MatrixCore/TodoStore.swift`

```swift
import Foundation
import Observation
import SwiftData
#if os(iOS)
import WidgetKit
#endif

@MainActor
@Observable
public final class TodoStore {
    public let container: ModelContainer
    private var context: ModelContext { container.mainContext }

    public init(container: ModelContainer) {
        self.container = container
    }

    /// App Group 컨테이너(기본) 또는 인메모리(테스트) 컨테이너 생성.
    /// nonisolated: 위젯 TimelineProvider 등 어떤 스레드에서든 호출 가능.
    public nonisolated static func makeContainer(inMemory: Bool = false) throws -> ModelContainer {
        let schema = Schema([TodoItem.self])
        let config: ModelConfiguration
        if inMemory {
            config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        } else {
            config = ModelConfiguration(schema: schema, groupContainer: .identifier(AppGroup.id))
        }
        return try ModelContainer(for: schema, configurations: [config])
    }

    @discardableResult
    public func add(title: String,
                    quadrant: Quadrant,
                    note: String = "",
                    dueDate: Date? = nil,
                    reminderDate: Date? = nil,
                    tags: [String] = [],
                    llmReason: String? = nil) throws -> TodoItem {
        let item = TodoItem(title: title, quadrant: quadrant, note: note,
                            dueDate: dueDate, reminderDate: reminderDate,
                            tags: tags, llmReason: llmReason)
        context.insert(item)
        try save()
        return item
    }

    public func toggleDone(_ item: TodoItem) throws {
        item.isDone.toggle()
        item.completedAt = item.isDone ? .now : nil
        try save()
    }

    @discardableResult
    public func toggleDone(id: UUID) throws -> TodoItem? {
        let descriptor = FetchDescriptor<TodoItem>(predicate: #Predicate { $0.id == id })
        guard let item = try context.fetch(descriptor).first else { return nil }
        try toggleDone(item)
        return item
    }

    public func delete(_ item: TodoItem) throws {
        context.delete(item)
        try save()
    }

    public func incompleteTodos(in quadrant: Quadrant? = nil) -> [TodoItem] {
        let descriptor = FetchDescriptor<TodoItem>(predicate: #Predicate { !$0.isDone })
        let items = (try? context.fetch(descriptor)) ?? []
        if let quadrant {
            return TodoSorting.displayOrder(items.filter { $0.quadrant == quadrant })
        }
        return TodoSorting.priorityOrder(items)
    }

    /// 변경 저장 + 위젯 갱신. 편집 화면에서 모델을 직접 수정한 뒤에도 호출한다.
    public func save() throws {
        try context.save()
        reloadWidgets()
    }

    private func reloadWidgets() {
        #if os(iOS)
        WidgetCenter.shared.reloadAllTimelines()
        #endif
    }
}
```

같은 단계에서 `MatrixSnapshot.swift`에 Task 4 코드 블록에 있는 `load()` 메서드를 추가한다.

- [ ] **Step 4: 테스트 통과 확인**

패키지 테스트 실행. 기대: 전체 통과

- [ ] **Step 5: 커밋**

```bash
git add MatrixCore
git commit -m "feat: TodoStore 저장소와 MatrixSnapshot.load"
```

---

### Task 6: AppSettings (App Group UserDefaults)

**Files:**
- Create: `MatrixCore/Sources/MatrixCore/AppSettings.swift`
- Test: `MatrixCore/Tests/MatrixCoreTests/AppSettingsTests.swift`

- [ ] **Step 1: 실패하는 테스트 작성** — `MatrixCore/Tests/MatrixCoreTests/AppSettingsTests.swift`

```swift
import Foundation
import Testing
@testable import MatrixCore

@Suite("AppSettings", .serialized)
struct AppSettingsTests {
    private func makeSettings() -> AppSettings {
        let defaults = UserDefaults(suiteName: "AppSettingsTests")!
        defaults.removePersistentDomain(forName: "AppSettingsTests")
        return AppSettings(defaults: defaults)
    }

    @Test func defaults() {
        let s = makeSettings()
        #expect(s.llmModeEnabled == false)
        #expect(s.ollamaBaseURL == "http://localhost:11434")
        #expect(s.ollamaModel == "")
    }

    @Test func roundTrip() {
        let s = makeSettings()
        s.llmModeEnabled = true
        s.ollamaBaseURL = "http://192.168.0.10:11434"
        s.ollamaModel = "llama3.1"
        #expect(s.llmModeEnabled == true)
        #expect(s.ollamaBaseURL == "http://192.168.0.10:11434")
        #expect(s.ollamaModel == "llama3.1")
    }

    @Test func emptyBaseURLFallsBackToDefault() {
        let s = makeSettings()
        s.ollamaBaseURL = "   "
        #expect(s.ollamaBaseURL == "http://localhost:11434")
    }
}
```

- [ ] **Step 2: 테스트 실패 확인**

패키지 테스트 실행. 기대: 컴파일 에러 `cannot find 'AppSettings' in scope`

- [ ] **Step 3: 구현** — `MatrixCore/Sources/MatrixCore/AppSettings.swift`

```swift
import Foundation

/// SettingsView의 @AppStorage와 키를 공유한다.
public enum SettingsKeys {
    public static let llmModeEnabled = "llmModeEnabled"
    public static let ollamaBaseURL = "ollamaBaseURL"
    public static let ollamaModel = "ollamaModel"
}

public struct AppSettings {
    public static let defaultBaseURL = "http://localhost:11434"

    /// App Group 공유 스토리지. 시뮬레이터/실기기 공통.
    public static var shared: AppSettings {
        AppSettings(defaults: UserDefaults(suiteName: AppGroup.id) ?? .standard)
    }

    public let defaults: UserDefaults

    public init(defaults: UserDefaults) {
        self.defaults = defaults
    }

    public var llmModeEnabled: Bool {
        get { defaults.bool(forKey: SettingsKeys.llmModeEnabled) }
        nonmutating set { defaults.set(newValue, forKey: SettingsKeys.llmModeEnabled) }
    }

    public var ollamaBaseURL: String {
        get {
            let raw = defaults.string(forKey: SettingsKeys.ollamaBaseURL)?
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            return raw.isEmpty ? Self.defaultBaseURL : raw
        }
        nonmutating set { defaults.set(newValue, forKey: SettingsKeys.ollamaBaseURL) }
    }

    public var ollamaModel: String {
        get { defaults.string(forKey: SettingsKeys.ollamaModel) ?? "" }
        nonmutating set { defaults.set(newValue, forKey: SettingsKeys.ollamaModel) }
    }
}
```

- [ ] **Step 4: 테스트 통과 확인**

패키지 테스트 실행. 기대: 전체 통과

- [ ] **Step 5: 커밋**

```bash
git add MatrixCore
git commit -m "feat: AppSettings App Group 설정 저장"
```

---

### Task 7: ClassifierPrompt + OllamaClient

**Files:**
- Create: `MatrixCore/Sources/MatrixCore/Ollama/ClassifierPrompt.swift`
- Create: `MatrixCore/Sources/MatrixCore/Ollama/OllamaClient.swift`
- Test: `MatrixCore/Tests/MatrixCoreTests/ClassifierPromptTests.swift`
- Test: `MatrixCore/Tests/MatrixCoreTests/MockURLProtocol.swift`
- Test: `MatrixCore/Tests/MatrixCoreTests/OllamaClientTests.swift`

- [ ] **Step 1: 실패하는 테스트 작성** — `MatrixCore/Tests/MatrixCoreTests/ClassifierPromptTests.swift`

```swift
import Foundation
import Testing
@testable import MatrixCore

@Suite("ClassifierPrompt")
struct ClassifierPromptTests {
    @Test func systemPromptMentionsAllQuadrantsAndJSON() {
        for token in ["1", "2", "3", "4", "JSON", "quadrant", "reason"] {
            #expect(ClassifierPrompt.system.contains(token))
        }
    }

    @Test func userPromptIncludesFields() {
        let due = Date(timeIntervalSince1970: 1_750_000_000)  // 2025-06-15 UTC
        let now = Date(timeIntervalSince1970: 1_749_000_000)
        let prompt = ClassifierPrompt.user(title: "보고서 작성", note: "분기 실적", dueDate: due, now: now)
        #expect(prompt.contains("보고서 작성"))
        #expect(prompt.contains("분기 실적"))
        #expect(prompt.contains("마감일"))
        #expect(prompt.contains("오늘 날짜"))
    }

    @Test func userPromptOmitsEmptyOptionalFields() {
        let prompt = ClassifierPrompt.user(title: "산책", note: "", dueDate: nil, now: .now)
        #expect(!prompt.contains("메모"))
        #expect(!prompt.contains("마감일"))
    }
}
```

`MatrixCore/Tests/MatrixCoreTests/MockURLProtocol.swift`:

```swift
import Foundation

final class MockURLProtocol: URLProtocol {
    nonisolated(unsafe) static var handler: ((URLRequest) throws -> (HTTPURLResponse, Data))?

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func stopLoading() {}

    override func startLoading() {
        guard let handler = Self.handler else {
            client?.urlProtocol(self, didFailWithError: URLError(.unsupportedURL))
            return
        }
        do {
            let (response, data) = try handler(request)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    static func makeSession() -> URLSession {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockURLProtocol.self]
        return URLSession(configuration: config)
    }

    static func response(for request: URLRequest, status: Int = 200) -> HTTPURLResponse {
        HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: nil)!
    }
}
```

`MatrixCore/Tests/MatrixCoreTests/OllamaClientTests.swift`:

```swift
import Foundation
import Testing
@testable import MatrixCore

@Suite("OllamaClient", .serialized)
struct OllamaClientTests {
    private func makeClient(model: String = "llama3.1") -> OllamaClient {
        OllamaClient(baseURL: "http://example.com:11434", model: model,
                     session: MockURLProtocol.makeSession())
    }

    private func chatBody(content: String) -> Data {
        try! JSONSerialization.data(withJSONObject: ["message": ["role": "assistant", "content": content]])
    }

    @Test func classifySuccess() async throws {
        MockURLProtocol.handler = { request in
            #expect(request.url?.path == "/api/chat")
            #expect(request.httpMethod == "POST")
            return (MockURLProtocol.response(for: request),
                    self.chatBody(content: #"{"quadrant": 1, "reason": "마감이 임박했습니다."}"#))
        }
        let suggestion = try await makeClient().classify(title: "보고서", note: "", dueDate: nil)
        #expect(suggestion == QuadrantSuggestion(quadrant: .q1, reason: "마감이 임박했습니다."))
    }

    @Test func classifyServerError() async {
        MockURLProtocol.handler = { request in
            (MockURLProtocol.response(for: request, status: 500), Data())
        }
        await #expect(throws: OllamaError.serverError(500)) {
            _ = try await makeClient().classify(title: "x", note: "", dueDate: nil)
        }
    }

    @Test func classifyMalformedContent() async {
        MockURLProtocol.handler = { request in
            (MockURLProtocol.response(for: request), self.chatBody(content: "JSON 아님"))
        }
        await #expect(throws: OllamaError.invalidResponse) {
            _ = try await makeClient().classify(title: "x", note: "", dueDate: nil)
        }
    }

    @Test func classifyOutOfRangeQuadrant() async {
        MockURLProtocol.handler = { request in
            (MockURLProtocol.response(for: request), self.chatBody(content: #"{"quadrant": 7, "reason": "?"}"#))
        }
        await #expect(throws: OllamaError.invalidResponse) {
            _ = try await makeClient().classify(title: "x", note: "", dueDate: nil)
        }
    }

    @Test func classifyWithoutModelThrows() async {
        await #expect(throws: OllamaError.modelNotSet) {
            _ = try await makeClient(model: "").classify(title: "x", note: "", dueDate: nil)
        }
    }

    @Test func classifyInvalidBaseURL() async {
        let client = OllamaClient(baseURL: "", model: "m", session: MockURLProtocol.makeSession())
        await #expect(throws: OllamaError.invalidURL) {
            _ = try await client.classify(title: "x", note: "", dueDate: nil)
        }
    }

    @Test func listModels() async throws {
        MockURLProtocol.handler = { request in
            #expect(request.url?.path == "/api/tags")
            let body = try JSONSerialization.data(withJSONObject:
                ["models": [["name": "llama3.1:latest"], ["name": "qwen3:8b"]]])
            return (MockURLProtocol.response(for: request), body)
        }
        let models = try await makeClient().listModels()
        #expect(models == ["llama3.1:latest", "qwen3:8b"])
    }
}
```

- [ ] **Step 2: 테스트 실패 확인**

패키지 테스트 실행. 기대: 컴파일 에러 `cannot find 'ClassifierPrompt' in scope`

- [ ] **Step 3: 구현** — `MatrixCore/Sources/MatrixCore/Ollama/ClassifierPrompt.swift`

```swift
import Foundation

public enum ClassifierPrompt {
    public static let system = """
    너는 아이젠하워 매트릭스 분류 도우미다. 주어진 할 일을 아래 기준으로 분류한다.
    1: 긴급하고 중요함 (즉시 실행) — 마감 임박, 위기, 책임·목표에 직결
    2: 중요하지만 긴급하지 않음 (계획) — 장기 목표, 자기계발, 관계, 예방, 건강
    3: 긴급하지만 중요하지 않음 (위임) — 타인의 요청, 일부 회의·연락, 사소하지만 급한 일
    4: 긴급하지도 중요하지도 않음 (제거) — 시간 낭비, 불필요한 활동
    반드시 다음 형식의 JSON으로만 답한다: {"quadrant": 1~4 사이의 정수, "reason": "한 문장 이유(한국어)"}
    """

    public static func user(title: String, note: String, dueDate: Date?, now: Date = .now) -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        var lines = ["오늘 날짜: \(formatter.string(from: now))", "할 일 제목: \(title)"]
        if !note.isEmpty {
            lines.append("메모: \(note)")
        }
        if let dueDate {
            lines.append("마감일: \(formatter.string(from: dueDate))")
        }
        return lines.joined(separator: "\n")
    }
}
```

`MatrixCore/Sources/MatrixCore/Ollama/OllamaClient.swift`:

```swift
import Foundation

public struct QuadrantSuggestion: Equatable, Sendable {
    public let quadrant: Quadrant
    public let reason: String

    public init(quadrant: Quadrant, reason: String) {
        self.quadrant = quadrant
        self.reason = reason
    }
}

public enum OllamaError: LocalizedError, Equatable {
    case invalidURL
    case modelNotSet
    case serverError(Int)
    case invalidResponse

    public var errorDescription: String? {
        switch self {
        case .invalidURL: return "서버 URL이 올바르지 않습니다."
        case .modelNotSet: return "설정에서 모델명을 지정해 주세요."
        case .serverError(let code): return "서버 오류 (HTTP \(code))"
        case .invalidResponse: return "서버 응답을 해석할 수 없습니다."
        }
    }
}

public struct OllamaClient: Sendable {
    public let baseURL: String
    public let model: String
    public let timeout: TimeInterval
    let session: URLSession

    public init(baseURL: String, model: String, timeout: TimeInterval = 30, session: URLSession = .shared) {
        self.baseURL = baseURL
        self.model = model
        self.timeout = timeout
        self.session = session
    }

    public init(settings: AppSettings, timeout: TimeInterval = 30) {
        self.init(baseURL: settings.ollamaBaseURL, model: settings.ollamaModel, timeout: timeout)
    }

    public func classify(title: String, note: String, dueDate: Date?, now: Date = .now) async throws -> QuadrantSuggestion {
        guard !model.trimmingCharacters(in: .whitespaces).isEmpty else { throw OllamaError.modelNotSet }
        let url = try endpoint("api/chat")

        let schema: [String: Any] = [
            "type": "object",
            "properties": [
                "quadrant": ["type": "integer", "enum": [1, 2, 3, 4]],
                "reason": ["type": "string"]
            ],
            "required": ["quadrant", "reason"]
        ]
        let body: [String: Any] = [
            "model": model,
            "stream": false,
            "format": schema,
            "messages": [
                ["role": "system", "content": ClassifierPrompt.system],
                ["role": "user", "content": ClassifierPrompt.user(title: title, note: note, dueDate: dueDate, now: now)]
            ]
        ]

        var request = URLRequest(url: url, timeoutInterval: timeout)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let data = try await send(request)

        struct ChatResponse: Decodable {
            struct Message: Decodable { let content: String }
            let message: Message
        }
        struct ClassificationDTO: Decodable {
            let quadrant: Int
            let reason: String
        }
        guard let chat = try? JSONDecoder().decode(ChatResponse.self, from: data),
              let dto = try? JSONDecoder().decode(ClassificationDTO.self, from: Data(chat.message.content.utf8)),
              let quadrant = Quadrant(rawValue: dto.quadrant) else {
            throw OllamaError.invalidResponse
        }
        return QuadrantSuggestion(quadrant: quadrant, reason: dto.reason)
    }

    /// 설정 화면 연결 테스트: 서버의 모델 이름 목록.
    public func listModels() async throws -> [String] {
        var request = URLRequest(url: try endpoint("api/tags"), timeoutInterval: timeout)
        request.httpMethod = "GET"
        let data = try await send(request)

        struct TagsResponse: Decodable {
            struct Model: Decodable { let name: String }
            let models: [Model]
        }
        guard let tags = try? JSONDecoder().decode(TagsResponse.self, from: data) else {
            throw OllamaError.invalidResponse
        }
        return tags.models.map(\.name)
    }

    private func endpoint(_ path: String) throws -> URL {
        let trimmed = baseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard var url = URL(string: trimmed),
              let scheme = url.scheme?.lowercased(),
              ["http", "https"].contains(scheme) else {
            throw OllamaError.invalidURL
        }
        url.append(path: path)
        return url
    }

    private func send(_ request: URLRequest) async throws -> Data {
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw OllamaError.invalidResponse }
        guard (200..<300).contains(http.statusCode) else { throw OllamaError.serverError(http.statusCode) }
        return data
    }
}
```

- [ ] **Step 4: 테스트 통과 확인**

패키지 테스트 실행. 기대: 전체 통과

- [ ] **Step 5: 커밋**

```bash
git add MatrixCore
git commit -m "feat: OllamaClient 분류·모델 목록 API와 한국어 분류 프롬프트"
```

---

### Task 8: QuadrantResolver (수동/LLM/폴백 결정 로직)

**Files:**
- Create: `MatrixCore/Sources/MatrixCore/QuadrantResolver.swift`
- Test: `MatrixCore/Tests/MatrixCoreTests/QuadrantResolverTests.swift`

- [ ] **Step 1: 실패하는 테스트 작성** — `MatrixCore/Tests/MatrixCoreTests/QuadrantResolverTests.swift`

```swift
import Testing
@testable import MatrixCore

@Suite("QuadrantResolver")
struct QuadrantResolverTests {
    @Test func manualSelectionWins() async {
        let r = await QuadrantResolver.resolve(manual: .q3, llmEnabled: true) {
            QuadrantSuggestion(quadrant: .q1, reason: "무시되어야 함")
        }
        #expect(r == QuadrantResolution(quadrant: .q3, reason: nil, source: .manual))
    }

    @Test func llmClassifiesWhenEnabled() async {
        let r = await QuadrantResolver.resolve(manual: nil, llmEnabled: true) {
            QuadrantSuggestion(quadrant: .q1, reason: "마감 임박")
        }
        #expect(r == QuadrantResolution(quadrant: .q1, reason: "마감 임박", source: .llm))
    }

    @Test func defaultsToQ2WhenLLMDisabled() async {
        let r = await QuadrantResolver.resolve(manual: nil, llmEnabled: false) {
            QuadrantSuggestion(quadrant: .q1, reason: "호출되면 안 됨")
        }
        #expect(r == QuadrantResolution(quadrant: .q2, reason: nil, source: .llmDisabledDefault))
    }

    @Test func fallsBackToQ2OnError() async {
        let r = await QuadrantResolver.resolve(manual: nil, llmEnabled: true) {
            throw OllamaError.serverError(500)
        }
        #expect(r == QuadrantResolution(quadrant: .q2, reason: nil, source: .fallback))
    }
}
```

- [ ] **Step 2: 테스트 실패 확인**

패키지 테스트 실행. 기대: 컴파일 에러 `cannot find 'QuadrantResolver' in scope`

- [ ] **Step 3: 구현** — `MatrixCore/Sources/MatrixCore/QuadrantResolver.swift`

```swift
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
```

- [ ] **Step 4: 테스트 통과 확인**

패키지 테스트 실행. 기대: 전체 통과 (이 시점에 MatrixCore 테스트 전부 GREEN)

- [ ] **Step 5: 커밋**

```bash
git add MatrixCore
git commit -m "feat: QuadrantResolver 수동/LLM/폴백 결정 로직"
```

---

### Task 9: Xcode 프로젝트 생성 (XcodeGen, 앱+위젯 골격)

**Files:**
- Create: `project.yml`
- Create: `App/EisenhowerMatrixApp.swift`
- Create: `App/Views/MatrixView.swift` (스텁 — Task 10에서 전체 교체)
- Create: `Widget/MatrixWidgetBundle.swift` (스텁 — Task 13에서 전체 교체)

- [ ] **Step 1: XcodeGen 설치**

```bash
brew install xcodegen
```

이미 설치돼 있으면 통과. 확인: `xcodegen --version`

- [ ] **Step 2: project.yml 작성**

```yaml
name: EisenhowerMatrix
options:
  deploymentTarget:
    iOS: "17.0"
settings:
  base:
    SWIFT_VERSION: "5.0"
    CODE_SIGN_STYLE: Automatic
    MARKETING_VERSION: "1.0"
    CURRENT_PROJECT_VERSION: "1"
packages:
  MatrixCore:
    path: MatrixCore
targets:
  EisenhowerMatrix:
    type: application
    platform: iOS
    sources: [App]
    dependencies:
      - package: MatrixCore
      - target: MatrixWidget
    settings:
      base:
        PRODUCT_BUNDLE_IDENTIFIER: com.example.eisenhower
    entitlements:
      path: App/EisenhowerMatrix.entitlements
      properties:
        com.apple.security.application-groups:
          - group.com.example.eisenhower
    info:
      path: App/Info.plist
      properties:
        CFBundleDisplayName: 아이젠하워 매트릭스
        CFBundleShortVersionString: "1.0"
        UILaunchScreen: {}
        NSAppTransportSecurity:
          NSAllowsArbitraryLoads: true   # 원격 Ollama가 보통 평문 HTTP라 허용
        NSLocalNetworkUsageDescription: 로컬 네트워크의 Ollama 서버에 연결하기 위해 사용합니다.
  MatrixWidget:
    type: app-extension
    platform: iOS
    sources: [Widget]
    dependencies:
      - package: MatrixCore
    settings:
      base:
        PRODUCT_BUNDLE_IDENTIFIER: com.example.eisenhower.widget
    entitlements:
      path: Widget/MatrixWidget.entitlements
      properties:
        com.apple.security.application-groups:
          - group.com.example.eisenhower
    info:
      path: Widget/Info.plist
      properties:
        CFBundleDisplayName: 매트릭스 위젯
        NSExtension:
          NSExtensionPointIdentifier: com.apple.widgetkit-extension
schemes:
  EisenhowerMatrix:
    build:
      targets:
        EisenhowerMatrix: all
    run:
      config: Debug
```

- [ ] **Step 3: 앱 골격 작성** — `App/EisenhowerMatrixApp.swift`

```swift
import SwiftUI
import SwiftData
import MatrixCore

@main
struct EisenhowerMatrixApp: App {
    @State private var store: TodoStore

    init() {
        // 컨테이너 없이는 앱이 동작할 수 없으므로 실패 시 즉시 크래시가 낫다.
        let container = try! TodoStore.makeContainer()
        _store = State(initialValue: TodoStore(container: container))
    }

    var body: some Scene {
        WindowGroup {
            MatrixView()
                .environment(store)
                .modelContainer(store.container)
        }
    }
}
```

`App/Views/MatrixView.swift` (스텁):

```swift
import SwiftUI

struct MatrixView: View {
    var body: some View {
        Text("아이젠하워 매트릭스")
    }
}
```

`Widget/MatrixWidgetBundle.swift` (스텁):

```swift
import SwiftUI
import WidgetKit

@main
struct MatrixWidgetBundle: WidgetBundle {
    var body: some Widget {
        MatrixWidget()
    }
}

struct MatrixWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "MatrixWidget", provider: StubProvider()) { _ in
            Text("매트릭스").containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("아이젠하워 매트릭스")
    }
}

struct StubEntry: TimelineEntry { let date: Date }

struct StubProvider: TimelineProvider {
    func placeholder(in context: Context) -> StubEntry { StubEntry(date: .now) }
    func getSnapshot(in context: Context, completion: @escaping (StubEntry) -> Void) {
        completion(StubEntry(date: .now))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<StubEntry>) -> Void) {
        completion(Timeline(entries: [StubEntry(date: .now)], policy: .never))
    }
}
```

- [ ] **Step 4: 빌드 확인**

앱 빌드 실행 (공통 사항의 명령). 기대: `** BUILD SUCCEEDED **`

- [ ] **Step 5: 커밋**

```bash
git add project.yml App Widget EisenhowerMatrix.xcodeproj
git commit -m "feat: XcodeGen 프로젝트 — 앱·위젯 타겟과 App Group 골격"
```

---

### Task 10: 매트릭스 화면 UI (메인 + 카드 + 상세)

**Files:**
- Modify: `App/Views/MatrixView.swift` (전체 교체)
- Create: `App/Views/QuadrantCardView.swift`
- Create: `App/Views/QuadrantDetailView.swift`
- Create: `App/NotificationScheduler.swift`

(에디터 시트는 Task 11에서 만들므로, 이 태스크에서는 추가 버튼이 시트 대신 비활성 placeholder를 띄우지 않도록 **Task 11의 `TodoEditorSheet`도 이 태스크 직후 바로 이어 작업**한다. 빌드는 Task 11 완료 후에만 성공해도 된다 — 아래 Step 4 참고.)

- [ ] **Step 1: NotificationScheduler 작성** — `App/NotificationScheduler.swift`

```swift
import Foundation
import UserNotifications

enum NotificationScheduler {
    static func requestAuthorizationIfNeeded() async {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .notDetermined else { return }
        _ = try? await center.requestAuthorization(options: [.alert, .sound, .badge])
    }

    static func schedule(id: UUID, title: String, date: Date) {
        let content = UNMutableNotificationContent()
        content.title = "할 일 알림"
        content.body = title
        content.sound = .default
        let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        let request = UNNotificationRequest(identifier: id.uuidString, content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }

    static func cancel(id: UUID) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [id.uuidString])
    }
}
```

- [ ] **Step 2: MatrixView 전체 교체** — `App/Views/MatrixView.swift`

```swift
import SwiftUI
import SwiftData
import MatrixCore

struct MatrixView: View {
    @Query(sort: \TodoItem.createdAt) private var todos: [TodoItem]
    @State private var selectedTag: String?
    @State private var showingAdd = false
    @State private var showingSettings = false

    private var filtered: [TodoItem] {
        guard let tag = selectedTag else { return todos }
        return todos.filter { $0.tags.contains(tag) }
    }

    private var allTags: [String] {
        Array(Set(todos.flatMap(\.tags))).sorted()
    }

    private func items(in quadrant: Quadrant) -> [TodoItem] {
        TodoSorting.displayOrder(filtered.filter { $0.quadrant == quadrant && !$0.isDone })
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 8) {
                if !allTags.isEmpty {
                    tagFilterBar
                }
                Grid(horizontalSpacing: 8, verticalSpacing: 8) {
                    GridRow {
                        QuadrantCardView(quadrant: .q1, items: items(in: .q1))
                        QuadrantCardView(quadrant: .q2, items: items(in: .q2))
                    }
                    GridRow {
                        QuadrantCardView(quadrant: .q3, items: items(in: .q3))
                        QuadrantCardView(quadrant: .q4, items: items(in: .q4))
                    }
                }
                .padding(.horizontal, 8)
            }
            .navigationTitle("아이젠하워 매트릭스")
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: Quadrant.self) { quadrant in
                QuadrantDetailView(quadrant: quadrant)
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showingSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingAdd = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingAdd) {
                TodoEditorSheet()
            }
            .sheet(isPresented: $showingSettings) {
                SettingsView()
            }
        }
    }

    private var tagFilterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(allTags, id: \.self) { tag in
                    Button {
                        selectedTag = selectedTag == tag ? nil : tag
                    } label: {
                        Text("#\(tag)")
                            .font(.caption)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(selectedTag == tag ? Color.accentColor.opacity(0.25) : Color(.systemGray5)))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)
        }
    }
}
```

- [ ] **Step 3: 카드와 상세 뷰 작성** — `App/Views/QuadrantCardView.swift`

```swift
import SwiftUI
import MatrixCore

struct QuadrantCardView: View {
    let quadrant: Quadrant
    let items: [TodoItem]  // 미완료, 정렬 완료

    var body: some View {
        NavigationLink(value: quadrant) {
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
            .padding(10)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(RoundedRectangle(cornerRadius: 14).fill(quadrant.tint.opacity(0.12)))
        }
        .buttonStyle(.plain)
    }
}

struct TodoRowCompact: View {
    @Environment(TodoStore.self) private var store
    let item: TodoItem

    var body: some View {
        HStack(spacing: 6) {
            Button {
                try? store.toggleDone(item)
                if item.isDone {
                    NotificationScheduler.cancel(id: item.id)
                }
            } label: {
                Image(systemName: item.isDone ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(item.quadrant.tint)
            }
            .buttonStyle(.borderless)
            Text(item.title)
                .font(.caption)
                .strikethrough(item.isDone)
                .lineLimit(1)
        }
    }
}
```

`App/Views/QuadrantDetailView.swift`:

```swift
import SwiftUI
import SwiftData
import MatrixCore

struct QuadrantDetailView: View {
    @Environment(TodoStore.self) private var store
    let quadrant: Quadrant
    @Query private var todos: [TodoItem]
    @State private var editing: TodoItem?
    @State private var showingAdd = false

    init(quadrant: Quadrant) {
        self.quadrant = quadrant
        let raw = quadrant.rawValue
        _todos = Query(filter: #Predicate<TodoItem> { $0.quadrantRaw == raw })
    }

    private var pending: [TodoItem] { TodoSorting.displayOrder(todos.filter { !$0.isDone }) }
    private var done: [TodoItem] { todos.filter(\.isDone) }

    var body: some View {
        List {
            Section("미완료 \(pending.count)") {
                ForEach(pending) { item in
                    row(item)
                }
            }
            if !done.isEmpty {
                Section("완료 \(done.count)") {
                    ForEach(done) { item in
                        row(item)
                    }
                }
            }
        }
        .navigationTitle("\(quadrant.name) — \(quadrant.subtitle)")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showingAdd = true
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(item: $editing) { item in
            TodoEditorSheet(existing: item)
        }
        .sheet(isPresented: $showingAdd) {
            TodoEditorSheet(initialQuadrant: quadrant)
        }
    }

    private func row(_ item: TodoItem) -> some View {
        HStack(spacing: 10) {
            Button {
                try? store.toggleDone(item)
                if item.isDone {
                    NotificationScheduler.cancel(id: item.id)
                }
            } label: {
                Image(systemName: item.isDone ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(quadrant.tint)
            }
            .buttonStyle(.borderless)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.title).strikethrough(item.isDone)
                HStack(spacing: 6) {
                    if let due = item.dueDate {
                        Label(due.formatted(date: .abbreviated, time: .omitted), systemImage: "calendar")
                    }
                    if item.reminderDate != nil {
                        Image(systemName: "bell")
                    }
                    ForEach(item.tags, id: \.self) { tag in
                        Text("#\(tag)")
                    }
                }
                .font(.caption2)
                .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .contentShape(Rectangle())
        .onTapGesture { editing = item }
        .swipeActions {
            Button(role: .destructive) {
                NotificationScheduler.cancel(id: item.id)
                try? store.delete(item)
            } label: {
                Label("삭제", systemImage: "trash")
            }
        }
    }
}
```

- [ ] **Step 4: 빌드는 Task 11 완료 후**

이 시점에는 `TodoEditorSheet`, `SettingsView`가 없어 빌드가 실패한다. **커밋하지 말고 Task 11로 바로 진행**한다. (Task 11 Step 4에서 함께 빌드·커밋)

---

### Task 11: 추가/편집 시트 + LLM 제안 UX + 설정 화면

**Files:**
- Create: `App/Views/TodoEditorSheet.swift`
- Create: `App/Views/SettingsView.swift`

- [ ] **Step 1: TodoEditorSheet 작성** — `App/Views/TodoEditorSheet.swift`

```swift
import SwiftUI
import MatrixCore
import UserNotifications

struct TodoEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(TodoStore.self) private var store

    let existing: TodoItem?
    @State private var title: String
    @State private var note: String
    @State private var quadrant: Quadrant
    @State private var hasDue: Bool
    @State private var dueDate: Date
    @State private var hasReminder: Bool
    @State private var reminderDate: Date
    @State private var tagsText: String
    @State private var suggestion: QuadrantSuggestion?
    @State private var isClassifying = false
    @State private var errorMessage: String?
    @State private var notificationsDenied = false

    private let settings = AppSettings.shared

    init(existing: TodoItem? = nil, initialQuadrant: Quadrant = .q2) {
        self.existing = existing
        _title = State(initialValue: existing?.title ?? "")
        _note = State(initialValue: existing?.note ?? "")
        _quadrant = State(initialValue: existing?.quadrant ?? initialQuadrant)
        _hasDue = State(initialValue: existing?.dueDate != nil)
        _dueDate = State(initialValue: existing?.dueDate ?? .now)
        _hasReminder = State(initialValue: existing?.reminderDate != nil)
        _reminderDate = State(initialValue: existing?.reminderDate ?? .now)
        _tagsText = State(initialValue: existing?.tags.joined(separator: ", ") ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("할 일") {
                    TextField("제목", text: $title)
                    TextField("메모", text: $note, axis: .vertical)
                }
                Section("사분면") {
                    quadrantGrid
                    if settings.llmModeEnabled {
                        aiSuggestionSection
                    }
                }
                Section("일정") {
                    Toggle("마감일", isOn: $hasDue.animation())
                    if hasDue {
                        DatePicker("마감", selection: $dueDate, displayedComponents: [.date])
                    }
                    Toggle("알림", isOn: $hasReminder.animation())
                    if hasReminder {
                        DatePicker("알림 시각", selection: $reminderDate)
                        if notificationsDenied {
                            // 스펙 §8: 권한 거부 시 안내만 하고 저장은 정상 진행
                            Text("알림 권한이 꺼져 있어요. 설정 > 알림에서 허용해 주세요.")
                                .font(.caption2)
                                .foregroundStyle(.orange)
                        }
                    }
                }
                Section("태그") {
                    TextField("쉼표로 구분 (예: 업무, 집안일)", text: $tagsText)
                }
                if let errorMessage {
                    Section {
                        Text(errorMessage).foregroundStyle(.red).font(.caption)
                    }
                }
            }
            .navigationTitle(existing == nil ? "할 일 추가" : "할 일 편집")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("저장") { saveTapped() }
                        .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .task(id: hasReminder) {
                guard hasReminder else { return }
                let status = await UNUserNotificationCenter.current()
                    .notificationSettings().authorizationStatus
                notificationsDenied = (status == .denied)
            }
        }
    }

    private var quadrantGrid: some View {
        Grid(horizontalSpacing: 8, verticalSpacing: 8) {
            GridRow {
                quadrantButton(.q1)
                quadrantButton(.q2)
            }
            GridRow {
                quadrantButton(.q3)
                quadrantButton(.q4)
            }
        }
    }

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
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(q.tint.opacity(quadrant == q ? 0.3 : 0.1))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(q.tint, lineWidth: quadrant == q ? 2 : 0)
            )
            .foregroundStyle(q.tint)
        }
        .buttonStyle(.plain)
    }

    private var aiSuggestionSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button {
                classify()
            } label: {
                if isClassifying {
                    HStack {
                        ProgressView()
                        Text("분류 중…")
                    }
                } else {
                    Label("AI 분류 추천", systemImage: "sparkles")
                }
            }
            .disabled(isClassifying || title.trimmingCharacters(in: .whitespaces).isEmpty)
            if let suggestion {
                VStack(alignment: .leading, spacing: 4) {
                    Text("제안: \(suggestion.quadrant.name) (\(suggestion.quadrant.subtitle))")
                        .font(.subheadline.bold())
                        .foregroundStyle(suggestion.quadrant.tint)
                    Text(suggestion.reason)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Button("이 사분면 적용") {
                        quadrant = suggestion.quadrant
                    }
                    .font(.caption.bold())
                }
                .padding(8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 8).fill(Color(.systemGray6)))
            }
        }
    }

    private func classify() {
        errorMessage = nil
        isClassifying = true
        Task {
            defer { isClassifying = false }
            do {
                suggestion = try await OllamaClient(settings: settings)
                    .classify(title: title, note: note, dueDate: hasDue ? dueDate : nil)
            } catch {
                errorMessage = "AI 분류 실패: \(error.localizedDescription)"
            }
        }
    }

    private func saveTapped() {
        let tags = tagsText.split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        // 제안과 같은 사분면으로 저장할 때만 분류 이유를 기록한다.
        let reason = (suggestion?.quadrant == quadrant) ? suggestion?.reason : nil
        let due = hasDue ? dueDate : nil
        let reminder = hasReminder ? reminderDate : nil

        do {
            if let existing {
                existing.title = title
                existing.note = note
                existing.quadrant = quadrant
                existing.dueDate = due
                existing.reminderDate = reminder
                existing.tags = tags
                if let reason { existing.llmReason = reason }
                try store.save()
                syncNotification(for: existing)
            } else {
                let item = try store.add(title: title, quadrant: quadrant, note: note,
                                         dueDate: due, reminderDate: reminder,
                                         tags: tags, llmReason: reason)
                syncNotification(for: item)
            }
            dismiss()
        } catch {
            errorMessage = "저장 실패: \(error.localizedDescription)"
        }
    }

    private func syncNotification(for item: TodoItem) {
        NotificationScheduler.cancel(id: item.id)
        if let reminder = item.reminderDate, !item.isDone {
            NotificationScheduler.schedule(id: item.id, title: item.title, date: reminder)
            Task { await NotificationScheduler.requestAuthorizationIfNeeded() }
        }
    }
}
```

- [ ] **Step 2: SettingsView 작성** — `App/Views/SettingsView.swift`

```swift
import SwiftUI
import MatrixCore

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage(SettingsKeys.llmModeEnabled, store: AppSettings.shared.defaults)
    private var llmModeEnabled = false
    @AppStorage(SettingsKeys.ollamaBaseURL, store: AppSettings.shared.defaults)
    private var baseURL = AppSettings.defaultBaseURL
    @AppStorage(SettingsKeys.ollamaModel, store: AppSettings.shared.defaults)
    private var model = ""

    @State private var availableModels: [String] = []
    @State private var testResult: String?
    @State private var isTesting = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("LLM 분류 사용", isOn: $llmModeEnabled)
                } header: {
                    Text("LLM 모드")
                } footer: {
                    Text("켜면 할 일 추가 시 Ollama LLM이 사분면 분류를 제안하고, Siri로 추가할 때 사분면을 말하지 않으면 자동 분류합니다.")
                }
                Section("Ollama 서버") {
                    TextField("서버 URL", text: $baseURL)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    TextField("모델명 (예: llama3.1)", text: $model)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    Button {
                        testConnection()
                    } label: {
                        if isTesting {
                            HStack {
                                ProgressView()
                                Text("연결 확인 중…")
                            }
                        } else {
                            Label("연결 테스트", systemImage: "antenna.radiowaves.left.and.right")
                        }
                    }
                    .disabled(isTesting)
                    if let testResult {
                        Text(testResult).font(.caption)
                    }
                    if !availableModels.isEmpty {
                        Picker("모델 선택", selection: $model) {
                            ForEach(availableModels, id: \.self) { name in
                                Text(name).tag(name)
                            }
                        }
                    }
                }
            }
            .navigationTitle("설정")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("완료") { dismiss() }
                }
            }
        }
    }

    private func testConnection() {
        testResult = nil
        isTesting = true
        Task {
            defer { isTesting = false }
            do {
                let models = try await OllamaClient(baseURL: baseURL, model: model, timeout: 10).listModels()
                availableModels = models
                testResult = "연결 성공 — 모델 \(models.count)개 발견"
                if model.isEmpty, let first = models.first {
                    model = first
                }
            } catch {
                availableModels = []
                testResult = "연결 실패: \(error.localizedDescription)"
            }
        }
    }
}
```

- [ ] **Step 3: 빌드 확인**

앱 빌드 실행. 기대: `** BUILD SUCCEEDED **`

- [ ] **Step 4: 시뮬레이터 실행·스크린샷 확인**

```bash
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcrun simctl boot "iPhone 16 Pro" || true
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcrun simctl install booted build/Build/Products/Debug-iphonesimulator/EisenhowerMatrix.app
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcrun simctl launch booted com.example.eisenhower
sleep 3
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcrun simctl io booted screenshot /tmp/matrix-main.png
```

스크린샷을 열어 2×2 매트릭스(즉시 실행/계획/위임/제거 카드)가 보이는지 확인한다.

- [ ] **Step 5: 커밋**

```bash
git add App project.yml EisenhowerMatrix.xcodeproj
git commit -m "feat: 매트릭스 메인 화면, 사분면 상세, 추가/편집 시트(AI 분류 제안), 설정 화면"
```

---

### Task 12: 위젯 (홈 3종 + 잠금화면 3종 + 인터랙티브 토글)

**Files:**
- Modify: `Widget/MatrixWidgetBundle.swift` (전체 교체)
- Create: `Widget/MatrixProvider.swift`
- Create: `Widget/MatrixWidgetViews.swift`
- Create: `Widget/ToggleTodoIntent.swift`

- [ ] **Step 1: ToggleTodoIntent 작성** — `Widget/ToggleTodoIntent.swift`

```swift
import AppIntents
import Foundation
import MatrixCore
import UserNotifications

struct ToggleTodoIntent: AppIntent {
    static let title: LocalizedStringResource = "할 일 완료 전환"
    static let description = IntentDescription("매트릭스의 할 일 완료 상태를 전환합니다.")

    @Parameter(title: "할 일 ID")
    var todoID: String

    init() {}

    init(id: UUID) {
        self.todoID = id.uuidString
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        guard let uuid = UUID(uuidString: todoID) else { return .result() }
        let store = TodoStore(container: try TodoStore.makeContainer())
        if let item = try store.toggleDone(id: uuid), item.isDone {
            UNUserNotificationCenter.current()
                .removePendingNotificationRequests(withIdentifiers: [uuid.uuidString])
        }
        return .result()
    }
}
```

- [ ] **Step 2: Provider 작성** — `Widget/MatrixProvider.swift`

```swift
import Foundation
import MatrixCore
import WidgetKit

struct MatrixEntry: TimelineEntry {
    let date: Date
    let snapshot: MatrixSnapshot
}

struct MatrixProvider: TimelineProvider {
    func placeholder(in context: Context) -> MatrixEntry {
        MatrixEntry(date: .now, snapshot: .placeholder)
    }

    func getSnapshot(in context: Context, completion: @escaping (MatrixEntry) -> Void) {
        completion(MatrixEntry(date: .now, snapshot: context.isPreview ? .placeholder : MatrixSnapshot.load()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<MatrixEntry>) -> Void) {
        let entry = MatrixEntry(date: .now, snapshot: MatrixSnapshot.load())
        // 데이터 변경 시 앱/인텐트가 reloadAllTimelines()를 호출하므로 시간 기반 갱신은 1시간이면 충분.
        let next = Calendar.current.date(byAdding: .hour, value: 1, to: .now) ?? .now.addingTimeInterval(3600)
        completion(Timeline(entries: [entry], policy: .after(next)))
    }
}
```

- [ ] **Step 3: 위젯 뷰 작성** — `Widget/MatrixWidgetViews.swift`

```swift
import MatrixCore
import SwiftUI
import WidgetKit

struct MatrixWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: MatrixEntry

    var body: some View {
        switch family {
        case .systemSmall:
            SmallMatrixView(snapshot: entry.snapshot)
        case .systemMedium:
            MediumMatrixView(snapshot: entry.snapshot)
        case .systemLarge:
            LargeMatrixView(snapshot: entry.snapshot)
        case .accessoryCircular:
            CircularAccessoryView(snapshot: entry.snapshot)
        case .accessoryRectangular:
            RectangularAccessoryView(snapshot: entry.snapshot)
        case .accessoryInline:
            InlineAccessoryView(snapshot: entry.snapshot)
        default:
            SmallMatrixView(snapshot: entry.snapshot)
        }
    }
}

// MARK: - 홈화면

struct SmallMatrixView: View {
    let snapshot: MatrixSnapshot

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Label("즉시 실행", systemImage: "flame.fill")
                .font(.caption.bold())
                .foregroundStyle(.red)
            Text("\(snapshot.count(for: .q1))")
                .font(.system(size: 36, weight: .bold, design: .rounded))
            if let next = snapshot.top(for: .q1).first {
                Text(next.title)
                    .font(.caption2)
                    .lineLimit(2)
                    .foregroundStyle(.secondary)
            } else {
                Text("모두 완료!")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct MediumMatrixView: View {
    let snapshot: MatrixSnapshot

    var body: some View {
        Grid(horizontalSpacing: 6, verticalSpacing: 6) {
            GridRow {
                quadrantCell(.q1)
                quadrantCell(.q2)
            }
            GridRow {
                quadrantCell(.q3)
                quadrantCell(.q4)
            }
        }
    }

    private func quadrantCell(_ q: Quadrant) -> some View {
        HStack(spacing: 4) {
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 4) {
                    Text(q.name).font(.caption2.bold()).foregroundStyle(q.tint)
                    Text("\(snapshot.count(for: q))").font(.caption2).foregroundStyle(.secondary)
                }
                if let first = snapshot.top(for: q).first {
                    HStack(spacing: 3) {
                        Button(intent: ToggleTodoIntent(id: first.id)) {
                            Image(systemName: "circle").font(.caption2)
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(q.tint)
                        Text(first.title).font(.caption2).lineLimit(1)
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .padding(5)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(RoundedRectangle(cornerRadius: 8).fill(q.tint.opacity(0.12)))
    }
}

struct LargeMatrixView: View {
    let snapshot: MatrixSnapshot

    var body: some View {
        Grid(horizontalSpacing: 6, verticalSpacing: 6) {
            GridRow {
                quadrantCell(.q1)
                quadrantCell(.q2)
            }
            GridRow {
                quadrantCell(.q3)
                quadrantCell(.q4)
            }
        }
    }

    private func quadrantCell(_ q: Quadrant) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(q.name).font(.caption.bold()).foregroundStyle(q.tint)
                Spacer()
                Text("\(snapshot.count(for: q))").font(.caption.bold()).foregroundStyle(.secondary)
            }
            ForEach(snapshot.top(for: q)) { item in
                HStack(spacing: 4) {
                    Button(intent: ToggleTodoIntent(id: item.id)) {
                        Image(systemName: "circle").font(.caption2)
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(q.tint)
                    Text(item.title).font(.caption2).lineLimit(1)
                }
            }
            if snapshot.top(for: q).isEmpty {
                Text("비어 있음").font(.caption2).foregroundStyle(.tertiary)
            }
            Spacer(minLength: 0)
        }
        .padding(6)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(RoundedRectangle(cornerRadius: 10).fill(q.tint.opacity(0.12)))
    }
}

// MARK: - 잠금화면

struct CircularAccessoryView: View {
    let snapshot: MatrixSnapshot

    var body: some View {
        VStack(spacing: 0) {
            Image(systemName: "flame.fill").font(.caption)
            Text("\(snapshot.count(for: .q1))").font(.title3.bold())
        }
    }
}

struct RectangularAccessoryView: View {
    let snapshot: MatrixSnapshot

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            if let next = snapshot.nextUp {
                Text("다음: \(next.quadrant.name)").font(.caption2.bold())
                Text(next.title).font(.caption).lineLimit(2)
            } else {
                Text("모두 완료!").font(.caption.bold())
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct InlineAccessoryView: View {
    let snapshot: MatrixSnapshot

    var body: some View {
        if let next = snapshot.nextUp {
            Text("급한 일 \(snapshot.count(for: .q1))개 · \(next.title)")
        } else {
            Text("할 일 모두 완료")
        }
    }
}
```

- [ ] **Step 4: 위젯 본체 전체 교체** — `Widget/MatrixWidgetBundle.swift`

```swift
import SwiftUI
import WidgetKit

@main
struct MatrixWidgetBundle: WidgetBundle {
    var body: some Widget {
        MatrixWidget()
    }
}

struct MatrixWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "MatrixWidget", provider: MatrixProvider()) { entry in
            MatrixWidgetEntryView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("아이젠하워 매트릭스")
        .description("사분면별 할 일을 한눈에 보고 완료를 체크합니다.")
        .supportedFamilies([
            .systemSmall, .systemMedium, .systemLarge,
            .accessoryCircular, .accessoryRectangular, .accessoryInline
        ])
    }
}
```

- [ ] **Step 5: 빌드 확인**

앱 빌드 실행. 기대: `** BUILD SUCCEEDED **`

- [ ] **Step 6: 커밋**

```bash
git add Widget EisenhowerMatrix.xcodeproj
git commit -m "feat: 홈·잠금화면 위젯 6종과 인터랙티브 완료 체크"
```

---

### Task 13: Siri App Intents + 한국어 단축어

**Files:**
- Create: `App/Intents/QuadrantAppEnum.swift`
- Create: `App/Intents/AddTodoIntent.swift`
- Create: `App/Intents/GetTodosIntent.swift`
- Create: `App/Intents/MatrixShortcuts.swift`

- [ ] **Step 1: QuadrantAppEnum 작성** — `App/Intents/QuadrantAppEnum.swift`

```swift
import AppIntents
import MatrixCore

enum QuadrantAppEnum: Int, AppEnum {
    case q1 = 1
    case q2 = 2
    case q3 = 3
    case q4 = 4

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "사분면"

    static let caseDisplayRepresentations: [QuadrantAppEnum: DisplayRepresentation] = [
        .q1: "즉시 실행 (긴급하고 중요)",
        .q2: "계획 (중요)",
        .q3: "위임 (긴급)",
        .q4: "제거 (긴급·중요 아님)"
    ]

    var quadrant: Quadrant {
        Quadrant(rawValue: rawValue) ?? .q2
    }
}
```

- [ ] **Step 2: AddTodoIntent 작성** — `App/Intents/AddTodoIntent.swift`

```swift
import AppIntents
import MatrixCore

struct AddTodoIntent: AppIntent {
    static let title: LocalizedStringResource = "할 일 추가"
    static let description = IntentDescription("아이젠하워 매트릭스에 할 일을 추가합니다. 사분면을 지정하지 않으면 LLM 모드 설정에 따라 자동 분류합니다.")

    @Parameter(title: "할 일", requestValueDialog: "무엇을 추가할까요?")
    var taskTitle: String

    @Parameter(title: "사분면")
    var quadrant: QuadrantAppEnum?

    static var parameterSummary: some ParameterSummary {
        Summary("\(\.$taskTitle) 추가") {
            \.$quadrant
        }
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let settings = AppSettings.shared
        let resolution = await QuadrantResolver.resolve(
            manual: quadrant?.quadrant,
            llmEnabled: settings.llmModeEnabled
        ) {
            // Siri 인텐트 실행 버짓(~10초) 안에 폴백 다이얼로그까지 보장하기 위해 8초로 제한 (스펙 §7)
            try await OllamaClient(settings: settings, timeout: 8)
                .classify(title: taskTitle, note: "", dueDate: nil)
        }

        let store = TodoStore(container: try TodoStore.makeContainer())
        try store.add(title: taskTitle, quadrant: resolution.quadrant, llmReason: resolution.reason)

        let dialog: IntentDialog
        switch resolution.source {
        case .manual, .llmDisabledDefault:
            dialog = "'\(taskTitle)'을(를) '\(resolution.quadrant.name)'에 추가했어요."
        case .llm:
            dialog = "AI가 분류해서 '\(taskTitle)'을(를) '\(resolution.quadrant.name)'에 추가했어요."
        case .fallback:
            dialog = "서버 연결에 실패해서 '\(taskTitle)'을(를) '계획'에 추가했어요."
        }
        return .result(dialog: dialog)
    }
}
```

- [ ] **Step 3: GetTodosIntent 작성** — `App/Intents/GetTodosIntent.swift`

```swift
import AppIntents
import MatrixCore
import SwiftUI

struct GetTodosIntent: AppIntent {
    static let title: LocalizedStringResource = "할 일 보기"
    static let description = IntentDescription("아이젠하워 매트릭스의 미완료 할 일을 알려줍니다.")

    @Parameter(title: "사분면")
    var quadrant: QuadrantAppEnum?

    static var parameterSummary: some ParameterSummary {
        Summary("할 일 보기") {
            \.$quadrant
        }
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog & ShowsSnippetView {
        let store = TodoStore(container: try TodoStore.makeContainer())
        let items = store.incompleteTodos(in: quadrant?.quadrant)
        let snapshots = items.prefix(5).map(TodoSnapshot.init)

        guard !items.isEmpty else {
            return .result(dialog: "미완료 할 일이 없어요. 잘하고 있어요!",
                           view: TodoSnippetView(items: []))
        }
        let summary = snapshots
            .map { "\($0.quadrant.name): \($0.title)" }
            .joined(separator: ", ")
        return .result(dialog: "미완료 할 일이 \(items.count)개 있어요. \(summary)",
                       view: TodoSnippetView(items: Array(snapshots)))
    }
}

struct TodoSnippetView: View {
    let items: [TodoSnapshot]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if items.isEmpty {
                Text("모두 완료! 🎉").font(.headline)
            }
            ForEach(items) { item in
                HStack(spacing: 6) {
                    Circle().fill(item.quadrant.tint).frame(width: 8, height: 8)
                    Text(item.quadrant.name).font(.caption.bold()).foregroundStyle(item.quadrant.tint)
                    Text(item.title).font(.caption).lineLimit(1)
                }
            }
        }
        .padding()
    }
}
```

- [ ] **Step 4: AppShortcutsProvider 작성** — `App/Intents/MatrixShortcuts.swift`

```swift
import AppIntents

struct MatrixShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: AddTodoIntent(),
            phrases: [
                "\(.applicationName)에 할 일 추가해줘",
                "\(.applicationName)에 추가해줘",
                "\(.applicationName) 할 일 추가"
            ],
            shortTitle: "할 일 추가",
            systemImageName: "plus.circle.fill"
        )
        AppShortcut(
            intent: GetTodosIntent(),
            phrases: [
                "\(.applicationName) 할 일 알려줘",
                "\(.applicationName) 오늘 할 일",
                "\(.applicationName)에서 뭐 해야 해"
            ],
            shortTitle: "할 일 보기",
            systemImageName: "list.bullet.circle.fill"
        )
    }
}
```

- [ ] **Step 5: 빌드 확인**

앱 빌드 실행. 기대: `** BUILD SUCCEEDED **`

- [ ] **Step 6: 커밋**

```bash
git add App EisenhowerMatrix.xcodeproj
git commit -m "feat: Siri App Intents — 할 일 추가(LLM 폴백)·조회와 한국어 단축어"
```

---

### Task 14: 최종 검증 + README

**Files:**
- Create: `README.md`

- [ ] **Step 1: 전체 패키지 테스트**

패키지 테스트 실행. 기대: 전체 통과 (약 30개 테스트)

- [ ] **Step 2: 클린 빌드**

```bash
rm -rf build
```
이후 앱 빌드 실행. 기대: `** BUILD SUCCEEDED **`

- [ ] **Step 3: 시뮬레이터 스모크 테스트**

```bash
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcrun simctl boot "iPhone 16 Pro" || true
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcrun simctl install booted build/Build/Products/Debug-iphonesimulator/EisenhowerMatrix.app
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcrun simctl launch booted com.example.eisenhower
sleep 3
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcrun simctl io booted screenshot /tmp/matrix-final.png
```

스크린샷에서 매트릭스 화면 확인. 가능하면 사용자에게 스크린샷 전송.

- [ ] **Step 4: README 작성** — `README.md`

```markdown
# 아이젠하워 매트릭스

긴급도×중요도 2×2 매트릭스로 할 일을 관리하는 iOS 앱.

## 기능
- 2×2 아이젠하워 매트릭스 (즉시 실행 / 계획 / 위임 / 제거)
- 할 일: 제목, 메모, 마감일, 알림(로컬 푸시), 태그
- 홈화면 위젯 (소/중/대, 완료 체크 버튼) + 잠금화면 위젯 3종
- Siri: "아이젠하워 매트릭스에 할 일 추가해줘", "아이젠하워 매트릭스 할 일 알려줘"
- LLM 모드: 원격 Ollama 서버가 사분면 분류를 제안 (설정에서 URL/모델 지정)

## 빌드
```bash
brew install xcodegen
xcodegen generate
open EisenhowerMatrix.xcodeproj
```
실기기 설치: Xcode에서 Signing & Capabilities에 본인 팀을 지정하고
App Group(`group.com.example.eisenhower`)을 본인 팀 형식에 맞게 바꾼다.

## Ollama 설정
앱 설정 화면에서 서버 URL(예: `http://192.168.0.10:11434`)과 모델명을 입력하고
"연결 테스트"로 확인한다. LLM 분류는 `/api/chat`에 JSON 스키마 강제 출력으로 호출한다.

## 테스트
```bash
swift test --package-path MatrixCore
```

## 구조
- `MatrixCore/` — 모델·저장소·Ollama 클라이언트 (공유 Swift 패키지)
- `App/` — SwiftUI 앱, App Intents
- `Widget/` — WidgetKit 익스텐션
```

- [ ] **Step 5: 최종 커밋**

```bash
git add README.md
git commit -m "docs: README — 기능·빌드·Ollama 설정 안내"
```

- [ ] **Step 6: 수동 확인이 필요한 항목을 사용자에게 안내**

다음은 시뮬레이터 CLI로 자동 검증이 불가능하므로 사용자에게 안내한다:
- 위젯 추가: 홈화면 길게 누르기 → 위젯 갤러리에서 "아이젠하워 매트릭스" 추가
- 잠금화면 위젯: 잠금화면 편집 → 위젯 영역에 추가
- Siri: 단축어 앱에서 "할 일 추가" 단축어 확인 후 "Siri야, 아이젠하워 매트릭스에 할 일 추가해줘"
- LLM 모드: 설정에서 Ollama URL/모델 입력 → 연결 테스트 → LLM 분류 사용 켜기
- 실기기 설치: Xcode에서 팀 서명 지정

# 1단계: 작은 개선 6종 구현 계획

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 마감 지남 강조 · 위젯 딥링크 · 알림 액션 · 드래그 사분면 이동 · 완료 취소 시 알림 복원 · 검색 (스펙 §2: `docs/superpowers/specs/2026-06-12-nudge-features-design.md`)

**Architecture:** 판정·파싱 로직(isOverdue, DeepLink, todo(id:)/move)은 MatrixCore에 TDD로 추가. 앱 계층은 토글 로직을 `TodoActions`로 통합하고 행 UI를 `TodoListRow`로 추출해 상세·검색에서 공유. 알림 액션은 AppDelegate 어댑터로 처리.

**Tech Stack:** v1과 동일 (SwiftUI/SwiftData/WidgetKit/AppIntents/UserNotifications/Swift Testing/XcodeGen)

---

## 공통 사항

- 작업 디렉토리: `/Users/igeon-u/Documents/아이젠아워매트릭스앱`, 브랜치 `feat/nudge-features` (Task 1에서 생성)
- 모든 `swift`/`xcodebuild`/`xcrun` 명령 앞에 `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer`
- **패키지 테스트**: `DEVELOPER_DIR=... swift test --package-path MatrixCore` (현재 35개 통과 상태)
- **앱 빌드**: `xcodegen generate` 후
  `DEVELOPER_DIR=... xcodebuild -project EisenhowerMatrix.xcodeproj -scheme EisenhowerMatrix -destination 'platform=iOS Simulator,id=7631C4A6-DDB6-48F0-B772-3FD75BFA92EE' -derivedDataPath build build CODE_SIGNING_ALLOWED=NO`
- 커밋 트레일러: `Co-Authored-By: Claude Fable 5 <noreply@anthropic.com>`
- `git add`는 명시된 경로만

---

### Task 1: 브랜치 + 코어 로직 (isOverdue, todo(id:), move, DeepLink)

**Files:**
- Modify: `MatrixCore/Sources/MatrixCore/TodoItem.swift` (extension 추가)
- Modify: `MatrixCore/Sources/MatrixCore/TodoStore.swift` (메서드 2개 추가)
- Create: `MatrixCore/Sources/MatrixCore/DeepLink.swift`
- Test: `MatrixCore/Tests/MatrixCoreTests/TodoItemRulesTests.swift`
- Test: `MatrixCore/Tests/MatrixCoreTests/DeepLinkTests.swift`
- Modify: `MatrixCore/Tests/MatrixCoreTests/TodoStoreTests.swift` (테스트 2개 추가)

- [ ] **Step 1: 브랜치 생성**

```bash
git checkout -b feat/nudge-features
```

- [ ] **Step 2: 실패하는 테스트 작성** — `MatrixCore/Tests/MatrixCoreTests/TodoItemRulesTests.swift`

```swift
import Foundation
import Testing
@testable import MatrixCore

@Suite("TodoItem 규칙")
struct TodoItemRulesTests {
    private let cal = Calendar.current
    private let now = Date(timeIntervalSince1970: 1_765_000_000)  // 임의 고정 시각

    @Test func overdue_yesterdayDue() {
        let item = TodoItem(title: "x", quadrant: .q1,
                            dueDate: cal.date(byAdding: .day, value: -1, to: now))
        #expect(item.isOverdue(now: now))
    }

    @Test func notOverdue_dueToday() {
        let item = TodoItem(title: "x", quadrant: .q1,
                            dueDate: cal.startOfDay(for: now))
        #expect(!item.isOverdue(now: now))
    }

    @Test func notOverdue_withoutDueDate() {
        #expect(!TodoItem(title: "x", quadrant: .q1).isOverdue(now: now))
    }

    @Test func notOverdue_whenDone() {
        let item = TodoItem(title: "x", quadrant: .q1,
                            dueDate: cal.date(byAdding: .day, value: -3, to: now))
        item.isDone = true
        #expect(!item.isOverdue(now: now))
    }
}
```

`MatrixCore/Tests/MatrixCoreTests/DeepLinkTests.swift`:

```swift
import Foundation
import Testing
@testable import MatrixCore

@Suite("DeepLink")
struct DeepLinkTests {
    @Test func parseQuadrant() {
        #expect(DeepLink(url: URL(string: "eisenhower://quadrant/1")!) == .quadrant(.q1))
        #expect(DeepLink(url: URL(string: "eisenhower://quadrant/4")!) == .quadrant(.q4))
    }

    @Test func parseItem() {
        let id = UUID()
        #expect(DeepLink(url: URL(string: "eisenhower://item/\(id.uuidString)")!) == .item(id))
    }

    @Test func parseInboxAndReview() {
        #expect(DeepLink(url: URL(string: "eisenhower://inbox")!) == .inbox)
        #expect(DeepLink(url: URL(string: "eisenhower://review")!) == .review)
    }

    @Test func rejectInvalid() {
        #expect(DeepLink(url: URL(string: "https://quadrant/1")!) == nil)
        #expect(DeepLink(url: URL(string: "eisenhower://quadrant/9")!) == nil)
        #expect(DeepLink(url: URL(string: "eisenhower://item/not-a-uuid")!) == nil)
        #expect(DeepLink(url: URL(string: "eisenhower://unknown")!) == nil)
    }
}
```

`MatrixCore/Tests/MatrixCoreTests/TodoStoreTests.swift`에 테스트 2개 추가 (suite 안):

```swift
    @Test func todoByIdFindsItem() throws {
        let store = try makeStore()
        let item = try store.add(title: "찾기", quadrant: .q1)
        #expect(store.todo(id: item.id)?.title == "찾기")
        #expect(store.todo(id: UUID()) == nil)
    }

    @Test func moveChangesQuadrant() throws {
        let store = try makeStore()
        let item = try store.add(title: "이동", quadrant: .q2)
        try store.move(item, to: .q1)
        #expect(item.quadrant == .q1)
        #expect(store.incompleteTodos(in: .q1).count == 1)
        #expect(store.incompleteTodos(in: .q2).isEmpty)
    }
```

- [ ] **Step 3: 테스트 실패 확인** — 패키지 테스트 실행, 컴파일 에러(`isOverdue`/`DeepLink`/`todo(id:)` 없음) 기대

- [ ] **Step 4: 구현** — `MatrixCore/Sources/MatrixCore/TodoItem.swift` 끝에 extension 추가:

```swift
public extension TodoItem {
    /// 마감일이 오늘 이전이고 아직 미완료면 true (마감 = 날짜 단위).
    func isOverdue(now: Date = .now) -> Bool {
        guard let dueDate, !isDone else { return false }
        return dueDate < Calendar.current.startOfDay(for: now)
    }
}
```

`MatrixCore/Sources/MatrixCore/DeepLink.swift` (신규):

```swift
import Foundation

/// 위젯·알림에서 앱 화면으로 진입하는 딥링크. 스킴: eisenhower://
public enum DeepLink: Equatable, Sendable {
    case quadrant(Quadrant)
    case item(UUID)
    case inbox
    case review

    public init?(url: URL) {
        guard url.scheme == "eisenhower" else { return nil }
        switch url.host() {
        case "quadrant":
            guard let raw = Int(url.lastPathComponent),
                  let q = Quadrant(rawValue: raw) else { return nil }
            self = .quadrant(q)
        case "item":
            guard let id = UUID(uuidString: url.lastPathComponent) else { return nil }
            self = .item(id)
        case "inbox":
            self = .inbox
        case "review":
            self = .review
        default:
            return nil
        }
    }

    public static func quadrantURL(_ q: Quadrant) -> URL {
        URL(string: "eisenhower://quadrant/\(q.rawValue)")!
    }
}
```

`MatrixCore/Sources/MatrixCore/TodoStore.swift`에 메서드 2개 추가 (`delete` 아래):

```swift
    /// id로 항목 조회 (알림 액션·딥링크·드래그에서 사용).
    public func todo(id: UUID) -> TodoItem? {
        let descriptor = FetchDescriptor<TodoItem>(predicate: #Predicate { $0.id == id })
        return (try? context.fetch(descriptor))?.first
    }

    /// 사분면 이동 (드래그&드롭·승격 제안에서 사용).
    public func move(_ item: TodoItem, to quadrant: Quadrant) throws {
        item.quadrant = quadrant
        try save()
    }
```

- [ ] **Step 5: 테스트 통과 확인** — 패키지 테스트, 45개(기존 35+신규 10) 전부 통과 기대

- [ ] **Step 6: 커밋**

```bash
git add MatrixCore
git commit -m "feat: isOverdue·DeepLink·todo(id:)·move 코어 로직"
```

---

### Task 2: TodoActions 헬퍼 + TodoListRow 추출 (토글 통합·알림 복원)

**Files:**
- Create: `App/TodoActions.swift`
- Create: `App/Views/TodoListRow.swift`
- Modify: `App/Views/QuadrantCardView.swift` (TodoRowCompact 토글 교체)
- Modify: `App/Views/QuadrantDetailView.swift` (row를 TodoListRow로 교체)

- [ ] **Step 1: TodoActions 작성** — `App/TodoActions.swift`

```swift
import Foundation
import MatrixCore

/// 토글·삭제 시 알림 동기화를 한 곳에서 처리한다 (스펙 §2.5).
@MainActor
enum TodoActions {
    /// 완료 토글: 완료 → 알림 취소, 완료 취소 → 미래 알림 재예약.
    static func toggle(_ item: TodoItem, store: TodoStore) {
        try? store.toggleDone(item)
        if item.isDone {
            NotificationScheduler.cancel(id: item.id)
        } else if let reminder = item.reminderDate, reminder > .now {
            NotificationScheduler.schedule(id: item.id, title: item.title,
                                           date: reminder, reason: item.llmReason)
        }
    }

    static func delete(_ item: TodoItem, store: TodoStore) {
        NotificationScheduler.cancel(id: item.id)
        try? store.delete(item)
    }
}
```

(주의: `NotificationScheduler.schedule`의 `reason:` 파라미터는 Task 5에서 추가된다.
**Task 2~4는 빌드하지 않고 Task 5 완료 후 함께 빌드·커밋한다** — 또는 이 시점에는
`reason:` 없이 작성하고 Task 5에서 갱신해도 된다. 혼선을 막기 위해 **이 플랜에서는
Task 5까지 한 번에 작업한 뒤 Task 5 Step 5에서 일괄 빌드**하는 흐름을 따른다.)

- [ ] **Step 2: TodoListRow 작성** — `App/Views/TodoListRow.swift`
(QuadrantDetailView의 기존 `row(_:)`를 일반화: 사분면 칩 표시 옵션 + 마감 지남 강조 포함)

```swift
import SwiftUI
import MatrixCore

/// 상세·검색에서 공유하는 행. 탭=편집, 스와이프=삭제, 체크=토글(알림 동기화 포함).
struct TodoListRow: View {
    @Environment(TodoStore.self) private var store
    let item: TodoItem
    var showsQuadrant = false
    var onEdit: (TodoItem) -> Void

    var body: some View {
        HStack(spacing: 10) {
            Button {
                TodoActions.toggle(item, store: store)
            } label: {
                Image(systemName: item.isDone ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(item.quadrant.tint)
            }
            .buttonStyle(.borderless)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.title).strikethrough(item.isDone)
                HStack(spacing: 6) {
                    if showsQuadrant {
                        Text(item.quadrant.name)
                            .font(.caption2.bold())
                            .foregroundStyle(item.quadrant.tint)
                    }
                    if let due = item.dueDate {
                        Label(dueText(due), systemImage: "calendar")
                            .foregroundStyle(item.isOverdue() ? .red : .secondary)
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
        .onTapGesture { onEdit(item) }
        .swipeActions {
            Button(role: .destructive) {
                TodoActions.delete(item, store: store)
            } label: {
                Label("삭제", systemImage: "trash")
            }
        }
    }

    private func dueText(_ due: Date) -> String {
        let base = due.formatted(date: .abbreviated, time: .omitted)
        return item.isOverdue() ? "\(base) · 지남" : base
    }
}
```

- [ ] **Step 3: QuadrantDetailView 단순화** — `row(_:)` 메서드 전체 삭제, 두 ForEach 본문을 다음으로 교체:

```swift
                ForEach(pending) { item in
                    TodoListRow(item: item) { editing = $0 }
                }
```
```swift
                ForEach(done) { item in
                    TodoListRow(item: item) { editing = $0 }
                }
```

- [ ] **Step 4: TodoRowCompact 토글 교체 + 마감 강조** — `App/Views/QuadrantCardView.swift`의 `TodoRowCompact.body`를 전체 교체:

```swift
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
    }
```

(이 단계에서는 빌드하지 않는다 — Task 5 Step 5에서 일괄 빌드)

---

### Task 3: 검색

**Files:**
- Modify: `App/Views/MatrixView.swift`

- [ ] **Step 1: MatrixView에 검색 추가**

`@State private var showingSettings = false` 아래에 추가:

```swift
    @State private var searchText = ""
```

computed 프로퍼티 추가 (`allTags` 아래):

```swift
    private var searchResults: [TodoItem] {
        let query = searchText.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return [] }
        let matches = todos.filter { item in
            item.title.localizedCaseInsensitiveContains(query) ||
            item.note.localizedCaseInsensitiveContains(query) ||
            item.tags.contains { $0.localizedCaseInsensitiveContains(query) }
        }
        return TodoSorting.priorityOrder(matches.filter { !$0.isDone })
            + matches.filter(\.isDone)
    }
```

`body`의 `VStack(spacing: 8) { ... }` 내용을 다음 구조로 교체 (기존 tagFilterBar/Grid는 유지하되 분기 안으로):

```swift
            VStack(spacing: 8) {
                if !searchText.trimmingCharacters(in: .whitespaces).isEmpty {
                    searchResultsList
                } else {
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
            }
```

`.navigationTitle(...)` 위에 modifier 추가:

```swift
            .searchable(text: $searchText, prompt: "제목·메모·태그 검색")
```

뷰 추가 (tagFilterBar 아래) — 검색 결과 행 탭 시 편집 시트가 필요하므로 `@State private var editingFromSearch: TodoItem?`도 함께 추가하고 `.sheet(item: $editingFromSearch) { TodoEditorSheet(existing: $0) }`를 기존 sheet 체인에 추가:

```swift
    private var searchResultsList: some View {
        List {
            ForEach(searchResults) { item in
                TodoListRow(item: item, showsQuadrant: true) { editingFromSearch = $0 }
            }
        }
        .listStyle(.plain)
    }
```

(빌드는 Task 5 Step 5에서)

---

### Task 4: 딥링크

**Files:**
- Modify: `project.yml` (URL 스킴)
- Modify: `App/Views/MatrixView.swift` (NavigationStack path + onOpenURL)
- Modify: `Widget/MatrixWidgetViews.swift` (widgetURL + Link)

- [ ] **Step 1: URL 스킴 등록** — `project.yml`의 EisenhowerMatrix 타겟 `info.properties`에 추가 (NSLocalNetworkUsageDescription 아래, 들여쓰기 동일 레벨):

```yaml
        CFBundleURLTypes:
          - CFBundleURLName: com.gunwoo.eisenhower
            CFBundleURLSchemes:
              - eisenhower
```

- [ ] **Step 2: 앱 내 라우팅** — `App/Views/MatrixView.swift`

상태 추가:

```swift
    @State private var path: [Quadrant] = []
```

`NavigationStack {`을 `NavigationStack(path: $path) {`로 교체.

`.sheet(isPresented: $showingSettings) { ... }` 아래에 추가:

```swift
            .onOpenURL { url in
                guard let link = DeepLink(url: url) else { return }
                switch link {
                case .quadrant(let q):
                    path = [q]
                case .item(let id):
                    if let item = store.todo(id: id) {
                        path = [item.quadrant]
                    }
                case .inbox, .review:
                    break  // 2·3단계에서 처리
                }
            }
```

`@Environment(TodoStore.self) private var store`를 MatrixView 프로퍼티에 추가 (없으면).

- [ ] **Step 3: 위젯 딥링크** — `Widget/MatrixWidgetViews.swift`

`SmallMatrixView`의 최상위 `VStack`에 modifier 추가:

```swift
        .widgetURL(DeepLink.quadrantURL(.q1))
```

`CircularAccessoryView`/`RectangularAccessoryView`/`InlineAccessoryView`의 최상위 뷰에도 동일하게 `.widgetURL(DeepLink.quadrantURL(.q1))` 추가.

`MediumMatrixView.quadrantCell`과 `LargeMatrixView.quadrantCell`의 본문 전체를 `Link`로 감싼다 — 기존 `HStack`/`VStack`(padding·background 포함 전체)을:

```swift
        Link(destination: DeepLink.quadrantURL(q)) {
            /* 기존 셀 내용 그대로 */
        }
```

파일 상단에 `import MatrixCore`가 이미 있으므로 추가 import 불필요.

(빌드는 Task 5 Step 5에서)

---

### Task 5: 알림 액션 (완료·1시간 미루기) + 본문에 분류 이유

**Files:**
- Modify: `App/NotificationScheduler.swift` (카테고리·reason·userInfo)
- Create: `App/AppDelegate.swift`
- Modify: `App/EisenhowerMatrixApp.swift` (어댑터 연결)
- Modify: `App/Views/TodoEditorSheet.swift` (schedule 호출에 reason 전달)

- [ ] **Step 1: NotificationScheduler 확장** — `App/NotificationScheduler.swift` 전체 교체:

```swift
import Foundation
import UserNotifications

enum NotificationScheduler {
    static let reminderCategory = "TODO_REMINDER"
    static let completeAction = "COMPLETE"
    static let snoozeAction = "SNOOZE_1H"

    /// 앱 시작 시 1회 — 알림 버튼(완료/1시간 미루기) 카테고리 등록.
    static func registerCategories() {
        let complete = UNNotificationAction(identifier: completeAction, title: "✓ 완료")
        let snooze = UNNotificationAction(identifier: snoozeAction, title: "1시간 미루기")
        let category = UNNotificationCategory(identifier: reminderCategory,
                                              actions: [complete, snooze],
                                              intentIdentifiers: [])
        UNUserNotificationCenter.current().setNotificationCategories([category])
    }

    static func requestAuthorizationIfNeeded() async {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .notDetermined else { return }
        _ = try? await center.requestAuthorization(options: [.alert, .sound, .badge])
    }

    /// reason: LLM 분류 이유 — 내가 쓴 이유를 되돌려주는 넛지 문구 (스펙 §2.3).
    static func schedule(id: UUID, title: String, date: Date, reason: String? = nil) {
        let content = UNMutableNotificationContent()
        content.title = "할 일 알림"
        content.body = title
        if let reason, !reason.isEmpty {
            content.body += "\n'\(reason)' — 지금 5분만 시작해볼까요?"
        }
        content.sound = .default
        content.categoryIdentifier = reminderCategory
        content.userInfo = ["todoID": id.uuidString]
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

- [ ] **Step 2: AppDelegate 작성** — `App/AppDelegate.swift`

```swift
import MatrixCore
import SwiftUI
import UserNotifications

final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        NotificationScheduler.registerCategories()
        return true
    }

    // 앱이 포그라운드일 때도 배너 표시
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound])
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        let userInfo = response.notification.request.content.userInfo
        let actionID = response.actionIdentifier
        Task { @MainActor in
            defer { completionHandler() }
            guard let idString = userInfo["todoID"] as? String,
                  let id = UUID(uuidString: idString),
                  let container = try? TodoStore.makeContainer() else { return }
            let store = TodoStore(container: container)
            switch actionID {
            case NotificationScheduler.completeAction:
                if let item = store.todo(id: id), !item.isDone {
                    TodoActions.toggle(item, store: store)
                }
            case NotificationScheduler.snoozeAction:
                if let item = store.todo(id: id), !item.isDone {
                    NotificationScheduler.schedule(id: id, title: item.title,
                                                   date: .now.addingTimeInterval(3600),
                                                   reason: item.llmReason)
                }
            default:
                break  // 기본 탭 → 앱 열기 (시스템 기본 동작)
            }
        }
    }
}
```

- [ ] **Step 3: 어댑터 연결** — `App/EisenhowerMatrixApp.swift`의 struct 본문 맨 위에 추가:

```swift
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
```

- [ ] **Step 4: 기존 schedule 호출에 reason 전달** — `App/Views/TodoEditorSheet.swift`의 `syncNotification(for:)` 안 `NotificationScheduler.schedule(id: id, title: itemTitle, date: reminder)` 호출을 다음으로 교체 (캡처 변수 추가 포함 — `let reason = item.llmReason`을 `let itemTitle = item.title` 아래에 추가):

```swift
            NotificationScheduler.schedule(id: id, title: itemTitle, date: reminder, reason: reason)
```

- [ ] **Step 5: 일괄 빌드 확인 (Task 2~5)**

앱 빌드 실행. 기대: `** BUILD SUCCEEDED **`. 패키지 테스트 45개 통과 재확인.

- [ ] **Step 6: 커밋**

```bash
git add App Widget project.yml EisenhowerMatrix.xcodeproj
git commit -m "feat: 토글 통합·마감 강조·검색·딥링크·알림 액션"
```

---

### Task 6: 드래그로 사분면 이동

**Files:**
- Modify: `App/Views/QuadrantCardView.swift`

- [ ] **Step 1: 행 draggable** — `TodoRowCompact.body`의 최상위 `HStack`에 modifier 추가:

```swift
        .draggable(item.id.uuidString)
```

- [ ] **Step 2: 카드 dropDestination** — `QuadrantCardView.body`의 `NavigationLink(...) { ... }.buttonStyle(.plain)` 뒤에 추가:

```swift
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
```

`QuadrantCardView`에 `@Environment(TodoStore.self) private var store` 프로퍼티 추가 (현재 없음 — items만 받고 있음).

- [ ] **Step 3: 빌드 + 시뮬레이터 스모크**

앱 빌드 → 설치 → 실행 → 스크린샷 (`/tmp/phase1-final.png`) — 2×2 매트릭스 + 검색바가 보이는지 확인.

```bash
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcrun simctl boot 7631C4A6-DDB6-48F0-B772-3FD75BFA92EE 2>/dev/null || true
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcrun simctl install 7631C4A6-DDB6-48F0-B772-3FD75BFA92EE build/Build/Products/Debug-iphonesimulator/EisenhowerMatrix.app
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcrun simctl launch 7631C4A6-DDB6-48F0-B772-3FD75BFA92EE com.gunwoo.eisenhower
sleep 5
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcrun simctl io 7631C4A6-DDB6-48F0-B772-3FD75BFA92EE screenshot /tmp/phase1-final.png
```

딥링크 스모크:

```bash
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcrun simctl openurl 7631C4A6-DDB6-48F0-B772-3FD75BFA92EE "eisenhower://quadrant/2"
sleep 2
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcrun simctl io 7631C4A6-DDB6-48F0-B772-3FD75BFA92EE screenshot /tmp/phase1-deeplink.png
```

스크린샷에서 '계획' 상세 화면이 열렸는지 확인.

- [ ] **Step 4: 커밋**

```bash
git add App EisenhowerMatrix.xcodeproj
git commit -m "feat: 매트릭스 카드 간 드래그로 사분면 이동"
```

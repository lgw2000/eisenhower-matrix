# 넛지 엔진 (NudgeEngine) 설계

> 작성일: 2026-06-19 · 대상: 아이젠하워 매트릭스 todolist 앱
> 상태: 승인됨 → 구현 플랜 단계로 진행 예정

## 1. 배경 & 문제

앱은 이미 매트릭스/반복/서브태스크/통계/인박스 분류/포커스/위임/백업/Siri 등 기능이 성숙하다.
그러나 "넛지" 기둥은 **수동적**이다:

- `NotificationScheduler`는 **정해진 시각에 쏘는 단순 예약 알림**이다. 유일한 지능은 앱을 열 때
  아침 요약 `body`를 다시 계산하는 것뿐이다.
- `FocusView`는 오늘 할 일을 **보여주기만** 하고, 사용자를 특정 행동으로 *밀지* 않는다.
- 즉 **상태를 읽고 "지금 무엇을 넛지할지" 판단하는 엔진이 없다.**

대부분의 할일앱은 수동적 목록이다. 이 앱을 차별화하는 지점은 **능동적 넛지** —
사용자가 앱을 안 열어도 옳은 행동을 하게 만드는 것이다.

## 2. 목표 (Goals)

상태를 읽고 → 가장 중요한 행동 하나를 골라 → 행동으로 미는 `NudgeEngine`을 만든다.
넛지는 다음 4가지 행동 문제를 공략한다 (사용자가 직접 선정):

1. **Q2 지키기 (핵심)** — 중요하지만 안 급한 일을 미루다 결국 급해지는 패턴 차단.
2. **Q1 과부하 줄이기** — 급한 불이 너무 많을 때 압도/번아웃 방지.
3. **방치/미루기 방지** — 기한 지남·반복 스누즈·위임 후 팔로업 누락.
4. **매일 습관 만들기** — 매일 열어 인박스 비우고 하루를 정리하는 리츄얼 고착(스트릭).

## 3. 비목표 (Non-Goals)

- LLM 기반 넛지 생성은 **이번 범위에서 제외** (향후 Ollama로 문구만 다듬는 선택적 보조층으로 검토).
- 새로운 알림 권한 흐름 변경 없음 (기존 `requestAuthorizationIfNeeded` 재사용).
- 매트릭스/통계/리뷰 등 기존 기능의 동작 변경 없음 — **추가만** 한다.

## 4. 아키텍처

핵심은 `MatrixCore`에 있는 **순수 함수 엔진 하나**다. 결정적·테스트 가능·오프라인·빠름이며
기존 MatrixCore(순수 로직 + 단위 테스트) 패턴에 그대로 맞는다.

```
NudgeEngine.evaluate(todos:, state:, intensity:, now:) -> [Nudge]
```

- 입력은 모두 값 타입(스냅샷). 부작용 없음. SwiftData/UI에 의존하지 않음.
- 출력은 **우선순위로 랭킹된 `[Nudge]`**. 표면은 보통 **top 1개만** 꺼내 쓴다 →
  "한 번에 하나" 가드레일이 구조로 강제된다.

### 4.1 데이터 타입

```swift
public enum NudgeKind: String, Codable, CaseIterable {
    case protectQ2      // Q2 지키기
    case q1Overload     // Q1 과부하
    case stalled        // 방치/미루기
    case habitStreak    // 매일 습관
}

public enum NudgeSeverity: Int, Codable, Comparable {
    case low, medium, high   // 랭킹 정렬 키 (severity 우선, 동률 시 kind 우선순위)
}

public struct Nudge: Identifiable, Equatable {
    public let id: String          // 안정적 dedupe 키 (kind + 대상 식별자)
    public let kind: NudgeKind
    public let severity: NudgeSeverity
    public let title: String       // 짧은 한 줄
    public let body: String        // 구체적+작은 행동 제안 ("오늘 30분만")
    public let action: DeepLink?   // 원탭 라우팅 (기존 DeepLink 재사용)
    public let todoIDs: [UUID]     // 관련 태스크 (배너에서 강조/이동용)
}
```

### 4.2 영속 상태 (`NudgeState`)

앱그룹(UserDefaults)에 저장. 습관/스트릭/무시 학습에 필요한 최소 데이터만.

```swift
public struct NudgeState: Codable, Equatable {
    public var lastOpenedDate: Date?       // 마지막 앱 오픈일 (스트릭 계산)
    public var currentStreak: Int          // 연속 사용일
    public var lastInboxClearedDate: Date? // 인박스 마지막으로 비운 날
    public var dismissedNudgeIDs: [String] // 오늘 무시한 넛지 (당일 재노출 억제)
    public var dismissedDate: Date?        // dismissed 목록 기준일 (날짜 바뀌면 리셋)
}
```

- 앱 오픈 시 `NudgeState.recordOpen(now:)`로 스트릭/날짜 갱신.
- 인박스를 비울 때(`needsReview`가 모두 해소) `lastInboxClearedDate` 갱신.
- 배너에서 넛지를 닫으면 `dismissedNudgeIDs`에 추가, 날짜가 바뀌면 자동 리셋.

## 5. 넛지 규칙 (4 타겟 → 트리거 → 문구)

모두 **기존 `TodoItem` 필드만으로 감지 가능**하다.
(`createdAt`, `dueDate`, `quadrant`, `isDone`, `subtasks`/`subtaskProgress`,
`isOverdue()`, `delegatee`, `followUpDate`, `needsReview`)

| 타겟 | 트리거 조건 | severity | 문구(예시) + 액션 |
|---|---|---|---|
| **protectQ2** | `quadrant == .q2` && 미완 && `createdAt`가 N일 경과 && 서브태스크 진행 0 (가장 오래된 1개) | medium | "이 일 5일째 그대로예요. 오늘 30분만?" → 해당 태스크 열기 |
| **q1Overload** | 미완 `quadrant == .q1` 개수 ≥ 임계치 | high | "급한 불 6개. **제일 작은 것 하나만** 지금" → 가장 짧은 Q1 1개 열기 |
| **stalled** | `isOverdue()` 다수 OR 위임됨(`delegatee` 있음)인데 `followUpDate` 지남·없음 | medium | "3번 미뤘어요. 2분이면 끝날 일이면 지금 끝낼까요?" → 대상 열기 |
| **habitStreak** | 오늘 인박스 미처리(`needsReview` 존재) OR 스트릭 유지 격려 | low~medium | "🔥 4일 연속 정리 중. 인박스 3개만 비우면 오늘도 클리어" → 리뷰 화면 |

> 임계치(N일, Q1 개수 등)는 §6 강도에 따라 조정된다.

### 5.1 랭킹 & 선택 규칙

1. severity 내림차순, 동률이면 kind 우선순위 `q1Overload > stalled > protectQ2 > habitStreak`.
2. `dismissedNudgeIDs`에 있는 넛지는 당일 제외.
3. **"괜찮을 땐 조용히"** — 트리거가 하나도 없으면 빈 배열 반환(넛지 없음).
   단, 긍정 강화용 `habitStreak`(칭찬)는 잘 하고 있을 때 low로 표시될 수 있다.

## 6. 강도 (NudgeIntensity) — 사용자 조절

설정에서 `조용히 / 보통 / 적극` 선택. 엔진 동작과 알림 빈도를 함께 건다.

```swift
public enum NudgeIntensity: String, Codable, CaseIterable {
    case quiet, normal, active
}
```

| | 조용히(quiet) | 보통(normal) | 적극(active) |
|---|---|---|---|
| 인앱 배너 | high severity만 | 전체 | 전체 |
| 알림 | 끔 | 아침 요약만 | 아침+점심+저녁 체크인 |
| 임계치 | 보수적(늦게 뜸) | 기본 | 민감(빨리 뜸) |

## 7. 표면 (Surfaces)

엔진은 단일 진실 공급원(single source of truth). 세 표면이 모두 같은 엔진을 호출한다.

1. **인앱 배너 (핵심)** — `NudgeBanner` 뷰. `MatrixView`/`FocusView` 상단에 **top 1개만**.
   원탭 액션(`DeepLink`/`AppNavigator`) + 닫기(dismiss 학습).
2. **아침 요약 알림 교체** — 기존 `scheduleDailySummary(hour:body:)`의 `body`를
   엔진 top 넛지로 교체. 강도가 `normal`/`active`일 때만. `active`는 점심·저녁 체크인 추가.
3. **위젯 1줄** — 홈화면 위젯에 오늘의 넛지 1줄(엔진 top). 앱 안 열어도 보임.

## 8. 가드레일 (잔소리가 아니라 "작동"하게)

1. **한 번에 하나만** — 표면은 top 1개만 (구조로 강제).
2. **구체적+작게** — "30분만", "제일 작은 것 하나" 등 시작 에너지를 낮추는 문구.
3. **항상 원탭 액션** — 모든 넛지에 즉시 실행 경로.
4. **칭찬도 한다** — 스트릭/긍정 강화로 나무라기 전용이 되지 않게.
5. **괜찮을 땐 조용히** — 트리거 없으면 침묵.
6. **스누즈/무시를 학습** — dismissed 당일 억제 + (fast-follow) `snoozeCount` 입력화.

## 9. 새로 필요한 데이터

- `NudgeState` (앱그룹 저장) — §4.2.
- `NudgeIntensity` 설정값 (`AppSettings`).
- **fast-follow:** `TodoItem.snoozeCount: Int` 1개 추가(미루기 정밀 감지). 1단계에선 불필요.

## 10. 테스트 전략

- `NudgeEngine`은 순수 함수 → **규칙별 단위 테스트**가 1급 시민.
  - 각 `NudgeKind` 트리거 on/off 경계 케이스.
  - 랭킹/선택 규칙 (severity 동률, dismissed 제외, "괜찮을 땐 빈 배열").
  - 강도별 임계치 변화.
  - `now:` 주입으로 시간 의존 결정적 테스트(스트릭/N일 경과).
- `NudgeState` 스트릭 계산(연속/끊김/같은 날 중복 오픈) 단위 테스트.
- 기존 `MatrixCoreTests` 패턴/위치 준수.

## 11. 빌드 단계 (각 단계 독립 검증 가능)

1. **엔진 코어** — `Nudge`/`NudgeKind`/`NudgeSeverity`/`NudgeState`/`NudgeIntensity` +
   `NudgeEngine.evaluate(...)` + **규칙별 단위 테스트**. UI 없음. (가장 핵심·위험 → TDD)
2. **인앱 배너** — `NudgeBanner` 뷰, `MatrixView`/`FocusView` 상단, top 1개 + 원탭 액션 + dismiss.
3. **알림 통합** — 아침 요약 `body` = 엔진 top, 강도별 체크인 스케줄.
4. **습관 상태 + 설정 슬라이더** — `NudgeState` 영속화(앱 오픈/인박스 훅), `SettingsView`에 강도 설정.
5. **위젯 1줄 + `snoozeCount` 학습** (fast-follow).

## 12. 미해결/추후 결정

- 정확한 임계치 기본값(Q2 N일, Q1 개수, overdue 개수) — 구현 중 합리적 기본값으로 시작 후 튜닝.
- 위젯 갱신 주기(타임라인) — 3단계까지 끝낸 뒤 5단계에서 결정.
- Ollama 문구 다듬기(선택적 보조층) — 본 범위 밖, 별도 spec.

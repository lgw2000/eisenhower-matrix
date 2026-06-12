# 기능 확장: 작은 개선 · 방법론 · 넛지 — 설계 문서

- 날짜: 2026-06-12
- 상태: 사용자 승인됨
- 기반: v1 (master, `2026-06-10-eisenhower-matrix-app-design.md`)
- 브랜치: `feat/nudge-features`

## 0. 목표

분류된 할 일을 **실제 행동으로** 연결한다. 세 묶음:

1. **작은 개선** — 마감 강조, 위젯 딥링크, 알림 액션, 드래그 이동, 알림 복원, 검색
2. **넛지 1차 조합** — 실행 시각, 오늘의 단 하나(MIT), 저녁 정산, 5분 첫걸음, 월요일 새 출발
3. **방법론 기능** — 인박스+일괄 LLM 분류, 긴급도 승격 제안, 주간 통계, few-shot 분류

사용자 결정 사항:

- 인박스 기본: + 버튼은 제목만 입력하고 즉시 인박스 저장 (펼치면 풀 에디터)
- MIT: 수동 ★ 지정 + 미지정 시 Q1 1순위 자동 폴백
- 알림 기본 시각: 저녁 정산 21:00 매일, 새 출발 월요일 08:00 (설정에서 변경·끄기)

설계 원칙: 모든 넛지는 개별 끄기 가능, 비난 없는 톤, 자동 변경 금지(항상 제안→확인).

## 1. 데이터 모델 변경 (MatrixCore)

`TodoItem`에 필드 2개 추가 (SwiftData 경량 마이그레이션, 기본값으로 기존 데이터 호환):

| 필드 | 타입 | 의미 |
|---|---|---|
| `isInInbox` | Bool (기본 false) | 미분류 인박스 항목 여부. true면 사분면 미확정 |
| `plannedAt` | Date? | 실행 의도 시각 ("언제 할 건가요?") |

파생 헬퍼 (TodoItem extension, 테스트 대상):

- `isOverdue(now:)`: `dueDate < now의 자정` && !isDone
- `isPromotionCandidate(now:)`: 사분면 == .q2 && !isDone && !isInInbox && dueDate가 now+48h 이내

**MIT 저장** (모델 변경 없음): `AppSettings`에 `mitID: String?`, `mitDateSet: Date?` 추가.
같은 날(`Calendar.isDateInToday`)에만 유효. `AppSettings.currentMITID(now:) -> UUID?` 헬퍼.

`MatrixSnapshot` 확장:

- `inboxCount: Int`
- `mit: TodoSnapshot?` — 규칙: 유효한 mitID의 미완료 항목 → 없으면 nextUp(기존 Q1 우선 규칙)
- init이 `mitID: UUID?` 파라미터를 받는다 (load()가 AppSettings에서 읽어 전달)
- 기존 counts/top/nextUp은 **인박스 항목 제외** (인박스는 사분면 미확정이므로)

`TodoStore` 추가 메서드:

- `inboxTodos() -> [TodoItem]` (생성순)
- `move(_ item:, to quadrant:)` — 사분면 변경 + isInInbox=false + save
- `recentClassifiedExamples(limit: 5) -> [(title: String, quadrant: Quadrant)]`
  — 인박스 아님 && 최신순. few-shot 용

## 2. 작은 개선 (1단계)

### 2.1 마감 지남 강조
- 행(카드·상세·검색결과)에서 지난 마감일은 빨간색 + "지남" 라벨.
- 정렬은 기존 displayOrder(마감 오름차순)로 이미 상단에 옴 — 변경 없음.

### 2.2 위젯 딥링크
- URL 스킴 `eisenhower://` 등록 (project.yml → CFBundleURLTypes).
- 경로: `eisenhower://quadrant/{1-4}`, `eisenhower://inbox`, `eisenhower://review`(정산), `eisenhower://item/{uuid}`(해당 사분면 상세로).
- 위젯: small/circular/rectangular/inline → `.widgetURL(...)` (MIT/Q1), medium·large 셀 → `Link`로 사분면 상세.
- 앱: `onOpenURL` → NavigationStack path 갱신.

### 2.3 알림 액션
- 카테고리 `TODO_REMINDER`: [✓ 완료] [1시간 미루기].
- `UNUserNotificationCenterDelegate`(AppDelegate 어댑터)에서 처리:
  완료 → toggleDone+알림취소, 미루기 → 현재+1시간으로 재예약.
- 할 일 알림 콘텐츠에 `userInfo["todoID"]` 포함, `llmReason`이 있으면 본문에
  "내가 쓴 이유" 한 줄 추가 (예: "'마감이 임박했습니다' — 지금 5분만 시작해볼까요?").

### 2.4 드래그로 사분면 이동
- 행 `.draggable(uuidString)`, 사분면 카드 `.dropDestination(for: String.self)` →
  `store.move(item, to: quadrant)`. 인박스 배지에도 드롭 가능(인박스로 되돌리기).

### 2.5 완료 취소 시 알림 복원
- 앱 내 토글 로직을 `TodoActions.toggle(item, store:)` 헬퍼로 통합 (3곳 중복 제거):
  완료 → 알림 취소 / 완료 취소 → `reminderDate`가 미래면 재예약.
- 위젯 인텐트는 기존 동작 유지(위젯에는 미완료만 표시되므로 해당 없음).

### 2.6 검색
- 메인 `.searchable` — 검색어 입력 중에는 그리드 대신 결과 List
  (제목·메모·태그 대소문자 무시 부분일치, 완료 포함하되 하단).

## 3. 넛지 1차 조합 (2단계)

### 3.1 실행 시각 (실행 의도)
- 에디터 "일정" 섹션에 "언제 할 건가요?" 토글+피커 (`plannedAt`).
- 설정 시 "이 시각에 알림" 토글이 기본 켜짐 → 저장하면 `reminderDate = plannedAt`
  (사용자가 끄거나 별도 알림 시각을 두면 그대로 존중).
- 행에 ⏰ 실행 시각 배지 표시.

### 3.2 오늘의 단 하나 (MIT)
- 행 스와이프(leading) 또는 컨텍스트 메뉴 "오늘의 하나로 ★" → AppSettings에 기록
  (당일 한정, 재지정 시 교체, 완료하면 폴백으로 전환).
- 메인 상단 배너: ★ 오늘의 하나 (체크 버튼 포함).
- 잠금화면 rectangular: "★ 오늘의 하나" + 제목 (MIT 없으면 기존 nextUp 표시 유지).
  inline: "★ {제목}" 우선. 홈 small도 MIT 우선 표시.

### 3.3 저녁 정산
- 매일 `eveningReviewTime`(기본 21:00)에 반복 로컬 알림
  (identifier `nudge.eveningReview`, 카테고리 `EVENING_REVIEW`, 본문은 고정 문구).
- 탭 → `eisenhower://review` → 정산 시트:
  - 오늘 완료 n개 요약 (긍정 톤)
  - 미완료(Q1·Q2 우선) 목록, 항목별: [내일 아침으로](plannedAt=내일 09:00 + 알림) /
    [Q4로] / [삭제] / [5분 첫걸음]
- 설정: 켜기/끄기 + 시각 변경 (변경 시 재예약).

### 3.4 5분 첫 걸음 (LLM)
- `OllamaClient.firstStep(title:note:) -> String` — `/api/chat`, JSON 스키마
  `{"first_step": string}`, 시스템 프롬프트: "5분 안에 끝나는 구체적 첫 행동 한 문장(한국어)".
- 진입점: 행 컨텍스트 메뉴 "시작이 어렵나요?" + 정산 시트 버튼.
- 결과 시트: 제안 문구 + [메모에 추가] (메모 앞에 "첫 걸음: …" 줄 삽입) / [닫기].
- LLM 모드 꺼짐/실패 시: 버튼 숨김/인라인 오류 (기존 에러 규약과 동일).

### 3.5 월요일 새 출발
- 매주 월 `freshStartTime`(기본 08:00) 반복 알림 (identifier `nudge.freshStart`):
  "새로운 한 주예요. '계획'에서 시작할 하나를 골라보세요" → `eisenhower://quadrant/2`.
- 설정: 켜기/끄기 + 시각 변경.

### 3.6 넛지 설정 (AppSettings 추가 키)
`eveningReviewEnabled`(기본 true), `eveningReviewHour/Minute`(21:00),
`freshStartEnabled`(기본 true), `freshStartHour/Minute`(08:00).
`NudgeScheduler`(앱 계층)가 설정 변경·앱 시작 시 두 반복 알림을 (재)예약/해제.
권한은 기존 `requestAuthorizationIfNeeded` 재사용 — 첫 앱 실행 시 요청.

## 4. 방법론 기능 (3단계)

### 4.1 인박스 + 일괄 LLM 분류
- **빠른 추가**: + 버튼 → 컴팩트 시트(제목 + [추가] — 즉시 인박스 저장, 연속 입력 가능,
  "자세히" 버튼 → 기존 풀 에디터로 전환).
- 매트릭스 상단 인박스 배지(개수, 탭 → 인박스 화면, 드롭 대상).
- **인박스 화면**: 항목 리스트, 항목별 사분면 퀵픽(4버튼) / 스와이프 삭제 /
  드래그로 매트릭스 카드에 직접 분류 가능.
- **"AI로 모두 분류"** (LLM 모드 시): 각 항목 classify(few-shot 포함) → 항목별 제안
  사분면+이유 표시 → 항목별 수정 가능 → [모두 적용] → move(). 부분 실패는 해당
  항목만 "분류 실패" 표시하고 나머지 진행.
- **Siri 변경**: `AddTodoIntent`에서 LLM 꺼짐/실패 시 Q2 대신 **인박스**로 폴백.
  다이얼로그: "'{제목}'을(를) 인박스에 추가했어요. 나중에 분류해 주세요."
  (`QuadrantResolver`에 `.inbox` 폴백 모드 추가 — 기존 Q2 폴백 테스트는 갱신.)
- 위젯 medium/large 하단 또는 코너에 인박스 카운트 표시(공간 되는 곳만).

### 4.2 긴급도 승격 제안
- 규칙: `isPromotionCandidate` (Q2 && 마감 ≤ 48h && 미완료).
- 해당 항목 존재 시 메인 배너 "마감 임박한 계획 {n}개 — 검토하기" → 검토 시트:
  항목별 [Q1로 이동] / [그대로 두기]. 자동 이동 없음.
- 행에도 "Q1로?" 미니 배지.

### 4.3 주간 통계
- 툴바 차트 아이콘 → 통계 시트 (Swift Charts):
  - 최근 7일 일별 완료 수 막대 차트
  - 사분면별 완료 분포 (완료 시점 기준)
  - 정체성 문장: "이번 주 {n}개 완료 — 계획을 지키는 사람이에요" (0개면 "이번 주를
    시작해 볼까요?" — 비난 없음)
- 데이터: `completedAt` 기준 집계. 집계 함수는 MatrixCore(`WeeklyStats`)에 두고 테스트.

### 4.4 LLM few-shot 분류
- `ClassifierPrompt.user(...)`에 `examples: [(String, Quadrant)] = []` 추가:
  "참고 — 사용자의 과거 분류:" 섹션으로 최대 5건 포함.
- `OllamaClient.classify(...)`도 examples 전달. 호출처: 에디터 AI 추천, 인박스 일괄
  분류, Siri (모두 `store.recentClassifiedExamples()` 사용).

## 5. 에러 처리 (기존 규약 유지 + 추가분)

| 상황 | 동작 |
|---|---|
| firstStep/일괄 분류 실패 | 인라인 오류, 항목 상태 불변. 일괄은 부분 실패 허용 |
| 알림 권한 거부 | 넛지 알림 예약은 시도하되 미발송 — 설정 화면에 권한 안내 문구 |
| 딥링크 대상 항목 삭제됨 | 해당 사분면(또는 메인)으로만 이동, 오류 없음 |
| MIT 항목이 삭제/완료됨 | 자동 폴백(nextUp)으로 전환 |

## 6. 테스트 (MatrixCore TDD 대상)

- `isOverdue` / `isPromotionCandidate` 경계 (자정, 48h)
- MIT 해석: 당일 유효·익일 무효·완료 시 폴백, snapshot.mit 규칙
- snapshot의 인박스 제외·inboxCount
- `recentClassifiedExamples` 정렬·limit·인박스 제외
- few-shot 프롬프트 포함/생략, `firstStep` 성공·파싱 실패·서버 오류 (Mock)
- `QuadrantResolver` 인박스 폴백 모드 (기존 4케이스 갱신 + 신규)
- `WeeklyStats` 집계 (7일 창, 사분면 분포)
- UI·알림·딥링크·드래그는 빌드 + 시뮬레이터 스모크로 검증

## 7. 범위 제외 (YAGNI)

- 진행률 위젯/스트릭, 통계의 주간 비교·추세
- 정산 알림의 동적 본문(미완료 개수 반영), 조건부 발송
- 인박스 항목의 위젯 노출(카운트 외), 캘린더 연동, 반복 일정
- LLM 스트리밍, 대화형 분류

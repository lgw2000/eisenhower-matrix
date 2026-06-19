# 아이젠하워 매트릭스 iOS 앱 — 설계 문서

- 날짜: 2026-06-10
- 상태: 사용자 승인됨
- 대상 환경: Xcode 26.4 / iOS 26.4 SDK / 배포 타겟 iOS 17.0

## 1. 개요

할 일을 긴급도×중요도 2×2 아이젠하워 매트릭스로 관리하는 iOS 앱.

핵심 요구사항:

1. SwiftUI 기반 iPhone 앱 (한국어 UI)
2. 홈화면 위젯 + 잠금화면 위젯
3. Siri 연동 — 할 일 추가와 조회 (App Intents)
4. 할 일 추가 시 사분면을 수동 선택하거나, **LLM 모드**가 켜져 있으면 원격
   Ollama 서버의 LLM이 사분면 분류를 제안 (제안 후 사용자 확인 방식)

사용자 결정 사항:

- 작업 필드: 풍부 구성 (제목, 사분면, 완료, 메모, 마감일, 알림, 태그)
- LLM 분류 UX: 제안 후 확인 (자동 저장 아님)
- Siri에서 사분면 미지정 시: LLM 모드 켜짐 → Ollama 분류, 꺼짐/실패 → Q2 폴백
- Ollama 주소/모델: 앱 설정 화면에서 입력 (기본 placeholder `http://localhost:11434`)

## 2. 프로젝트 구조

XcodeGen(`project.yml`)으로 Xcode 프로젝트를 생성한다.

| 구성 요소 | 종류 | 역할 |
|---|---|---|
| `EisenhowerMatrix` | 앱 타겟 (`com.example.eisenhower`) | SwiftUI 앱, 설정, App Intents 노출 |
| `MatrixWidget` | 위젯 익스텐션 타겟 (`com.example.eisenhower.widget`) | 홈/잠금화면 위젯 |
| `MatrixCore` | 로컬 Swift 패키지 | 데이터 모델, 저장소, Ollama 클라이언트, 설정 — 두 타겟 공유, 단위 테스트 대상 |

- **App Group**: `group.com.example.eisenhower` — SwiftData 컨테이너와
  UserDefaults를 앱·위젯·Siri 인텐트가 공유한다.
- 빌드 검증은 시뮬레이터(`CODE_SIGNING_ALLOWED=NO`)로 수행한다. 실기기 설치는
  사용자가 Xcode에서 본인 개발 팀을 지정해 수행한다.

## 3. 데이터 모델 (SwiftData, MatrixCore)

`TodoItem` (@Model):

| 필드 | 타입 | 설명 |
|---|---|---|
| `id` | UUID | 고유 식별자 |
| `title` | String | 제목 |
| `quadrantRaw` | Int | 사분면 1~4 (enum `Quadrant` 래핑) |
| `isDone` | Bool | 완료 여부 |
| `completedAt` | Date? | 완료 시각 |
| `note` | String | 메모 (기본 "") |
| `dueDate` | Date? | 마감일 |
| `reminderDate` | Date? | 로컬 알림 시각 |
| `tags` | [String] | 태그 |
| `createdAt` | Date | 생성 시각 |
| `llmReason` | String? | LLM 분류 제안 이유 (채택 시 기록) |

`Quadrant` enum:

- `q1` 긴급+중요 — "즉시 실행" (빨강)
- `q2` 중요 — "계획" (파랑)
- `q3` 긴급 — "위임" (주황)
- `q4` 둘 다 아님 — "제거" (회색)

설정(`AppSettings`, App Group UserDefaults):

- `llmModeEnabled: Bool` (기본 false)
- `ollamaBaseURL: String` (기본 `http://localhost:11434`)
- `ollamaModel: String` (기본 "")

저장소(`TodoStore`): App Group 컨테이너에 ModelContainer를 만들고 추가/수정/
완료 토글/삭제 후 `WidgetCenter.reloadAllTimelines()`를 호출한다.

## 4. 앱 UI (SwiftUI, 한국어)

- **매트릭스 화면**(메인): 2×2 그리드. 각 사분면 카드에 제목·색상·미완료
  카운트·작업 목록(완료 체크 가능). 상단에 태그 필터 칩. + 버튼으로 추가 시트.
- **사분면 상세**: 카드 탭 → 해당 사분면 전체 목록 (미완료/완료 구분,
  마감일 오름차순 정렬 — 마감일 없는 항목은 뒤에 생성순, 스와이프 삭제).
- **추가/편집 시트**: 제목, 메모, 마감일(토글+피커), 알림(토글+피커),
  태그 입력(쉼표로 구분), 사분면 수동 선택 그리드. LLM 모드가 켜져 있으면 "AI 분류 추천"
  버튼 표시 → Ollama 호출 → 제안 사분면+이유 표시 → 사용자가 채택 또는
  수동 변경 후 저장.
- **설정 화면**: LLM 모드 토글, Ollama URL, 모델명, 연결 테스트 버튼
  (`GET /api/tags`로 모델 목록을 받아 선택 가능).

## 5. 위젯 (MatrixWidget)

홈화면:

- `systemSmall`: Q1 요약 (카운트 + 최상위 작업 1개)
- `systemMedium`: 2×2 미니 매트릭스 — 사분면별 카운트 + 상위 작업 1개
- `systemLarge`: 2×2 매트릭스 — 사분면별 상위 작업 2~3개,
  인터랙티브 완료 체크 버튼 (`ToggleTodoIntent`)

잠금화면:

- `accessoryCircular`: Q1 미완료 카운트
- `accessoryRectangular`: 가장 급한 다음 할 일 (Q1 → 마감일 순)
- `accessoryInline`: 한 줄 요약 (예: "Q1 3개 · 보고서 마감")

타임라인: 정적 1엔트리. 데이터 변경 시 앱/인텐트가
`reloadAllTimelines()`를 호출해 즉시 갱신한다.

## 6. Siri / App Intents

| 인텐트 | 역할 |
|---|---|
| `AddTodoIntent` | 제목(필수, 미입력·공백 시 Siri가 되물음) + 사분면(선택, AppEnum). 사분면 미지정 시: LLM 모드 켜짐 → Ollama 분류(타임아웃 8초 — Siri 실행 버짓 ~10초 안에 폴백 다이얼로그까지 보장), 꺼짐/실패 → Q2 폴백. 결과를 음성 다이얼로그로 안내 ("'보고서 작성'을(를) '즉시 실행'에 추가했어요"). |
| `GetTodosIntent` | 사분면(선택) 미완료 작업 조회 — Siri가 읽어주고 스니펫 뷰 표시 |
| `ToggleTodoIntent` | 위젯 완료 체크 버튼용 (entity id로 토글) |

`AppShortcutsProvider`로 한국어 호출 문구 등록 (예: "${applicationName}에 할 일
추가해줘", "${applicationName} 오늘 할 일 알려줘"). 단축어 앱에 자동 노출되어
Siri가 참고할 수 있다.

## 7. LLM 분류 (OllamaClient, MatrixCore)

- 분류: `POST {baseURL}/api/chat`, `stream: false`, `format`에 JSON 스키마 지정
  → 응답 `{"quadrant": 1~4, "reason": "..."}`.
- 시스템 프롬프트(한국어): 아이젠하워 기준 정의 + "JSON으로만 답하라".
  사용자 메시지: 제목, 메모, 마감일(있으면 오늘 날짜와 함께).
- 연결 테스트: `GET {baseURL}/api/tags` → 모델 이름 목록 반환.
- 타임아웃: 앱 내 30초, Siri 경유 8초 (Siri 인텐트 실행 버짓과의 충돌 방지).

## 8. 에러 처리

| 상황 | 앱 내 동작 | Siri 동작 |
|---|---|---|
| Ollama 네트워크 실패/타임아웃 | 인라인 오류 메시지 표시, 수동 선택 상태 유지 | Q2 폴백 + "서버 연결 실패로 '계획'에 추가했어요" |
| 응답 JSON 파싱 실패 / quadrant 범위 밖 | 동일 (인라인 메시지) | 동일 (Q2 폴백) |
| SwiftData 저장 실패 | 인라인 오류 메시지 표시 | 오류 다이얼로그 |
| 알림 권한 거부 | 알림 필드에 안내 문구, 저장은 정상 진행 | — |

## 9. 알림 (로컬 푸시)

- `reminderDate`가 설정된 작업은 `UNUserNotificationCenter`에 예약
  (identifier = TodoItem id).
- 첫 알림 설정 시 권한 요청. 작업 완료/삭제/알림 해제 시 예약 취소,
  알림 시각 변경 시 재예약.

## 10. 테스트·검증

- `MatrixCore` 단위 테스트 (swift-testing):
  - Ollama 응답 파싱 (정상/비정상 JSON, 범위 밖 quadrant)
  - 모의 `URLProtocol`로 OllamaClient 요청/타임아웃/오류 경로
  - Quadrant 정렬·표시 로직, 다음 할 일 선정 로직
- `xcodebuild build` (iPhone 시뮬레이터) 통과 확인. 단위 테스트는 패키지에서
  `swift test`로 실행한다 (앱 타겟에는 별도 테스트 타겟 없음).
- 시뮬레이터에서 앱 실행 스크린샷으로 UI 스모크 확인.

## 11. 범위 제외 (YAGNI)

- iCloud/CloudKit 동기화, 다기기 동기화
- 반복 일정, 위임 대상 관리, 통계/차트
- Apple Watch, iPad 전용 레이아웃
- LLM 스트리밍 응답, 대화형 분류

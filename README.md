# 아이젠하워 매트릭스

긴급도×중요도 2×2 매트릭스로 할 일을 관리하는 iOS 앱 (iOS 17+).

## 기능

- 2×2 아이젠하워 매트릭스: 즉시 실행(긴급+중요) / 계획(중요) / 위임(긴급) / 제거
- 할 일: 제목, 메모, 마감일, 알림(로컬 푸시), 태그(쉼표 구분), 태그 필터
- 홈화면 위젯 small/medium/large — medium/large는 위젯에서 바로 완료 체크
- 잠금화면 위젯 3종 (원형 카운트 / 다음 할 일 / 한 줄 요약)
- Siri 한국어 단축어:
  - "아이젠하워 매트릭스에 할 일 추가해줘"
  - "아이젠하워 매트릭스 할 일 알려줘"
- LLM 모드: 원격 Ollama 서버가 사분면 분류를 제안
  - 앱 안: 제안 후 사용자가 확인·수정 (자동 저장 아님)
  - Siri: 사분면을 말하지 않으면 자동 분류, 실패 시 '계획'(Q2) 폴백

## 빌드

```bash
brew install xcodegen   # 프로젝트 생성에 사용 (개발 시점: 2.45.x)
xcodegen generate
open EisenhowerMatrix.xcodeproj
```

생성된 `.xcodeproj`가 저장소에 포함되어 있어 xcodegen 없이도 바로 열 수 있다.

### 실기기 설치

1. Xcode에서 두 타겟(EisenhowerMatrix, MatrixWidget)의 Signing & Capabilities에 본인 개발 팀 지정
2. App Group `group.com.example.eisenhower`가 본인 팀에서 사용 불가하면 식별자를 바꾸고 `MatrixCore/Sources/MatrixCore/AppGroup.swift`의 `AppGroup.id`도 동일하게 수정
3. 시뮬레이터 비서명 빌드에서는 App Group이 없어 로컬 저장소로 폴백한다(위젯과 데이터 비공유, os_log fault로 진단 가능). 실기기 서명 빌드에서는 정상 공유.

## Ollama (LLM 모드) 설정

1. 원격/로컬 Ollama 서버 준비 — **버전 0.5 이상** (구조화 출력 `format` JSON 스키마 사용)
2. 앱 설정(⚙️) → 서버 URL 입력 (예: `http://192.168.0.10:11434`) → 연결 테스트 → 모델 선택
3. "LLM 분류 사용" 켜기

평문 HTTP 연결을 위해 ATS 예외(`NSAllowsArbitraryLoads`)가 활성화되어 있다.
App Store 배포 시 사유 소명이 필요할 수 있다.

## 테스트

```bash
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test --package-path MatrixCore
```

`DEVELOPER_DIR` 지정이 필요하다 — 기본 CommandLineTools 툴체인은 SwiftData 매크로를 지원하지 않는다.

## 수동 확인 체크리스트 (기기에서)

- [ ] 위젯 추가: 홈화면 길게 누르기 → "아이젠하워 매트릭스" 위젯 (3가지 크기)
- [ ] 잠금화면 위젯: 잠금화면 편집 → 위젯 영역에 추가
- [ ] 위젯 완료 체크 버튼이 동작하고, 알림이 예약된 할 일을 위젯에서 완료하면 알림이 취소되는지
- [ ] Siri: "Siri야, 아이젠하워 매트릭스에 할 일 추가해줘" (앱 1회 실행 후 단축어 등록까지 시간이 걸릴 수 있음)
- [ ] LLM 모드: 설정에서 연결 테스트 후 추가 화면의 "AI 분류 추천"

## 구조

| 경로 | 역할 |
|---|---|
| `MatrixCore/` | 공유 Swift 패키지 — SwiftData 모델, 저장소, 정렬, Ollama 클라이언트, 설정 (단위 테스트 35개) |
| `App/` | SwiftUI 앱 — 매트릭스 UI, 편집 시트, 설정, 알림, Siri App Intents |
| `Widget/` | WidgetKit 익스텐션 — 홈/잠금화면 위젯 6종, 인터랙티브 토글 인텐트 |
| `project.yml` | XcodeGen 프로젝트 정의 (소스 오브 트루스) |
| `docs/superpowers/` | 설계 스펙·구현 플랜 |

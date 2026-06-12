# Liquid Glass 리디자인 — 설계 문서

- 날짜: 2026-06-12
- 상태: 사용자 승인됨 (보완 요청 반영: "투명한 유리 안에 종이가 든 3D 느낌")
- 적용 시점: 1단계(작은 개선) 완료 직후, 2·3단계 기능 이전

## 0. 목표와 컨셉

iOS 26 Liquid Glass 디자인 언어를 앱 전체와 위젯에 적용한다.

**핵심 컨셉 — "유리 슬래브 안의 종이"**: 각 사분면 카드는
(1) 뒤에 비치는 앰비언트 배경 → (2) 떠 있는 **종이 레이어**(내용이 인쇄된 면)
→ (3) 그 위를 덮는 **투명 유리 슬래브**의 3겹 구조로, 빛 굴절·가장자리
하이라이트·그림자가 깊이감을 만든다. 터치 시 유리가 반응한다(interactive).

사용자 관찰: 현재 글래스는 앱 아이콘에만 보임(시스템 자동 처리) — 앱 UI와
위젯은 본 스펙으로 직접 입힌다.

## 1. 타겟 변경

- 앱·위젯 타겟: 배포 타겟 **iOS 26.0** (project.yml `deploymentTarget`).
- `MatrixCore` 패키지: iOS 17 유지 (UI 없음, macOS `swift test` 불변).
- 시뮬레이터 검증: **iPhone 17 Pro (iOS 26.4, id `CB468BB4-FAF0-4A19-A5AB-82DB4BA79BFF`)**.
- 실기기: 사용자 아이폰 iOS 26 이상 확인됨.

## 2. 디자인 시스템 (App/Views/GlassStyle.swift)

재사용 컴포넌트를 한 파일에 모은다:

- **`AmbientBackground`**: 사분면 4색을 꼭짓점에 배치한 은은한 `MeshGradient`
  (채도 낮춤, 다크 모드 자동 적응). 메인 화면 전체 배경 — 유리가 굴절할 빛을 제공.
- **`PaperPanel`**: "종이" 레이어 — `RoundedRectangle`에 시스템 배경색 기반의
  종이 톤(`Color(.systemBackground).opacity(0.92)`), 안쪽 미세 그림자
  (`shadow(radius: 1, y: 1)`)로 유리 속에 떠 있는 인쇄물 느낌.
- **`GlassSlab` (ViewModifier)**: 콘텐츠를 감싸는 유리 —
  `.glassEffect(.regular.tint(색.opacity(0.25)).interactive(), in: .rect(cornerRadius: 24))`
  + 바깥 `shadow(color: 색.opacity(0.25), radius: 12, y: 6)`로 공중 부양감.
- 카드 구조: `GlassSlab { ZStack { PaperPanel().padding(8); 내용.padding(14) } }`
  — 종이가 유리 안쪽에 들어있도록 패딩 차이를 둔다.

## 3. 화면별 적용

| 영역 | 적용 |
|---|---|
| 메인 배경 | `AmbientBackground` (NavigationStack 컨텐츠 뒤) |
| 사분면 카드 4개 | `GlassEffectContainer`로 묶고 각 카드를 유리 슬래브+종이 구조로. 기존 불투명 `tint.opacity(0.12)` 채움 제거 |
| 태그 칩 | `.glassEffect(.regular.interactive(), in: .capsule)`, 선택 칩은 `.tint(accent)` |
| 사분면 상세·검색 리스트 | 시스템 List 유지 (iOS 26 SDK가 자동 처리) + `scrollContentBackground(.hidden)` 위에 옅은 AmbientBackground |
| 에디터 사분면 버튼 4개 | 인터랙티브 글래스, 선택 시 tint 농도 상승 + 흰 보더 → 기존 fill/stroke 로직 대체 |
| AI 제안 박스 | 종이+유리 패널 (`GlassSlab` 재사용, tint=제안 사분면 색) |
| 시트·네비바·검색바 | iOS 26 SDK 빌드로 시스템 자동 글래스 — 코드 변경 없음 |

## 4. 위젯

위젯은 `glassEffect` 미지원 → 같은 컨셉을 머티리얼로 구현:

- 홈 medium/large 셀: 불투명 fill 제거 → **종이 레이어**(`Color(.systemBackground).opacity(0.55)`)
  위에 `.fill(.ultraThinMaterial)` 캡 + `strokeBorder`에 흰색→투명 그라데이션
  (유리 가장자리 하이라이트) + tint 微발광.
- small: 동일 문법의 단일 패널.
- 잠금화면 3종: vibrant 렌더링이라 변경 없음.
- 외곽 유리(위젯 테두리)는 iOS 26 홈 화면이 자동 적용.

## 5. 이후 단계 규약

2·3단계에서 추가되는 MIT 배너, 인박스 배지, 정산·통계 시트, 승격 배너는
모두 `GlassSlab`/`PaperPanel` 문법을 따른다 (해당 플랜에 명시할 것).

## 6. 검증

- iPhone 17 Pro(iOS 26.4) 빌드 + 실행 스크린샷 (라이트/다크 각 1장) 사용자 공유.
- MatrixCore 테스트 45개 회귀 없음.
- 위젯은 빌드 + 코드 검토 (갤러리 추가는 기기에서 수동).

## 8. r2 개정 — "잉크 언더 글래스" (사용자 피드백 반영)

1차 구현은 "겉에 색만 칠한 느낌"이라는 피드백을 받음. 원인: 유리에 tint를
입히고(림에만 색) 내부에 불투명 종이를 깔아 유리 질감·내부 색감이 모두 죽음.

**개정 컨셉** (참고: Apple Liquid Glass 레퍼런스 이미지, kube.io liquid-glass
기법 — 색은 유리 아래, 유리는 무색 굴절체):

- **잉크(InkBackdrop)**: 채도 높은 사분면 색 그라데이션 면 — 카드 위쪽은
  진하고 아래로 사라짐. **유리보다 z-순서 아래**에 깔린다.
- **유리**: `.glassEffect(.clear.interactive())` — 무색 투명. 아래 잉크와
  배경을 굴절시킨다. tint 사용 금지.
- **글레어(GlassGlare)**: 좌상단→우하단 흰색 스트로크 그라데이션으로 빛 반사.
- **배경**: 거의 무채색 밝은 스튜디오 톤(레퍼런스의 흰 배경) — 색 역할은
  잉크가 전담. 기존 4색 메시 배경 폐기.
- **텍스트**: 잉크 진한 상단부는 흰색, 잉크가 사라진 하단부는 .primary.
- 에디터 선택 버튼: 선택 시 잉크 필(채도 높은 캡슐)이 유리 아래 깔림
  (레퍼런스의 "유리 링 속 초록 알약" 문법). 미선택은 무색 유리.
- 칩: 선택 시 미니 잉크 필 + 무색 유리.
- 위젯(glassEffect 불가): 잉크 그라데이션 + 흰 글레어 스트로크 + 반투명
  베이스로 동일 문법 모사. 머티리얼로 잉크를 덮어 탁해지게 하지 말 것.
- PaperPanel·GlassSlab(틴트 유리)·4색 메시 배경은 **폐기**.

## 7. 범위 제외

- 앱 아이콘 제작(시스템 글래스가 기본 처리), 모션/패럴랙스 효과,
  커스텀 글래스 모핑(`glassEffectID` 전환 애니메이션), iPad 레이아웃.

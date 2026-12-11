# ShiftMate 앱 전체 다크모드 도입 검토 및 구현 방향

- 검토일: 2026-12-08
- 상태: **2026-12-08 구현** (ADR-0145). 아래 1~6절은 작업 전 조사 및 제안의 보존본이며 현재 동작은 맨 아래 구현 결과를 따른다.
- 목표: 기존 Shift Harmony 디자인, Cupertino/Navigator/Provider 및 색상 저장 계약을 유지하면서 시스템·라이트·다크 표시 모드를 공용 테마 하나로 지원한다.

## 1. 현재 구조 확인

| 구분 | 코드에서 확인한 사실 | 다크모드 도입 시 영향 |
|---|---|---|
| 앱 루트 | `lib/main.dart`의 `ShiftMateApp`이 `CupertinoApp(theme: AppTheme.lightTheme)` 사용. builder가 `AppUpdateGate`, home이 `AuthWrapper` | 시스템 다크 OS에서도 앱 라이트로 고정. 업데이트 게이트·스플래시·로그인도 테마 적용 대상 |
| 공용 테마 | `lib/core/theme/app_theme.dart`에 lightTheme/darkTheme, dark_background_color=#12141C, dark_surface_color=#1E212A 존재. primary·본문/제목 TextStyle·cardDecoration()은 기존 라이트 정적 값 재사용 | 루트에서 darkTheme만 선택해도 카드·글씨·버튼·배경은 함께 전환되지 않음 |
| 탭/route | `lib/core/navigation/main_tab_page.dart`는 IndexedStack과 탭별 Navigator로 탐색 이력을 보존. Material Scaffold는 배치용. 유리형 바는 이미 CupertinoTheme.brightnessOf(context) 검사, 일부 라이트 색상과 대비 helper는 그대로 사용 | 같은 Navigator key/ProviderScope를 보존해야 하며 중첩 route·root modal·반투명 바까지 전환해야 함 |
| 설정 | `features/auth/presentation/pages/settings_page.dart`에 실제 외관 설정 없음. 미지원 다크모드 행은 과거 제거(DECISIONS / PROJECT_CONTEXT). 앱은 Riverpod 2.6.1 및 SharedPreferences 2.3.4 범위 의존성을 이미 사용 | 준비 중 행을 그대로 복원하지 말고 전체 전환 완료 시 실제 설정 추가. 신규 패키지 필요 없음 |
| 근무 색상 | `shift_color_selection.dart`의 calculateShiftColor()가 고정 흰색과 base_color를 0~100 농도로 혼합. ADR-0010/0011, API 가이드의 color/base_color/color_intensity 계약과 연결됨 | 팔레트 표면을 기준으로 계산하지 않는다. 저장값·서버/위젯/알람 전달값과 화면에서의 대비 보정을 분리 |
| 네이티브 | Android values-night/styles.xml 존재, iOS LaunchScreen.storyboard 배경은 흰색. SwiftUI 위젯은 자체 WidgetPalette와 환경 colorScheme 사용 | OS 런치/시스템 바와 앱 사용자 선택의 일치 검토. 위젯은 시스템 외관 유지 권장(별도 정책) |

소스 정적 검색(생성된 .g.dart/.freezed.dart 제외 149개 Dart 파일, 주석 포함 토큰 출현 횟수): `AppTheme.` 57파일 1,095회; `AppTheme.*_color` 54파일 565회; heading/body 스타일 48파일 310회; `Color(0x...)` 9파일 65회; CupertinoColors 21파일 51회 중 white/black 15파일 20회. 이 수치는 조사 범위이며 모두 교체해야 하는 항목 수는 아니다. 특히 정적 radius/spacing, 브랜드 및 실제 근무 색상은 유지해야 한다.

| 영역 | AppTheme 참조 횟수 | 주요 대상 |
|---|---:|---|
| calendar | 476 | 월/상세, 근무 입력, 개인 일정, 날짜/시간/색상 피커, 설정 |
| group | 159 | 그룹 목록/달력/정보, 인원 아바타·점, 생성·편집·초대 |
| friend | 154 | 친구 목록/달력/설정, 알림, 그룹 미리보기 |
| auth | 134 | 로그인, 가입/프로필 입력, 설정, 인증번호 |
| support_board | 92 | 일반/관리 게시판, 문의 작성·상세, 성공/오류 상태 |
| app_update | 30 | 업데이트 차단 화면, APK 설치·진행 상태 |
| shift_alarm | 20 | 알람 입력/목록 및 애플리케이션·플랫폼 색상 기본값 |

설치된 Flutter SDK에서 CupertinoApp의 테마 resolve 및 status bar 분기, CupertinoTheme.brightnessOf()의 명시적 brightness 우선 규칙, View의 MediaQuery 제공을 확인했다. 현재 정적 텍스트 색 #191C1E를 기존 dark background #12141C 위에 그리면 대비는 약 **1.07:1**, 현재 primary #0061A4는 약 **2.84:1**이다. 따라서 테마 루트만 교체하는 방식은 불충분하다.

## 2. 추천 아키텍처 (Flutter UI 전용)

```text
SettingsPage (화면 모드: 시스템 / 라이트 / 다크)
  → appearanceProvider (Riverpod 전역 수명)
      ↔ AppearanceStore (SharedPreferences, app_appearance_v1)
  → ShiftMateApp (유일한 모드 해석 위치)
      + MediaQuery.platformBrightnessOf(context) [시스템 모드]
      + MediaQuery.highContrastOf(context)
  → AppTheme.themeFor(effective_brightness, high_contrast: ...)
  → 기존 CupertinoApp / AppUpdateGate / AuthWrapper
      → 기존 MainTabPage / nested Navigator / 페이지 / sheet / dialog
      → AppTheme.of(context) [실제 적용된 CupertinoTheme의 밝기 기반 토큰]
```

**추천: Cupertino 유지 + context 기반 의미 토큰.** MaterialApp 변경, 화면별 is_dark 플래그, 모든 위젯의 Riverpod 직접 구독, 전역 mutable 색상 싱글턴은 사용하지 않는다. Flutter CupertinoDynamicColor가 자동으로 해석되는 Cupertino 컴포넌트는 재사용하되, Container/BoxDecoration/CustomPainter/CalendarStyle/Color.alphaBlend/computeLuminance는 해석된 실제 Color를 전달한다. SDK CupertinoApp은 자체 CupertinoTheme 설치 *전* 전달 테마의 동적 색을 resolve하므로 수동 라이트/다크와 OS 반대인 조건에서도 헤더 재질을 명시적으로 올바른 팔레트로 생성하고 검증한다.

### 파일 구조 제안 (검토 당시)

| 파일 | 역할 / 의존성 / 사용 예 |
|---|---|
| `lib/core/theme/app_theme.dart` (기존) | 모드별 불변 토큰 및 CupertinoThemeData 생성, context 접근 facade. Flutter Cupertino와 아래 토큰에 의존. `AppTheme.of(context)`, `AppTheme.themeFor(brightness, high_contrast: ...)` |
| `lib/core/theme/app_theme_tokens.dart` | Light/Dark 의미 색상(텍스트·표면·상태)과 색을 결합한 타이포/카드 helper. Flutter Color/TextStyle. `final theme = AppTheme.of(context); theme.cardDecoration()` |
| `lib/core/theme/app_appearance.dart` | 사용자 선택 enum `AppAppearance { system, light, dark }`과 brightness 해석. Flutter Brightness만 의존 |
| `lib/core/theme/app_appearance_store.dart` | 기기 로컬 읽기/쓰기, 잘못된 값 fallback, 저장 실패 결과. SharedPreferences, enum 의존. 예: `store.save(AppAppearance.dark)` |
| `lib/core/theme/app_appearance_provider.dart` | 앱 전역 StateNotifierProvider(기존 Riverpod 스타일), 초기값 주입·저장/실패 처리. enum/store 의존. `ref.watch(appearanceProvider)`는 루트·설정에서만 사용 |

형태/간격/폰트 family 등 밝기와 무관한 디자인 상수는 기존 AppTheme에 정적으로 유지한다. 배경/전경 쌍과 텍스트 스타일은 인스턴스로 분리한다. 기존 라이트 정적 색상 API는 마이그레이션 동안만 호환용으로 남기고 마지막에 삭제/사용 제한한다. 색상이 포함된 기존 const Text/BoxDecoration/TextStyle은 필요한 위치만 runtime 토큰 참조로 바꾸고, 밝기 변경에 무관한 const 치수/위젯은 유지한다. context 기반 색상은 build 또는 그 하위 helper에서 조회하며 initState/static final에 선택된 테마를 캐시하지 않는다. 앱 UI가 아닌 데이터 저장 기본색은 별도 고정 팔레트로 분리한다. 알람 application/data에서 AppTheme.primary_color를 플랫폼에 전달하는 두 지점(shift_alarm_coordinator.dart, shift_alarm_platform.dart)은 기존 고정 브랜드 값 #0061A4 의미를 유지한다.

예시(설계 의사 코드, 현재 구현 아님):

```dart
final appearance = ref.watch(appearanceProvider);
final brightness = switch (appearance) {
  AppAppearance.system => MediaQuery.platformBrightnessOf(context),
  AppAppearance.light => Brightness.light,
  AppAppearance.dark => Brightness.dark,
};
return CupertinoApp(
  navigatorKey: rootNavigatorKey,
  navigatorObservers: [rootNavigationObserver],
  theme: AppTheme.themeFor(
    brightness,
    high_contrast: MediaQuery.highContrastOf(context),
  ),
  builder: (context, child) => AppUpdateGate(child: child!),
  home: const AuthWrapper(),
);
```

```dart
// Widget build 또는 context를 받는 helper에서 사용한다.
final theme = AppTheme.of(context);
return Container(
  decoration: theme.cardDecoration(),
  padding: const EdgeInsets.all(AppTheme.spacing_md),
  child: Text('근무 일정', style: theme.body_large),
);
```

`CupertinoThemeData`의 brightness, primaryColor, primaryContrastingColor, scaffoldBackgroundColor, barBackgroundColor, textTheme(본문/제목/액션/탭/피커), selectionHandleColor 등 같은 팔레트를 사용한다. Material Scaffold와 근무 폼의 Material 위젯/오버레이는 실제 하위 트리 검증으로 색상 일치 여부를 확인한다. 필요한 경우에만 동등한 로컬 Material Theme를 제공하며 MaterialApp으로 바꾸지 않는다.

### 표시 모드 및 상태 정책 (제안)

- 화면 모드는 계정/도메인 상태가 아니라 **설치 기기 단위의 UI preference**다. 서버 API/DB/사용자 프로필 변경 없음. 계정 로그아웃·전환에도 유지한다.
- 처음 설치/미등록/잘못된 저장값은 시스템 모드 권장. 완전 전환 전에는 루트 라이트 유지(개발/QA에서만 다크 활성화), 전체 팔레트 적용 후 기본 시스템으로 공개한다. 기존 앱이 업데이트 후 바로 시스템 외관을 따르게 되는 behavior change는 공개 전에 승인한다.
- 기존 main() 초기화에서 저장 모드를 읽고 ProviderScope override 등으로 초기값 주입하여 Flutter 첫 화면부터 동일한 색을 적용한다. 읽기 실패는 기본 모드로 복구(로그인·강제 업데이트를 막지 않는다).
- SharedPreferences 문자열 안정 키 `app_appearance_v1`: system/light/dark. enum index 저장 금지. provider는 non-autoDispose. 모드 선택은 즉시 반영하되 저장 완료까지 재입력 방지/직렬화, 쓰기 실패는 이전 모드로 복구하고 기존 오류 안내 방식 사용. 기기 OS 밝기 변경 시 system에서만 자동 갱신(실제 밝기를 저장하지 않는다).
- SettingsPage의 별도 '화면 표시' 섹션에 '화면 모드' 행+현재 선택 값, 세 가지 단일 선택 항목(시스템 설정 따르기/라이트/다크). ON/OFF 스위치는 시스템 모드를 표현하지 못하므로 미사용. 현재 선택/뒤로 이동/접근성 semantics 제공.
- 변경 시 App key, root/탭 Navigator key, ProviderScope 및 계정별 provider 수명·탭·현재 월, 선택일·미저장 입력·스크롤을 그대로 보존. 외관 변경만으로 API 재요청/알람 재예약/위젯 스냅샷 재전송/토큰 갱신하지 않는다.

## 3. 시각 토큰 (기존 라이트 값 유지, 다크는 후보)

다크의 base/surface는 기존 코드값을 활용하고, 브랜드 인상과 날짜/근무 정보의 구조는 유지한다. 아래 신규 dark 색상은 실화면 렌더 비교 후 확정한다. 표준 UI 글자 4.5:1 이상, 핵심 아이콘/조작 경계 3:1 이상 목표. 장식 separator는 의미 있는 조작 경계와 별도 토큰으로 둔다.

| 역할 | Light (현행/신규 역할) | Dark (후보) |
|---|---|---|
| background | #F8F9FB | #12141C |
| surface | #FFFFFF | #1E212A |
| surface_container_low / normal / high / highest | #F2F4F6 / #ECEEF0 / #E6E8EA / #E0E3E5 | #181B24 / #252A34 / #2D333E / #363D49 |
| on_surface | #191C1E | #E8EAF0 |
| on_surface_variant | #414750 | #B7BEC9 |
| primary (action/selected/icon) | #0061A4 | #9ED0FF |
| on_primary (버튼 글자) | #FFFFFF | #002E52 |
| selection_outline/action_emphasis (기존 primary_dark) | #00497D | #9ED0FF |
| outline / outline_variant | #717782 / #C1C7D2 | #A1A8B5 / #535C6C |
| holiday/error (의미 역할 별도) | #E53935 / #B3261E | #FFB4AB / #FFB4AB |
| error_container / on_error_container | #FFDAD6 / #93000A (설정 현재값) | #572422 / #FFD2CD |

후속 토큰: on_primary_container, success_container/on_success_container, destructive fill/on fill, subdued/outside_date, selected/pressed/disabled, navigation glass/scrim/shadow, divider, focus outline. `surface_color`를 흰 글자 또는 고정 흰색 혼합 용도로 사용한 곳은 역할별 on_.../fixed_white로 재분류한다. 소셜 로그인 PNG 및 사용자 색상/색상 wheel의 RGB 그라데이션은 고정 본래 색을 존중한다.

정적 계산 결과(불투명 HEX의 WCAG 상대휘도): dark 본문/background 15.28:1, 보조/surface 8.59:1, primary/surface 9.89:1, on_primary/primary 8.54:1, holiday/surface 9.47:1, error 글자/container 9.13:1. 기존 outline_variant의 dark 후보는 surface와 2.38:1이므로 장식용만 허용하며 조작 경계에는 outline(6.72:1)을 사용한다. 밝은 primary로 바꾸고 버튼 흰 글자를 유지하면 1.63:1이므로 on_primary 분리가 필수다. 실제 반투명 재질·글자 alpha·다른 표면은 추가 합성 검증한다. 라이트 기존 대비 미달 항목도 후속 조사해 필요한 최소 범위에서 별도 기록한다.

## 4. 캘린더/근무 사용자 색상: 가장 중요한 예외

1. `CalendarMonthView`와 CalendarMonthHeader, CalendarViewport·CalendarScheduleCard, 날짜 선택 시트, 메인/친구/실제 그룹/미리보기에서 같은 의미 토큰을 사용한다. 현재 `CalendarDayPresentation.date_color`는 주입된 색이고, 오늘 휴일 판단은 accent_red_color와의 동일성 비교를 한다. 향후 요일/공휴일 의미(role enum 또는 기존 holiday predicate)를 명시하고 theme 선택 후 렌더에서 색을 해석하도록 권장한다. 오늘 캡슐 34×26, 날짜 스타일, 선택 테두리 2dp, 월 개요/상세·일정점/막대와 정보 의미는 기존 ADR-0005/0012/0134 및 이후 구현 유지.
2. 오늘과 선택 tint는 실제 canvas 위에서 합성한다. 예를 들어 dark 후보의 배경과 18% tint로 합성하면 오늘 평일 10.19:1, 토요일 7.54:1, 휴일 7.34:1이고 8% 선택 tint 대비 outline 9.69:1이다. 동시에 오늘이자 선택된 날, 인접 월(현재 40% opacity), 일정 marker/막대(12% tint), 그룹 1~다수 점, 월 경계 겹침은 실제 레이어 합성 후 별도로 측정한다. 이전/다음 달 날짜도 정보이므로 단순 alpha 감쇠만으로 대비를 결정하지 않는다.
3. 사용자 근무 색상 최종값/기준색/농도 계산(고정 #FFFFFFFF, 0~100), 기존 API format/parse, HEX/RGB/최근색, DTO/DB/친구·그룹 공유를 절대 테마에 따라 변화시키지 않는다. 실제 색상 스와치에서 표시한 색과 저장값은 일치해야 한다.
4. `readableForegroundColor`는 현행 canvas=라이트 surface와 전경 light/dark fallback 사용. 후속에는 실제 부모 canvas를 필수로 전달(알파·선호색 합성), 대비를 기준으로 가독 전경 선택. 고정 흰색/검정 계열의 ink와 테마 surface를 구분하고 4.5:1 미달 시 충분한 대비 보장 fallback 제공. 사용자색을 약화시킨 반투명 dot나 경계가 배경에 묻히면 표시용 outline/텍스트/형태를 보정하되 데이터값은 유지한다. `ShiftBadge`, `ShiftTypeButton`, `ShiftTypeCard`, `CalendarMonthView`, group/preview 및 편집 미리보기에서 공통 적용.
5. 색상 picker wheel/gradient의 HSV 흰색/검정은 수학적 색상 표현이다. 현재 `_ColorWheelPainter`의 흰색 참조 등은 역할 조사 후 테마에 반응하지 않는 고정 색으로 분리한다. group member identity 팔레트도 저장 의미나 그룹 매핑 자체는 유지하고 가독성·아바타 경계만 조정한다.
6. 권한·공개 레벨·미조회 데이터·선택 날짜·timezone·API 호출 흐름은 유지한다. 기존 drawio에는 현재 DDL에서 제거된 calendars/calendar_shares 구조도 남아 있으므로, 데이터/가시성 변경 근거로 사용하지 않고 현행 AGENTS 및 코드/ADR의 계약을 유지한다. 공개 범위 공용 `LevelSelector`는 track/selected/on_selected 색상만 변경.

## 5. 단계별 이전 계획

| 단계 | 적용 | 완료 조건 |
|---|---|---|
| 1. 공용 기반 | AppThemeTokens + context resolver + Cupertino light/dark factory, appearance store/provider. 정적 팔레트 사용 분류 및 테마 선택 테스트 | 기존 라이트 동일성, 저장 round-trip, 실패 fallback, theme 전환시 root route 유지. 제품 라이트 고정 |
| 2. 공용 UI + 앱 셸 | 스플래시/로그인/가입, 업데이트 게이트, glass tab, navigation bar, 공용 카드/LevelSelector/피커 기본, 오류·로딩/빈 화면 | OS와 명시 선택의 4가지 반대/동일 조합 및 high contrast, 앱 외관 일치. 공용 widget 재사용 |
| 3. 캘린더/근무 (최우선 상세 QA) | 공용 월/상세 셀, main/friend/group/preview, 일정막대/오늘/선택/근무 배지, 개인일정 폼, 근무 입력/색상/알람 설정 | 사용자 ARGB/농도/요청 동일, 날짜/요일 의미·접근성/레이아웃 회귀 |
| 4. 전체 화면 | 친구/그룹 CRUD/알림/설정·지원·문의/관리 및 나머지 feature flag 경로 | 밝은 패널 잔존 없음, 상태색/소셜 브랜드·입력/모달/권한 오류 전환 |
| 5. 시스템 연동/공개 | OS 시작 화면·시스템 바, 설정 3모드 노출, 첫 실행 기본 시스템 적용 | 재실행/OS 전환/다른 계정/강제 업데이트/푸시 이동 테스트와 실제 기기 시각 인수. 공개할 기본 정책 확정 |
| 6. 마무리 | deprecated 정적 UI 색상 접근 제거/신규 리뷰 체크, 최종 ADR/문서 | 두 테마 전체 회귀, 대비 확인, 코드 포맷/lint/diff 검사 |

초기 단계는 `APP_DARK_MODE_ENABLED` 같은 임시 빌드 gate로 기존 라이트를 유지하는 선택지를 권장한다(제안 이름이며 아직 없음). 기능적으로 분리된 새 페이지나 Navigator를 라이트/다크용으로 복제하지 않는다.

### 안전영역·네이티브 경계

- Android 기존 values/values-night 리소스와 런치 화면 조합, status/navigation bar 아이콘 및 edge-to-edge 실제 기기 검증. iOS storyboard 흰색 launch 배경은 시스템 의존 adaptive 색 검토. 앱 override는 Flutter 시작 전 OS 런치에 바로 반영되지 않을 수 있으므로 native bridge가 필요한지 별도 인수 후 결정한다.
- SwiftUI 위젯은 `ios/ShiftMateWidget/ShiftMateWidget.swift`가 `@Environment(\.colorScheme)`와 WidgetPalette로 자체 색을 적용하고 있다. 이번 앱 표시 preference를 WidgetKit에 공유하지 않고 시스템 모드 유지 권장. 위젯·알람 실제 네이티브 UI 수정은 별도 작업(앱 내부 관련 페이지는 다크 적용).

## 6. 테스트/완료 기준 및 롤백

- 단위: preference 없는 값/유효3값/손상/읽기·쓰기 예외/연속 선택, 시스템 밝기 변화(명시 모드 무관), 색쌍·alpha blend 대비, 사용자 색 intensity0/50/100·RGB/HEX/최종 저장값 유지.
- 위젯: root에서 system/light/dark 전환 후 실제 CupertinoTheme brightness/렌더된 배경/카드/텍스트 스타일/아이콘/선택 및 오류 색을 검사. 기존 테스트의 dark flag가 실제 제품 다크 테마 전환을 보장하지 않으므로 test/core/navigation/main_tab_page_test.dart 등 기존 테스트에 상태/색 검사 추가. test/core/widgets/level_selector_test.dart, calendar_today_indicator_test.dart, compact_layout_test.dart 등 기존 기반 확장. 모드 바꾸기 전후 동일 route/selected tab/날짜/scroll·미저장 입력·modal·계정·API 호출 횟수 확인.
- 화면: 320/375/390px, 가로 및 태블릿·글자 1/2/3.2배·고대비·동작 줄이기. 메인/친구/실제 그룹/미리보기 월·상세, 오늘+선택+공휴일, 근무 배지·입력·시간/색상 피커, 개인정보·친구설정 레벨, 로그인/인증/설정/푸시/알림/게시판·강제 업데이트/에러 및 빈 상태. 두 테마 화면 렌더 비교 및 합성 대비 확인. Android/iOS 실기기에서 OS 변경/재실행, 시스템 바/키보드/피커/sheet와 보조기술 검증.
- 후속 검증 실행 예: `flutter test --no-pub --dart-define=KAKAO_NATIVE_APP_KEY_STAGE=test-stage-key` + 그룹/관리 등 기존 활성화 flag 별 테스트(기존 프로젝트 가이드 참조); 변경 Dart formatter와 analyzer 0진단. 실제 데이터/서버/API 요청 정책 불변 확인.
- 롤백: 공개 전 gate/루트 선택을 light로 복귀하면 기존 외관으로 돌아오도록 설계한다. 모드 prefer 저장값을 도메인과 분리해 제거 또는 재사용 가능. 필요 시 단계별 소스/테스트/문서 변경만 되돌린다. 데이터 migration/서버 롤백 필요 없음.
- 이번 검토 검증: 현재 프로젝트 문서/ADR/DB 다이어그램 및 Flutter 엔트리포인트·토큰·관련 색상 참조, 저장 계약, 설정·네이티브 리소스·설치 SDK 코드 대조, 정적 참조 수와 후보 색쌍 상대휘도 계산 완료. UI/UX Pro Max의 Flutter/대비 지침 참고. 제품 코드를 변경하지 않았으므로 Flutter 테스트/실기기 렌더·배포는 이번 분석에서 수행하지 않음.

파일 역할/의존성/사용 예: 이 계획서는 후속 다크모드 구현 단계의 입력 문서다. 현재 `PROJECT_CONTEXT.md`, `DECISIONS.md`, Flutter 코드, SHIFT_TYPE_COLOR_METADATA_API_GUIDE, SDK와 네이티브 리소스에 의존한다. 구현 시 2절 공용 기반 → 5절 단계별 작업 → 6절 검증을 기준으로 실제 채택한 정책을 ADR로 확정하고 PROJECT_CONTEXT/WORKLOG를 갱신한다. 이 문서만으로 제품 동작 또는 ADR을 변경한 것으로 간주하지 않는다.


## 7. 구현 결과 (2026-12-08, ADR-0145)

- **Behavior change:** `APP_DARK_MODE_ENABLED` 기본 true. 저장값이 없는 최초 실행/레거시 설치는 시스템 밝기를 따르며 설정 → 화면 → 다크 모드 설정에서 팝업의 시스템 설정 따르기/라이트/다크를 고를 수 있다. 사용자 후속 요청으로 섹션/메뉴 명칭을 변경하고 목록 행의 현재 선택값 보조 문구는 표시하지 않는다. 팝업 선택값과 체크 표시 및 저장/전환 동작은 유지한다. 다른 기기에는 동기화하지 않는다. `--dart-define=APP_DARK_MODE_ENABLED=false`는 기존 라이트 외관 고정 + 설정 행 숨김으로 복구한다(저장값은 유지).
- `main.dart`가 `AppAppearanceStore.load()`를 최초 Flutter frame 이전에 실행하고 `initialAppearanceProvider`와 store를 root ProviderScope에서 주입한다. `ShiftMateApp`만 Riverpod 선택을 밝기로 해석한다. 설정 페이지는 선택과 저장 결과를 관찰하고, 나머지 UI는 `AppTheme.of(context)`로 실제 CupertinoTheme 밝기에 접근한다. 저장 실패는 이전 모드 복원/오류 안내 및 SharedPreferences 캐시 reload를 시도한다. 로그인/로그아웃·라우팅·기존 환경/서버 정책과 독립이다. 동시에 열린 일정 폼과 날짜 선택·현재 route 및 tab state를 보존한다.
- `AppThemeTokens`는 불변 light/dark 팔레트, body/heading, 카드·경계, 고정 브랜드 색과 구분된 on_primary/error/success/info 역할을 제공한다. `AppTheme.themeFor(brightness, high_contrast: ...)`가 명시적 brightness와 네이티브 컨트롤의 text/primaryContrastingColor 및 재질을 설정한다. 기존 라이트 정적 상수는 팔레트 구성·레거시 테스트 기준으로만 남겼다. 제품 화면에서 정적 AppTheme 색/텍스트 스타일 접근은 제거했다. 새로운 UI는 context 참조를 사용한다.
- 캘린더는 `CalendarDateRole`(weekday/saturday/holiday)로 날짜 의미를 색과 분리한다. 실제 4개 캘린더 호출부가 role을 전달하고 공용 CalendarMonthView에서 해석한다. 레거시 테스트용 date_color 주입도 지원한다. 다크 인접 월 날짜 글자 opacity는 0.7로 의미색과 대비를 유지하고, 오늘 캡슐/선택·일정 표시의 치수/기간·탭 동작은 유지한다. 다크에서 실제 배경과 3:1 미만인 근무점/근무 배지·일부 원형 버튼/카드의 표시 경계를 보완한다. 글자색은 실제 합성 표면, fixed white/dark ink 및 필요 시 black/white fallback으로 선택한다.
- 근무 타입 추가 시 기본 원본색 `AppTheme.brand_color`=#0061A4, 색상 휠의 고정 흰색과 `calculateShiftColor()`의 흰색 농도 혼합, 알람 기본 전달색, API parse/format·사용자 ARGB/농도 및 그룹 identity 색상은 모드에 의해 재계산/저장되지 않는다. 알람 application/data의 참조를 brand_color로 명시했다. 미등록 근무색 기본값은 기존 시스템 회색의 라이트 실값(#8E8E93)을 고정 fallback으로 사용한다.
- Android의 values 및 values-night `appearance_colors.xml`이 `shiftmate_launch_background`를 정의하고 기존 LaunchTheme/NormalTheme 및 launch_background drawable가 사용한다. iOS `Assets.xcassets/LaunchBackground.colorset/Contents.json`은 light/default 및 dark 색을 제공하며 기존 LaunchScreen.storyboard에서 참조한다. OS 시작 화면은 시스템 밝기를 따르고 사용자 강제 모드는 첫 Flutter frame에 반영한다. OS 독립 위젯/알람 화면·실제 SDK OAuth 외부 UI는 변경하지 않았다.
- 기존 화면의 색·스타일뿐 아니라 공용 level selector, 유리형 탭, modal/sheet/dialog, 로그인/가입·프로필, 근무 폼/색상/알람, 제한 업데이트/APK, 실제 그룹 및 미리보기, 친구/알림, 문의 게시판 일반/관리 화면과 상태 배지를 전환했다. 라이트의 기존 레이아웃·폰트·표본 색상을 유지했고 설정 행 추가, 대비 보정 및 OS 런치 배경 외 부가 기능 변경은 없다.

### 신규 영구 파일의 역할 / 의존성 / 사용 예

| 파일 | 역할 / 의존성 / 사용 예 |
|---|---|
| `lib/core/theme/app_appearance.dart` | enum·안정 문자열/OS brightness 해석(Flutter Cupertino). `AppAppearance.system.resolve(system_brightness)` |
| `lib/core/theme/app_appearance_store.dart` | SharedPreferences 로컬 키 app_appearance_v1 읽기/쓰기/예외 처리. `AppAppearanceStore().load()` |
| `lib/core/theme/app_appearance_provider.dart` | Riverpod Store/초기값 provider 및 앱 전역 non-autoDispose 선택 notifier. `ref.read(appearanceProvider.notifier).setAppearance(AppAppearance.dark)` |
| `lib/core/theme/app_theme_tokens.dart` | AppTheme 정적 라이트 기준과 Flutter Color/TextStyle로 실제 표시 팔레트 제공. `AppTheme.of(context).body_large`, `theme.cardDecoration()`, `theme.readableForegroundColor(fill, canvas_color: parent)` |
| `android/app/src/main/res/values{,-night}/appearance_colors.xml` | 시스템 밝기에 따른 리소스 색. launch drawable 및 NormalTheme에서 `@color/shiftmate_launch_background` 사용 |
| `ios/Runner/Assets.xcassets/LaunchBackground.colorset/Contents.json` | Xcode의 Any/Dark 네이티브 시작 화면 색. LaunchScreen.storyboard의 LaunchBackground namedColor 사용 |
| `test/core/theme/app_appearance_test.dart` | WidgetTester/SharedPreferences mock/Riverpod 및 색상 계산 함수에 의존. 모드 복원·오류/연속 선택·OS 반대 설정·고대비·명도 및 농도 계약 검증. `flutter test --no-pub test/core/theme/app_appearance_test.dart` |
| `output/dark_mode_preview_2026-12-08/appearance-*.png` | 실제 ShiftMateApp / MainTabPage / SettingsPage / CalendarMonthView / PersonalEventFormModal의 WidgetTester 렌더(390×844, 번들 폰트, 모의 인증/달력/친구/그룹/업데이트). 아래 명령의 레퍼런스 결과이며 제품 런타임 의존성 없음. |

렌더 재현(이미지는 임의 사용자 개인정보가 아닌 테스트 fixture):
```sh
NAV_RENDER_OUTPUT=/tmp/shiftmate_dark_mode_render flutter test --no-pub \
  --dart-define=KAKAO_NATIVE_APP_KEY_STAGE=test-stage-key \
  test/core/navigation/main_tab_page_test.dart \
  --plain-name '실제 앱 외관 설정·OS 변경·재실행용 저장과 탭/달력/route 상태를 보존한다'
```

- [월간 다크](../output/dark_mode_preview_2026-12-08/appearance-calendar-dark.png)
- 선택 날짜 상세: [다크](../output/dark_mode_preview_2026-12-08/appearance-calendar-detail-dark.png) / [라이트](../output/dark_mode_preview_2026-12-08/appearance-calendar-detail-light.png)
- 작성 중 일정(같은 controller·제목 보존): [다크](../output/dark_mode_preview_2026-12-08/appearance-event-form-dark.png) / [라이트](../output/dark_mode_preview_2026-12-08/appearance-event-form-light.png)
- 설정: [다크](../output/dark_mode_preview_2026-12-08/appearance-settings-dark.png) / [라이트](../output/dark_mode_preview_2026-12-08/appearance-settings-light.png)

검증 결과는 WORKLOG의 같은 날짜 구현 항목을 따른다. Android aapt2와 iOS ibtool/actool로 네이티브 리소스 컴파일을 검증했다. 실제 OS 키보드·시스템 바·런치 화면과 스크린리더의 기기별 인수 및 운영 서버/빌드 배포는 아직 수행하지 않았다. 이 작업에서 API/DB/서버/플랫폼 알람 계약은 변경하지 않았다. 롤백은 게이트 false 또는 이번 UI/테마/리소스/테스트/문서 변경만 원복한다.

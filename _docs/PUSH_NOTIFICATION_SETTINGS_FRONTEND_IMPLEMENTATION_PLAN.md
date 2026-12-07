# 푸시 알림 수신 설정 — Flutter 구현 계획

- 작성일: 2026-12-06
- 상태: **FE 소스 구현 완료 / Stage·운영 인수 전**. 사용자 확정대로 전체 푸시 스위치 하나를 구현했다. 실제 BE develop `c9329f7`의 GET/PUT·OpenAPI 및 로컬 검증 기록을 대조했다. 후속 사용자 요청(ADR-0132)에 따라 PUT 결과를 표시 상태에 반영하지 않는 낙관적 토글로 변경했다. 현재 작업 트리의 FE 활성 플래그 기본 true를 그대로 유지했다(운영/실기기 변경 없음).
- 연계: [서버 구현 요청 및 공통 API 계약](PUSH_NOTIFICATION_SETTINGS_BACKEND_IMPLEMENTATION_PLAN.md), [현행 푸시 가이드](PUSH_NOTIFICATION_GUIDE.md), [출근 알람 시스템 UI 계획](SHIFT_ALARM_SYSTEM_UI_IMPLEMENTATION_PLAN.md), ADR-0018/0127.

## 1. 변경 전 구현 확인

| 파일 | 현행 역할 및 확인 사항 |
| --- | --- |
| `lib/features/auth/presentation/pages/settings_page.dart` | 근무 관리에 iOS 지원 조건의 `_buildAlarmPermissionRow()`. `CupertinoSwitch`의 값은 AlarmKit authorization이며 조작은 `_openAlarmSettings()`로 OS 설정을 연다. 현재 FCM 설정 행 없음. |
| `lib/features/shift_alarm/data/shift_alarm_platform.dart`, `ios/Runner/ShiftAlarmBridge.swift`, `lib/core/platform/platform_capabilities.dart` | 출근 알람은 iOS 전용 bridge/OS 권한. Android에서 숨기는 정책. FCM 설정에 재사용하면 안 됨. |
| `lib/core/push/push_coordinator.dart` | 로그인 시 `requestPermissionAndSync()`, iOS APNs 준비/FCM token, 기기 PUT. token refresh 즉시 동기화, resume 시 5분 debounce. foreground local banner, pending 탭, 중복 제거. 별도 계정 설정 없음. |
| `lib/core/push/device_remote_datasource.dart`, `installation_id_service.dart` | OS 권한 bool·token·설치 UUID·버전만 기기 API로 동기화. UUID는 로그아웃 후에도 유지. |
| `lib/main.dart`, `lib/core/push/push_providers.dart` | AuthWrapper lifecycle/AlarmKit 최초 프롬프트와 푸시 시작 순서, Riverpod 전역 coordinator 및 알림 이동/미읽음 갱신 연결. |
| `lib/core/network/api_client.dart` | 인증 Dio, JWT 갱신·401 재시도, 민감값 없는 path/status 로깅. |

기존 Android 12 Galaxy A31 조사(WORKLOG 2026-12-03/06)에서도 OS 알림 차단과 서버 등록의 차이를 확인했다. Android 13+ `denied`가 최초 미결정인지 거절인지 SDK 상태만으로 구별 불가다. 앱은 OS 권한을 임의로 켜거나 끄지 못하므로 OS 권한은 내부적으로 확인한다. 사용자가 보는 설정은 서버 선호를 제어하는 스위치 하나로 제한한다.

플랫폼 근거: [Firebase Flutter 수신 권한](https://firebase.google.com/docs/cloud-messaging/flutter/receive-messages).

## 2. 확정 화면/동작 — 전체 푸시 단일 스위치

기존 설정의 근무 관리와 지원 사이에 iOS/Android 공통 `알림` 섹션을 추가하고 행은 **전체 푸시 알림** 스위치 하나만 둔다. 별도 OS 권한 행, 유형별/기기별 설정, 하위 설정 화면은 만들지 않는다. 기존 출근 알람 권한/예약 메뉴 위치와 iOS 지원 제한은 그대로다. 신규 route 없음(인증·프로필 완료 SettingsPage에서 제공).

```text
근무 관리
  근무 패턴 설정                         >
  출근 알람 권한                      [ON]   iOS 지원 시 기존 그대로
  예약된 알람                            >

알림
  전체 푸시 알림                      [ON]   ← 계정 서버 설정 PUT

지원
  ... 기존 항목 유지
```

- 스위치 라벨 고정: **전체 푸시 알림**. ON이면 모든 서버 푸시 유형에 대해 기존 전달 조건을 허용하고 OFF이면 해당 ShiftMate 계정의 모든 기기에 발송하지 않는다. 친구/그룹 등 종류 선택 없음. 앱의 알림 목록·미읽음 및 기존 출근 알람은 유지한다.
- 유일한 토글은 서버 GET `push_enabled`로 초기화하며 조작할 때는 로컬 값을 즉시 낙관적으로 갱신한다. 토글은 OS 권한을 직접 변경하거나 기기 PUT으로 선호값을 변경하지 않는다. OFF 시 시스템 권한 요청/설정 이동 없음.
- ON인데 OS 권한이 미허용인 경우, OS가 지원하는 최초 권한 요청 또는 필요한 경우에만 같은 스위치 아래 `휴대폰 설정에서 ShiftMate 알림을 허용해주세요.` 한 줄 안내를 표시한다. 별도 시스템 설정 행/버튼/스위치를 만들거나 시스템 설정 화면을 자동으로 열지 않는다. 사용자가 직접 OS 설정에서 변경 후 복귀하면 내부 실측값을 동기화한다. ON은 서버 수신 의사이며 OS나 FCM의 실제 전달 성공을 보장하지 않는다.
- Android 13+ 미결정/거절 구분의 한계를 감안해 최초 권한 요청 여부를 확인하여 반복 프롬프트를 피한다. OS 채널/소리/Focus 등은 이번 설정의 세분화 대상이 아니며 신규 OS 채널 진단 UI, native bridge, 패키지를 추가하지 않는다.

| 서버 설정 | 현재 기기 OS 권한(내부) | 화면/결과 |
| --- | --- | --- |
| ON | 허용/provisional | ON. 기존 target/최신 활성 기기 선택 조건을 만족하면 푸시 가능. |
| ON | 거부/미결정 | ON 유지. 최초 요청 가능 시 OS 권한 요청, 필요한 경우에만 간단한 허용 안내. 다른 활성 기기는 수신 가능. |
| OFF | 모든 상태 | OFF. 모든 계정 푸시 서버 차단, OS 권한은 유지. 권한 안내 숨김. |
| 최초 조회 중/알 수 없음 | 모든 상태 | 조회 진행 또는 재시도. PUT 중에는 로컬 토글을 즉시 표시하고 조작 가능. |

화면 상태/UX:

- 진입 시 GET. 탭하는 즉시 스위치를 바꾸고 PUT을 백그라운드에 등록한다. PUT 응답 본문/성공·실패는 UI에 반영하지 않는다. 저장 spinner/`저장 중`·스위치 잠금·완료/실패 안내 없음. 연속 ON/OFF 가능. 조회 오류에서만 재시도 제공.
- PUT 오류/timeout도 현재 로컬 값 유지, 자동 원복·저장 결과 확인 GET 없음. 실제 저장과 표시가 일시 불일치할 수 있다. 전송 실패는 debug 로그만 기록한다. 영속 offline queue 또는 자동 재전송 없음(기존 동일 계정 401 refresh 유지).
- 앱 resume/설정 재진입 때 정상 GET으로 서버 원본 반영. 쓰기 대기 중이면 해당 조회는 생략하며 탭 이전에 시작된 GET 응답은 무시한다. 탭한 로컬 값을 즉시 전역 coordinator에 공유한다. 기기 OS 상태는 resume 및 권한 요청 결과에 내부적으로 즉시 반영(기존 5분 debounce가 권한 변경을 막지 않게 함).
- 기존 `SettingsPage._buildSettingsSection/_buildSettingsRow`, `AppTheme`, CupertinoSwitch, 안정적인 label/최소 터치 48dp/44pt 이상·글자 확대/작은 화면 줄바꿈·스크린리더 on/off/진행 상태를 활용. 설정 행/지원 기능/프로필 순서 및 route 변경 최소화. UI/UX Pro Max의 loading feedback 지침에 맞춰 입력·레이아웃을 유지한다.

## 3. 데이터/상태/lifecycle 설계

### FE 상태와 API

- `GET/PUT /users/me/push-preferences` (API base `/api/v1` 포함은 기존 Dio가 담당), 요청/응답·실패 계약은 [서버 문서](PUSH_NOTIFICATION_SETTINGS_BACKEND_IMPLEMENTATION_PLAN.md#4-신규-api-계약-제안) 정본. GET의 `push_enabled`/`updated_at` 실제 boolean/ISO timestamp/null을 검증한다. PUT은 boolean만 보내고 응답 본문은 파싱하지 않는다.
- 기존 `DeviceRemoteDataSource`에 선호를 섞지 않는다. `core/push`에 별도 계정 preference domain/remote datasource/controller/provider를 둔다. 서버 상태는 계정/환경별 Riverpod domain state(server GET 또는 local intent + loading/error/unsupported), UI state(행 활성, 설명, 다이얼로그)는 SettingsPage 소유.
- 앱 내 단일 coordinator와 화면 모두 같은 계정 세션 상태를 참조. `authProvider`를 기준으로 로그인/계정 교체/로그아웃 시 account identity+generation 및 cancel token으로 오래된 요청/응답을 무효화. Dio의 자동 갱신·재시도를 이용하되 이전 계정의 쓰기가 새 계정 JWT로 재전송되지 않도록 요청 dispatch/refresh retry의 세션 검증을 포함한다. 단순 응답 무시만으로는 다른 계정 쓰기 방지 불가. 화면 종료가 전역의 정상 변경을 취소하지 않도록 controller 수명과 UI 수명을 분리하고 로그아웃 시 네트워크/state 정리.
- 한 계정에서 서로 다른 변경은 백그라운드 FIFO로 직렬화하고 동일값 입력만 생략한다. 전송 완료/실패는 다음 요청 전송을 위한 내부 신호일 뿐이다. 늦게 반환한 GET이 낙관적 탭 값을 덮지 않도록 revision/generation으로 순서를 관리한다(서버 내부 `disable_revision`과 별개). timeout 이후 서버 지연 commit은 best-effort 한계이므로 실제 반영은 다음 정상 조회로 확인한다. GET/PUT 모두 실패해도 로그인, 캘린더, 알림 목록에 영향 없음. 개인 설정을 SharedPreferences의 설치 전역 bool로 원본화하지 않는다.
- `PUSH_PREFERENCES_UI_ENABLED` compile-time define으로 계정 설정 UI/lifecycle을 제어한다(초기 구현 false, 현재 작업 트리 기본 true, 명시 false로 비활성화). 서버 계약 정상 지원이 Stage에서 확인된 이후 활성화. 서버 미배포/404·405 시 계정 스위치를 비활성/미지원으로 표시하고 원래 기기 등록은 지속. 네트워크 장애와 미지원 구분. 별도 OS 설정 행은 제공하지 않는다. 앱의 최소 API 호환 번호나 배포 버전 정책 인위 변경 없음.

### PushCoordinator

```text
AuthWrapper(인증/계정 세션)
  ├─ 서버 계정 선호 GET/상태 (best effort, UI와 공유)
  └─ PushCoordinator
       ├─ OS 권한 관측 → APNs 준비 → FCM token → PUT /devices/current
       ├─ ON/OFF 변경 → 서버 선호 PUT (기기 PUT와 독립)
       ├─ resume → OS 권한 즉시 조회, 변경/설정 복귀 때 force 기기 sync
       ├─ token refresh → 기기 sync (OS 실측값 유지)
       └─ foreground → 미읽음 갱신, 로컬 OFF이면 local banner만 억제
```

- 기존 자동 permission prompt는 현재 로컬 ON(서버 GET/낙관적 탭)에서 유지하고, OFF면 요구하지 않는다. 미조회/장애 시 선호 UI 활성 빌드는 자동 프롬프트 보류 후 선호 확인 또는 사용자가 단일 스위치를 ON으로 바꿀 때 최초 권한 요청 가능 여부를 점검한다. 이미 처리한 거부 권한은 반복 요청하지 않는다. 기존 빌드/feature 비활성/미지원 서버는 이전 lifecycle 유지. 선호 조회 때문에 인증 완료나 local listener 등록이 막히지 않게 분리한다. 기존 AlarmKit 선행 권한 프롬프트 순서 보존.
- OFF라도 FCM token을 삭제하지 않고 `push_permission_enabled`/`is_active`에 false를 덮어쓰지 않는다. `PUT /devices/current`는 실제 기기 권한, target, 버전만 유지. ON으로 조작했을 때 OS 권한 허용 상태라면 best-effort 동기화 강제 실행, APNs/token 준비 실패는 기존 best-effort 재시도/필요 시 같은 행의 간단한 안내로 처리한다. 서버 설정 저장을 취소하거나 성공을 실제 기기 도달 보장으로 표시하지 않는다.
- 현재 resume의 5분 제한은 변경 없는 일반 기기 동기화에만 유지. 매 resume에서 OS 권한 즉시 조회; 권한 변화/ON 시 force sync. Firebase 초기화 실패 시 서버 선호 자체는 조회/수정 가능하며 OFF/ON의 표시값은 OS 실측값으로 덮지 않는다. OS 설정을 여는 신규 채널은 추가하지 않는다.
- 기기 동기화 요청/토큰 이벤트는 single-flight + 최신 입력 재실행 및 계정 generation을 검토해 이전 요청이 새 권한 상태를 덮지 않도록 한다. 권한 허용 및 token 발급 지연은 기존 best-effort 원칙 아래 안전 재시도.
- 표시값 OFF에서는 `_handleForegroundMessage`의 local banner만 억제(미읽음 fetch/dedupe와 기존 탭 목적지 유지). 이미 FCM에 제출된 background/종료 메시지는 OS에서 나중에 표시될 수 있는 한계 안내. 계정 선호를 확인 못한 상태는 ON으로 표시하지 않으며 최종 발송 차단은 서버가 권위 있게 수행. 이전 알림 탭의 이동을 막거나 `notifications`를 삭제하지 않는다.

### OS 권한 내부 처리

- 기존 `firebase_messaging`의 `getNotificationSettings()`/`requestPermission()`을 재사용한다. 이전 요청 이력이 없는 iOS 미결정 및 Android 13+ 요청 가능 상태의 최초 허용 요청, 거부 시 필요 안내, resume 실측값 동기화만 포함한다. 별도 권한 토글·설정 진입 화면 없이 유지한다.
- Android 12 이하에서 앱 알림의 허용 여부는 기존 SDK 조회로 확인한다. Android 채널별 설정 및 iOS 소리/배너별 제어는 개발 범위 밖이다. 기존 네이티브 코드/FCM 채널 및 AlarmKit은 변경하지 않는다.

## 4. FE 작업 항목 및 구현 파일

| 순서 | 구현 파일/작업 | 의존성·사용 예 |
| --- | --- | --- |
| FE-01 | `lib/core/constants/api_constants.dart`, `lib/core/push/push_preferences.dart`, `push_preference_remote_datasource.dart` | strict GET DTO/domain 변환, 인증 Dio `GET/PUT`에 기존 api base 사용. GET 응답 파싱 및 typed 실패 분리, PUT 응답 미파싱. |
| FE-02 | `lib/core/push/push_preference_controller.dart`, `push_providers.dart`, `lib/main.dart` 및 요청 세션 검증 범위 | Riverpod account session 상태, 조회/저장/오류·재시도·dispose, app resume 및 AuthWrapper 연동. API adapter를 override하여 모의 검증. |
| FE-03 | `lib/core/push/push_coordinator.dart` | 기존 SDK 기반 OS 조회/최초 권한 요청, 즉시 sync 및 foreground gate. 기기 API/기존 dedupe 원형 유지. 신규 native bridge 없음. |
| FE-04 | `lib/features/auth/presentation/pages/settings_page.dart` | 기존 카드/스위치·행 helper를 재사용해 단일 `전체 푸시 알림` 행. 해당 controller watch + notifier 호출. 낙관적 스위치, 조회 실패 재시도 및 필요한 경우에만 짧은 권한 안내. 로그인/프로필 완료 검증. |
| FE-05 | `test/core/push/` 신규 DTO/controller 테스트, 기존 `push_coordinator_test.dart`, `test/features/auth/presentation/pages/settings_page_test.dart`, 관련 인증/시작 테스트 | GET/PUT mock, 세션 전환/지연 응답/에러, OS 및 lifecycle 경합, 설정 화면/접근성 회귀. 공통 Flutter 동작 및 양 flavor/기기 검증. |
| FE-06 | FE `_docs/{PROJECT_CONTEXT,DECISIONS,WORKLOG,PUSH_NOTIFICATION_GUIDE}.md` 및 본 계획 | 실제 적용 파일/역할·의존성·사용 예, BE 확정 계약·테스트 결과·설정과 배포/롤백 갱신. |

## 5. 테스트와 실기기 인수

| 케이스 | 기대 결과 |
| --- | --- |
| 서버 ON/OFF GET / PUT | 단일 전체 푸시 스위치. PUT 응답 지연/실패/모순·빈 본문에도 즉시 변경·원복 없음. 실제 저장 정상 시 전 계정 기기 적용. 정상 재진입/복귀 GET으로 서버 원본 반영. |
| 반복·빠른 탭, 늦은 GET, 화면 pop/resume | 탭 즉시 적용·잠금 없음, 동일값 중복 PUT 없음/서버 전송 순서 FIFO/이전 GET 무시/화면 안전. |
| 다른 계정 로그인 및 토큰 갱신 경합 | 타 사용자 설정 읽기/쓰기/늦은 UI 반영 없음. 이전 계정 OFF를 새 계정에 적용하지 않음. |
| iOS 허용/거부/provisional/초기 미결정 | 서버 토글과 독립, 필요한 최초 요청/허용 안내, OS 설정 수동 변경 후 5분 이내 복귀 즉시 내부 동기화. |
| Android API 24~25 / 26~32 / 33+ direct/store | SDK 권한 조회/최초 runtime prompt, 거부 시 반복 prompt 없음, 설정 복귀. 기존 APK installer 및 FCM 채널 유지. |
| OFF 상태에서 friend/group 이벤트 (foreground/background/종료) | worker provider 호출 0; 앱에서 알림 원본/미읽음/친구 수락·그룹 초대 조작 가능. 기존 출근 알람·Firebase Phone Auth 정상. |
| 두 기기 iPhone+Android, 기존 배포 앱 포함 | 하나에서 OFF하면 다른 기기 대상도 전송 없음; 재로그인·앱 재시작·token refresh 뒤 OFF 유지. ON 후 새 알림만 기존 최신 활성 한 대에 전송. |
| 이미 FCM에 제출된 메시지 후 OFF | 이미 제출된 메시지 표시 가능성을 확인·구분. 새/미전송 job 재발송 없음. 기존 푸시 탭 알림 목록 연결 유지. |
| 미배포 API/FB init 실패/오프라인 | 기능을 성공으로 위장하지 않음. 인증·기존 캘린더·인앱 알림 정상. OS 권한 행은 없음. |
| 접근성/레이아웃 | 작은 화면 320~375 폭 및 글자 200%, 48dp/44pt 이상 터치, 상태·레이블 읽기, 다크/현재 테마 대비·가로 overflow 0. |

실행 계획: 변경 Dart `dart format`/`flutter analyze`, `flutter test test/core/push test/features/auth/presentation/pages/settings_page_test.dart`, 관련 auth/notification/nav/shift alarm/account switch 테스트 및 전체 suite. iOS 최소 15 경로/26 AlarmKit 공존·Android API24+/실기기 Samsung 포함 direct/store build/실기기 권한 및 실제 Stage push/알림 목록/앱 복귀/로그인 인수. 기존 push 단위 테스트는 envelope/dedupe 위주이므로 lifecycle/설정 API 모의를 확장해야 한다. 실제 자동 테스트 결과는 아래 구현 결과 및 WORKLOG 참조. 실기기 조작/Stage·운영 FCM 인수는 수행하지 않았다.

## 6. 구현 순서 및 롤백

1. **BE-01~06 우선 선배포**: 서버 develop `c9329f7`의 로컬 소스/격리 테스트 완료를 확인한 뒤 FE 소스를 구현했다. Stage migration/API+worker 계약 확인(기존 앱 포함), 기존 6종·구버전 기기 sync와 계정 OFF/다기기 검증 후 UI를 활성화한다.
2. FE API/상태/기존 SDK 권한 연동 → 단일 스위치 화면 → 자동/실기기 QA. 앱 출시는 기존 iOS/Android 버전·서명 및 Android 실제 versionCode 증가 정책에 따름. 운영 API/worker 선배포 및 구 worker 제거를 확인하고 앱 출시. 단순 추가 API이므로 강제 업데이트 불필요.
3. 롤백은 신규 설정 UI 플래그 비활성/이전 FE binary로 돌아가는 방식. 서버의 저장된 OFF와 gate/worker 정책은 유지해야 구버전 앱도 동일한 의사를 존중할 수 있다. 서버 자체 롤백 조건은 서버 문서 참조. OS 시스템 설정·기기 등록·출근 알람·기존 인앱 알림 삭제 없음.

**완료 판단:** 낙관적 전체 푸시 알림 스위치 하나로 즉시 계정 ON/OFF 변경 요청을 전송하고, 별도 권한/유형/기기별 설정을 만들지 않으며, 기존 알림 목록·출근 알람·친구/그룹 기능 손상 없이 두 플랫폼/다기기/구버전에서 인수한다.


## 7. 2026-12-06 실제 구현 결과 및 사용 예

- **화면:** SettingsPage는 인증/프로필 완료 + `pushPreferencesEnabledProvider=true`인 경우에만 기존 근무 관리와 지원 사이 단일 `전체 푸시 알림` 행을 렌더한다. `push-preference-switch`, `push-preference-retry` key로 모의 테스트. 기존 카드/heading/색상/CupertinoSwitch, 신규 조작 최소 48dp; ON의 권한 미허용 안내는 한 행의 설명으로만 노출. 큰 글자 조회 실패/재시도도 같은 행에서 처리한다. PUT 실패 표시/원복 없음.
- **DTO 및 API:** 신규 `lib/core/push/push_preferences.dart`(bool/서버 UTC `Date.toISOString()` 또는 null → domain state/phase), `push_preference_remote_datasource.dart`(Dio `getPreference(scope)`/`setPreference(scope, bool)` + 404/405/결정적 오류/불확실 분류), `push_preference_controller.dart`(계정 StateNotifier; `refresh()`/`setEnabled(value)` 즉시 상태 갱신, FIFO background PUT, stale GET revision 보호, 저장 실패는 UI 미반영). `lib/core/constants/api_constants.dart` endpoint, `app_constants.dart` flag 추가.
- **세션 보호:** `lib/core/network/account_request_scope.dart` 신규 Dio scope/cancel 및 저장 JWT payload의 `user_id` 일치 검사(서버 검증 대체 아님). `api_client.dart`의 인증 interceptor는 scope opt-in일 때만 attach/refresh/retry에서 같은 계정 확인하며 취소된/다른 계정 요청에 신규 credential을 사용하거나 scoped 실패 때문에 토큰을 삭제하지 않는다. 기존 비-scoped API의 refresh 및 일반 오류 처리는 유지. `push_providers.dart`는 인증/프로필 완료 principal별 controller 생성·dispose하며 `main.dart` AuthWrapper는 최초 완료/계정 변경/복귀 GET 및 push session start/stop을 연결한다.
- **기기 lifecycle:** `push_coordinator.dart`의 session scope, `device_remote_datasource.dart`의 optional scope로 지연된 PUT/FCM token update를 취소한다. 설치 `SharedPreferences` key `push_permission_requested`는 실제 OS 최초 요청 이력이며 계정 boolean 저장소가 아니다. 권한 변경 시 5분 debounce를 우회하고 sync 중 후속 요청을 최신 실측 순서로 처리. OFF의 foreground local banner만 억제. SDK 초기화 실패해도 서버 선호 API 독립 동작. 기존 native/채널/AlarmKit/토큰 데이터 필드 변동 없음.
- **테스트:** 신규 `test/core/push/push_preferences_test.dart`는 mock Dio/storage와 strict response, 즉시 토글/연속 FIFO·이전 GET 무시/timeout·503의 원복 없음/404 조회 오류/계정 취소/정상 401 refresh/계정 변경 중 refresh 응답을 검증한다. `test/core/push/push_lifecycle_test.dart`는 fake Firebase/로컬 알림/PackageInfo·설치 ID를 이용해 OFF token/권한 보존 및 배너 억제, 최초 권한, resume debounce 우회, sync 및 logout race를 검증한다. 기존 `settings_page_test.dart`와 `main_tab_page_test.dart`에 단일 UI/오류·320dp/text2/계정 교체 및 실제 AuthWrapper 초기 조회·프로필 완료·resume 회귀를 추가했다. Flutter 전체 테스트 및 정적 분석 결과는 WORKLOG에 기록한다.
- **실행 예:** 운영 반영 전에 서버의 migration/API/worker 준비를 확인한다. iOS: `flutter run --dart-define-from-file=.env --dart-define=PUSH_PREFERENCES_UI_ENABLED=true -d <iOS-device-id>`. Android: `flutter run --flavor direct --dart-define-from-file=.env --dart-define=PUSH_PREFERENCES_UI_ENABLED=true -d <Android-device-id>`. 로컬 API는 기존 `--dart-define=USE_LOCAL_API=true` 병용. 현재 소스 기본 true이며 미인수/긴급 rollback 빌드에서는 명시 `--dart-define=PUSH_PREFERENCES_UI_ENABLED=false`로 미노출. 기존 API 호환 번호/배포 번호는 그대로다.
- **롤백:** 앱 UI 플래그 false 또는 이번 FE 변경만 원복한다. 서버 OFF 선택은 DB/worker gate에서 유지한다. 실제 FCM/APNs, OS 설정/알림 권한, DB 및 배포를 변경하거나 새 앱 빌드를 설치하지 않았다.


## 8. 2026-12-06 후속 UX 변경 — 낙관적 적용

`PushPreferenceController.setEnabled`는 호출 즉시 `ready` 상태의 선택값을 새로 만들고(서버 시각 미확정은 null) 백그라운드 FIFO로 PUT을 전송한다. `PushPreferenceRemoteDataSource.setPreference` 반환 타입은 `Future<void>`이며 응답 본문을 사용하지 않는다. 전송 완료/실패가 UI를 잠그거나 원복시키지 않으며 저장 결과용 GET도 실행하지 않는다. GET은 정상 진입/복귀 흐름에만 사용하고 쓰기가 대기 중이면 생략, 이전 탭 revision의 응답은 폐기한다. 사용자는 실패가 발생해도 현재 화면에서 변경한 값을 보며 실제 서버 상태는 다음 정상 조회에서 반영될 수 있다. 로그아웃·계정 변경 시 미전송 queue 취소와 기존 JWT 보호는 보존한다. 서버 계약/기능 플래그/OS 및 인앱 알림 동작은 변경하지 않았다. 검증 및 롤백은 WORKLOG/ADR-0132를 참조한다.

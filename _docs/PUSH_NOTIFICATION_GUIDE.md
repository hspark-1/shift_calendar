# Flutter FCM 푸시 알림 가이드

> 2026-12-06 전체 푸시 계정 설정 FE 구현 완료: [FE 구현·인수 계획](PUSH_NOTIFICATION_SETTINGS_FRONTEND_IMPLEMENTATION_PLAN.md), [서버 요청 및 공통 계약](PUSH_NOTIFICATION_SETTINGS_BACKEND_IMPLEMENTATION_PLAN.md). BE develop `c9329f7`의 GET/PUT 계약을 반영했다. `push_permission_enabled`는 기기 OS 권한이고 `push_enabled`는 계정 전체 수신 선호다. 두 상태를 내부에서 분리하며 `전체 푸시 알림` 스위치 하나만 제공한다. 별도 OS/유형/기기별 설정·native bridge 없음. `PUSH_PREFERENCES_UI_ENABLED` 현재 기본 true(기존 작업 트리 값 유지), 명시 false로 비노출 가능하며 서버 선배포 인수 필요. 운영 적용 또는 실기기 FCM 전달을 주장하지 않는다.

> 2026-11-21 Phone Auth 준비: 기존 FCM 설정을 보존하면서 추가로 필요한 Firebase/플랫폼/서버 운영 설정은 [FIREBASE_PHONE_AUTH_CONSOLE_SETUP.md](FIREBASE_PHONE_AUTH_CONSOLE_SETUP.md)를 따른다. 푸시 구성 존재만으로 Phone Auth 콘솔/앱 확인 준비 완료를 의미하지 않는다. 이번 추가는 문서 연결이며 푸시 코드·콘솔 설정은 변경하지 않았다.

## 1. 지원 범위와 의존성

- iOS 15 이상
- Android API 24 이상
- Flutter 3.38.5 / Dart 3.10.4
- `firebase_core 4.12.1`
- `firebase_messaging 16.4.3`
- `flutter_local_notifications 22.2.0`
- `package_info_plus 10.2.1`
- `uuid 4.5.2`
- 설치 UUID 보관용 `flutter_secure_storage 10.3.1`

버전은 `pubspec.yaml`에 정확히 고정합니다.

## 2. Firebase 환경 분리

Debug 빌드는 Stage Firebase와 Stage API를, Profile/Release는 Production Firebase와 Production API를 사용합니다. application ID와 bundle ID는 모두 `com.hspark.shiftmate`로 유지하므로 두 환경 앱을 같은 기기에 동시에 설치하는 것은 지원하지 않습니다.

`FirebaseEnvironmentOptions`는 빌드 모드와 아래 `--dart-define`을 조합해 명시적 `FirebaseOptions`를 만듭니다.

```text
FIREBASE_STAGE_PROJECT_ID
FIREBASE_STAGE_MESSAGING_SENDER_ID
FIREBASE_STAGE_ANDROID_API_KEY
FIREBASE_STAGE_ANDROID_APP_ID
FIREBASE_STAGE_IOS_API_KEY
FIREBASE_STAGE_IOS_APP_ID
FIREBASE_STAGE_STORAGE_BUCKET

FIREBASE_PROD_PROJECT_ID
FIREBASE_PROD_MESSAGING_SENDER_ID
FIREBASE_PROD_ANDROID_API_KEY
FIREBASE_PROD_ANDROID_APP_ID
FIREBASE_PROD_IOS_API_KEY
FIREBASE_PROD_IOS_APP_ID
FIREBASE_PROD_STORAGE_BUCKET
```

실제 값은 Firebase Console에서 각 환경 앱을 등록한 후 로컬/CI secret으로 주입합니다. 저장소에는 임의 project ID, API key, `google-services.json`, `GoogleService-Info.plist`, APNs key를 커밋하지 않습니다. 현재 구현은 명시적 `FirebaseOptions`로 native default app을 초기화하므로 설정이 없으면 앱은 정상 실행하되 push 기능만 비활성화합니다.

Production Firebase의 표시 이름은 `shift-mate`지만 실제 Google Cloud/Firebase Project ID는
`shift-mate-b9e32`입니다. `FIREBASE_PROD_PROJECT_ID`에는 표시 이름이 아니라 서비스 계정 이메일과
Firebase 일반 설정에 표시되는 실제 Project ID를 사용합니다. API key가 속한 project와 이 값이
다르면 token 발급이 실패합니다. `FIREBASE_PROD_STORAGE_BUCKET`은 FCM에 필요하지 않으므로
Firebase Storage를 사용하지 않는 현재는 빈 값으로 둡니다. 추후 사용할 때 Firebase Console의
Storage에서 확인한 bucket 값만 주입합니다. 로컬 `.env`와 CI/App Store 빌드 secret을 함께
동기화해야 합니다.

## 3. 앱 흐름

```text
main
  → Firebase 환경 설정이 있으면 initialize + background handler 등록
  → AuthWrapper
     → 로그인 완료: PushCoordinator.startAuthenticated()
        → OS 알림 권한 요청
        → iOS APNs token 준비 확인
        → FCM token + 설치 UUID + 앱 버전 PUT /devices/current
        → onTokenRefresh / onMessage / onMessageOpenedApp 구독
     → foreground 복귀: 5분 debounce 기기 동기화
     → 로그아웃: 구독·pending route·중복 ID 상태 해제
```

기기 동기화 실패는 로그인 성공을 되돌리지 않습니다.

### 3.1 전체 푸시 계정 설정 (FE 구현)

- `GET/PUT /api/v1/users/me/push-preferences`는 인증 완료 계정의 `push_enabled` 및 `updated_at`(UTC timestamp/null)을 반환한다. 수정 body는 `{ "push_enabled": false }` 또는 true 하나다. 가입 완료/설정 진입/복귀 시 정상 GET. ADR-0132에 따라 탭하면 화면 값 즉시 갱신, PUT 응답/실패는 UI에 반영하지 않는다. 저장 로딩/잠금/원복/결과용 GET 없음. 별도 GET 404/405 미지원 또는 조회 오류만 재시도. 쓰기 대기 중 GET 생략 및 이전 GET 무효화. 다음 정상 조회에서 실제 서버값이 반영될 수 있다.
- `PushPreferenceController`는 계정 단위 Riverpod state와 백그라운드 FIFO 전송을 관리한다. `AccountRequestScope` cancel/저장 JWT `user_id` 검사를 포함하며 화면 pop에도 저장을 완료할 수 있으나 계정 변경에서는 늦은 응답·다른 계정 JWT 재시도를 차단한다.
- `PushCoordinator`는 신규 조회와 독립적으로 listener/device sync를 유지한다. 로컬 OFF/최초 미확인에는 자동 OS prompt 없음; GET 또는 낙관적 탭의 ON이면 최초 요청 가능 여부 확인/강제 기기 sync. Android 13+ 거부/미결정 구분 한계 때문에 설치에 `push_permission_requested` 이력만 저장한다. FCM 설정이 없는 개발 환경도 계정 API는 독립 동작한다.
- 기존 기기 PUT은 실측 권한과 FCM token만 보낸다. resume 시 권한을 확인하여 5분 안에 바뀌었어도 동기화하고 여러 sync의 늦은 값이 권한을 덮지 않도록 직렬화/계정 취소한다. foreground OFF는 local banner만 차단, 미읽음 fetch/알림 탭 유지. background/종료 발송은 서버 gate로 차단하며 이미 제출된 메시지는 회수 불가.
- 전체 푸시 기능 노출은 `--dart-define=PUSH_PREFERENCES_UI_ENABLED=true`를 사용한다(현재 기본 true, false로 비활성화 가능). [README 실행 예](../README.md#전체-푸시-알림-설정-qa). 실제 BE 배포/인수 전 운영 빌드 활성화 금지.

### 미읽음 배지와 문의 답변

- 가입 완료 계정이 앱으로 복귀하면 `AuthWrapper`가 `GET /api/v1/notifications/unread-count`를 조회한다. 전체 푸시 OFF 상태에서도 돌아왔을 때 알림 배지에 답변을 반영한다. 목록 조회가 성공하거나 더 최신 개수 조회를 시작한 뒤에는 이전 미읽음 응답을 적용하지 않는다.
- `SUPPORT_REPLY`는 서버의 제목과 본문을 일반 알림 카드에 표시한다. 푸시를 누르거나 알림 탭을 열면 기존 목록을 조회한다. 답변은 **문의 게시판 → 내 문의**에서 확인한다. [서버 작업 결과](../../shift_calendar_server/_docs/SUPPORT_REPLY_NOTIFICATION_IMPLEMENTATION_REPORT.md)
- 실기기 인수는 Stage에서 전체 푸시 OFF 계정으로 앱을 백그라운드에 둔 동안 공식 답변을 등록한 뒤, 앱 복귀 시 새 배지와 알림 카드가 표시되는지 확인한다. ON 계정은 실제 푸시 문구와 탭 이동도 확인한다.

## 4. 설치 UUID와 기기 API

`InstallationIdService`는 RFC 4122 UUID를 secure storage에 생성·보관합니다. 손상된 값은 새 UUID로 교체하며 로그아웃 뒤에도 유지합니다.

```http
PUT /api/v1/devices/current
Authorization: Bearer <access_token>
```

```json
{
  "installation_id": "<uuid>",
  "platform": "ANDROID | IOS",
  "provider_target": "<FCM token> | null",
  "push_permission_enabled": true,
  "app_version": "1.0.0+1"
}
```

권한 거부는 `provider_target=null, push_permission_enabled=false`, OS 권한 허용 상태에서 token 미발급은 `provider_target=null, push_permission_enabled=true`로 동기화합니다. 두 경우 모두 서버는 비활성 기기로 취급합니다. 계정 OFF 자체는 기기 권한/token에 반영하지 않습니다. 로그아웃은 기존 body에 `installation_id`를 함께 보내며, 설치 UUID 자체는 삭제하지 않습니다.

## 5. 수신과 UI 상태

### Foreground

- Firebase의 OS 자동 foreground 표시를 끔
- schema v1, `destination=NOTIFICATIONS` payload만 수용
- 최근 `notification_id` 50개를 SharedPreferences에 저장해 중복 표시 방지
- 알림 미읽음 count를 새로고침
- `shiftmate_high` high-importance 채널과 기본 sound로 local notification 표시
- local notification 탭은 `NotificationPage`로 이동

### Background/종료

- top-level `firebaseMessagingBackgroundHandler`
- `getInitialMessage()`로 종료 상태 탭 처리
- `onMessageOpenedApp`으로 background 탭 처리
- 세부 도메인 화면으로 직접 가지 않고 항상 `NotificationPage`로 이동

`pendingPushNotificationNavigationProvider` 상태를 사용합니다. 로그아웃 상태나 신규 사용자 프로필 설정 중 탭했다면 인증과 프로필 완료 후 이동합니다. ADR-0038 적용 후 `AuthWrapper`는 인증 화면 분기와 coordinator lifecycle을 유지하고, `MainTabPage`가 pending을 소비해 **알림 탭을 선택**합니다. 별도 NotificationPage를 root에 중복 push하지 않습니다. root에 편집/설정/대화상자가 떠 있으면 보류하고 `rootNavigationObserver`가 복귀를 알린 뒤 이동합니다. 탭 내부 알림 상세가 열려 있으면 알림 목록 루트로 돌아갑니다.

## 6. 네이티브 설정

### iOS

- Podfile, Runner project, RunnerTests deployment target: 15.0
- `Runner.entitlements`: `aps-environment=$(APS_ENVIRONMENT)`
- Debug: development APNs, Profile/Release: production APNs
- `Info.plist` background modes: `remote-notification`, `fetch`
- Firebase Messaging method swizzling은 비활성화하지 않으므로 기본 활성
- Xcode Signing & Capabilities에서 Push Notifications와 Background Modes가 실제 provisioning profile에 포함되어야 함

### Android

- `minSdk=24`. 계획의 API 23은 고정 의존성 `flutter_local_notifications 22.2.0`이 공식적으로 API 24 이상을 요구하므로 적용할 수 없습니다. manifest 강제 override는 사용하지 않습니다.
- `POST_NOTIFICATIONS` 선언, Android 13 이상은 Firebase permission 요청을 통해 런타임 권한 처리
- manifest 기본 채널: `shiftmate_high`
- channel importance high, 기본 sound

## 7. 파일 역할

- `lib/core/push/firebase_environment_options.dart`: 빌드 모드별 Stage/Production 옵션 선택
- `lib/core/push/installation_id_service.dart`: 설치 UUID 영속화
- `lib/core/push/device_remote_datasource.dart`: 인증 기기 API 호출
- `lib/core/push/push_coordinator.dart`: 권한/token/lifecycle/수신/local banner/중복 제거
- `lib/core/push/push_providers.dart`: coordinator와 pending navigation Riverpod 연결
- `lib/main.dart`: Firebase 초기화, background handler, 인증·lifecycle·root navigation 조정
- `lib/core/push/push_preferences.dart`, `push_preference_remote_datasource.dart`, `push_preference_controller.dart`: strict 서버 DTO, 인증 read/write와 failure 분류, 계정별 Riverpod 상태/직렬화/재조회. `ref.read(pushPreferenceControllerProvider.notifier).setEnabled(false)` 사용 예.
- `lib/core/network/account_request_scope.dart`: 계정 scope+cancel 및 JWT 사용자 일치 검사, Dio interceptor opt-in guard. `scope.options`/`scope.cancel_token`을 해당 요청에 전달한다.
- `test/core/push/**`: 설치 UUID/payload/중복 제거, `push_preferences_test.dart`(mock Dio/auth storage/계정/저장 경합), `push_lifecycle_test.dart`(mock FCM/local banner/기기 등록).

## 8. 테스트와 실기기 인수

```bash
flutter pub get
flutter analyze --no-fatal-infos lib/main.dart lib/core/push test/core/push
flutter test test/core/push
```

Stage 실기기에서는 Android/iOS 각각 권한 허용/거부, token refresh, foreground local banner, background/종료 탭, 로그인 대기 route, logout 해제, 최신 활성 기기 전환, 6개 알림 타입을 확인합니다. APNs/FCM 실제 전달은 Firebase 프로젝트·APNs key·service account와 실기기가 필요한 외부 인수 단계입니다.

## 9. 롤백

서버 enqueue/worker를 먼저 끕니다. 앱은 Firebase 설정이 없거나 초기화가 실패하면 push만 비활성화하고 기존 인증·인앱 알림을 유지합니다. 완전 코드 rollback은 `core/push`, Firebase 의존성, `main.dart` 연결과 네이티브 entitlement/channel 설정을 이전 버전으로 되돌립니다.

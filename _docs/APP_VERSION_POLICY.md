# 앱 API 호환 버전과 강제 업데이트

## 2026-12-20 1.4.1(1) / API 호환 4

카카오톡 초대를 포함하는 iOS·Android 직접 배포 앱의 API 호환 번호는 4다. 공용 표시 버전은 1.4.1(1)이며 Android `versionCode`는 12다. 조회 당시 iOS와 Android APK의 운영 최소값은 3이었다. Android APK를 공개한 뒤 최신 메타데이터와 `latest_compatibility_version=4`를 함께 반영한다. 최소 4 적용은 각 채널의 호환 4 파일로 업데이트할 수 있는 시점을 기준으로 한다. [1.4.1 출시 기록](releases/1.4.1.md)

## 2026-12-14 1.4.0(1) / API 호환 3

공용 버전은 1.4.0+1이다. iOS는 1.4.0(1), Android direct는 실제 versionCode 11과 표시용 빌드 1을 사용한다. 직전 공개 Android 1.3.1의 내부 번호는 10이다. 파일 검증은 [1.4.0 빌드 기록](releases/1.4.0.md)을 참조한다.

## 2026-12-08 1.3.1(1) / API 호환3 출시 준비

다크모드 UI 및 가입 복구는 API 계약 변경이 아니므로 호환3 유지. 표시 버전 1.3.1/공용 빌드1, Android direct 실제 versionCode10/표시1, iOS 1.3.1(1)이다. 인접 서버 정본 및 12-07 19:14 KST Stage·운영 배포 기록 기준 iOS 최소3/Store 최소2/direct 최소3·최신호환3 및 APK 1.3.0/내부9/표시1을 유지한다. 새 APK 공개 및 전체 검증 후 direct 최신 메타데이터만 교체하고 최소값을 올리지 않는다. iOS도 동일 호환3이므로 기존 1.3.0을 차단하지 않는다. [1.3.1 출시 기록](releases/1.3.1.md).

## 2026-12-07 1.3.0(1) / API 호환3 출시 준비(당시 기록)

사용자 요청에 따라 앱의 내부 호환 번호를 2→3, 표시 버전을 1.3.0으로 올린다. Android 직접 배포는 실제 versionCode9/표시1, iOS는 빌드1로 준비한다. 서버 최소 호환 번호는 현재 인접 서버 소스 및 12-06 배포 기록의 2를 유지하며, Android APK 공개 URL 전체 검증 및 iOS App Store 제공 확인 뒤 각 해당 채널의 최소3 적용을 인계한다. Android Play Store는 별도 새 앱 배포 전 최소값을 올리지 않는다. 실제 파일 및 서버 후보값은 [1.3.0 출시 기록](releases/1.3.0.md) 참조.

## Android versionCode 관리

**결정일: 2026-12-06 / FE·BE 구현 및 1.2.0(8) APK 공개·정책 배포 완료(서버 배포 기록 기준 20:45 KST).** 기존 빌드7 이하 Android 직접 배포 앱은 표시용 괄호 안 번호와 내부 `versionCode`를 동일하게 사용한다. 빌드8부터 두 값을 별도로 관리하여 표시 버전이 변경되면 표시용 빌드 번호를 1부터 시작할 수 있다. [ADR-0130](DECISIONS.md#adr-0130-android-versioncode와-표시용-빌드-번호를-분리한다).

### 관리하는 값

| 값 | 규칙 | 용도 |
|---|---|---|
| 표시 버전 (`versionName`, 서버 `latest_version`) | `MAJOR.MINOR.PATCH` 형식, 숫자 단위로 비교 | 예: 1.3.0 |
| 표시용 빌드 번호 (`release_build_number`) | 새 표시 버전이면 1부터 시작, 같은 표시 버전을 다시 출시하면 증가 | 예: 1.3.0 (1), 1.3.0 (2) |
| Android 내부 `versionCode` (서버 기존 `latest_build_number`) | 새 APK 출시마다 이전에 발급한 최고 번호보다 큰 정수, 표시 버전 변경 시에도 초기화 금지 | Android OS 설치 및 선택 업데이트 판정 |
| API 호환 번호 (`api_compatibility_version`) | 실제 API 호환 규격이 바뀔 때만 증가 | 강제 업데이트 판정 |

Android OS는 낮은 `versionCode`의 덮어쓰기를 다운그레이드로 거절한다. 따라서 표시 버전을 앞자리부터 비교하는 것만으로는 정상 설치를 보장할 수 없다. [Android 공식 버전 관리 문서](https://developer.android.com/studio/publish/versioning?hl=ko)를 따른다.

출시 버전의 순서는 MAJOR → MINOR → PATCH를 숫자로 비교하고, 세 값이 모두 같을 때만 표시용 빌드 번호를 비교한다. 내부 versionCode는 이 출시 순서에서 항상 증가하도록 발급한다. 예를 들어 1.3.0(1)은 1.2.0(8)보다 최신이지만, 실제 설치를 위해서는 8보다 큰 내부 번호가 필요하다.

| 사용자 표시 | 표시용 빌드 번호 | 실제 Android versionCode | API 호환 번호 (예시) |
|---|---:|---:|---:|
| 1.2.0 (7) — 이전 공개 APK | 7 | 7 | 2 |
| 1.2.0 (8) — 이전 공개 APK | 8 | 8 | 2 |
| 1.3.0 (1) — 12-07 공개 | 1 | 9 | 3 |
| 1.3.1 (1) — 12-08 공개 | 1 | 10 | 3 |
| 1.4.0 (1) — 12-14 로컬 발급 | 1 | 11 | 3 |
| 1.4.1 (1) — 12-20 로컬 발급 | 1 | 12 | 4 |

공개 APK 이력은 1.2.0(7)·[1.2.0(8)](releases/1.2.0.md#android-빌드-8-2026-12-06), 12-07 1.3.0(1)/내부 9, 12-08 1.3.1(1)/내부 10 순서다. 1.4.0(1)/내부 11은 12-14에 로컬 빌드했다. 동일 applicationId의 후속 APK에는 발급·배포 이력을 대조한 뒤 더 높은 번호를 부여한다. [서버 운영 배포 기록](../../shift_calendar_server/_docs/APP_VERSION_POLICY.md)

### 빌드와 배포

1. 릴리스마다 `_docs/releases/`의 해당 출시 기록에 표시 버전, 표시용 빌드 번호, Android 내부 versionCode, API 호환 번호, 배포 채널, 실제 APK 파일명·SHA-256·서명 증빙을 함께 기록한다. 번호를 중복 발급하거나 한번 배포한 번호로 다른 바이너리를 덮어쓰지 않는다.
2. Android 빌드 시 `--build-name`은 표시 버전, **`--build-number`는 내부 versionCode**를 전달한다. `pubspec.yaml`의 표시용 빌드 번호나 iOS 빌드 번호 때문에 Android 내부 번호가 초기화되지 않도록 한다. 예: 이번 1.3.1 발급 번호 10의 실제 명령(재현 기록이며 신규 바이너리에 번호 재사용 금지):

   ```bash
   flutter build apk --release --no-pub --flavor direct --dart-define-from-file=.env --build-name=1.3.1 --build-number=10 --dart-define=ANDROID_RELEASE_BUILD_NUMBER=1
   ```

   `ANDROID_RELEASE_BUILD_NUMBER`는 직접 배포 앱의 **표시 전용** 빌드 번호다. 위 명령으로 빌드하면 실제 versionCode는 10, 앱의 표시 번호는 1이 된다. 새 출시에는 명시적으로 지정한다. 미지정 또는 1~2147483647 범위 밖이면 네이티브에서 읽은 실제 versionCode를 표시하는 fallback을 사용한다. 이 define을 API 호환 번호나 Android 내부 번호를 변경하는 용도로 사용하지 않는다. 기존 iOS 빌드 명령과 Apple 빌드 번호는 독립적으로 관리한다.
3. 최종 서명 APK의 manifest에서 `versionName`/실제 `versionCode`, 패키지 및 서명을 확인하고, 기존 공식 다운로드 경로에 새 파일명으로 공개한 후 외부 전체 GET의 해시·크기·서명 일치를 검증한다.
4. 서버 `src/config/appVersionPolicy.ts`의 direct APK 정책에서 실제 `latest_version`, `latest_build_number`, 표시용 `latest_release_build_number`, `update_url`, 크기·SHA-256·서명 등 메타데이터를 함께 갱신하고 서버를 재배포한다. 위 예시의 정책은 version 1.3.1 / build10 / release build1이며, 반드시 APK 빌드 시 지정한 표시 번호와 일치시킨다. 최신 파일은 업로드 디렉터리를 자동 검색하는 방식이 아니라 검증된 정책으로 지정한다.
5. 단순 버그 수정/신규 기능 출시라면 API 호환 번호와 서버 최소값은 그대로 유지한다. 새 API 규격을 지원하는 앱이 공개되고 설치 가능함을 확인한 뒤에만 최소 호환 번호 인상을 검토한다.

### 기존 업데이트 계약을 보존하는 전환 규칙

- 기존 schema 2의 `latest_build_number`는 **계속 실제 Android versionCode**로 사용한다. 이미 배포된 빌드6/7의 Flutter DTO와 Native 검증기는 이 값으로 증가 여부 및 APK manifest를 비교하므로 표시용 빌드 번호로 의미를 바꾸면 안 된다.
- 기존 파일명/URL 규칙도 유지한다. 예시 1.3.0 (1)의 실제 versionCode가 9이면 URL은 `https://www.shiftmate.co.kr/download/ShiftMate-1.3.0-9-android.apk`다. 괄호 안 표시용 1을 URL에 넣으면 기존 클라이언트가 정책을 거절한다.
- FE/BE 코드에 schema 2의 최신 **표시용** 빌드 번호(선택 필드 `latest_release_build_number`)를 구현했다. APK의 선택 필드는 1~2147483647의 정수나 생략/null, NONE에는 생략/null만 허용한다. 생략/null은 기존 내부 번호 표시로 fallback하며 JSON/cache는 값이 존재할 때 보존한다. 기존 schema 1 응답, 실제 `latest_build_number` 값 및 URL 검증 규칙을 보존한다. 서버 배포 기록상 운영에서 최신8/표시8을 반환한다.
- 신규 앱은 설치된 자신의 표시용 빌드 메타데이터로 현재 버전을 표시하고, 서버의 별도 표시용 값으로 최신 버전을 표시한다. 기존 앱은 새 1.2.0(8)을 실제 7→8로 업데이트할 수 있어야 하며, 이후 1.3.0(1)의 실제 versionCode9도 업데이트할 수 있어야 한다. 이전 UI는 서버의 내부 번호로 표시할 수 있다. 기존 배포 앱을 재빌드하거나 삭제해 강제로 전환하지 않는다.
- 선택 업데이트의 설치 가능 여부는 `서버 latest_build_number > 설치된 versionCode`와 기존 서명·패키지 검증으로 유지한다. 강제 업데이트는 `설치된 API 호환 번호 < 서버 minimum_compatibility_version`만으로 판단한다.

### 출시 인수 체크리스트 (신규 APK 출시 전후)

- [ ] 기존 공개 1.2.0(7)에서 새 1.2.0(8)/실제 versionCode8을 업데이트하고 설치 데이터 유지 확인. 이후 1.3.0(1)/실제 versionCode9에서 표시 번호 1 확인.
- [ ] 1.3.0(1)/실제 versionCode9 → 1.3.1(1)/실제 versionCode10 및 후속 동일 버전 표시2/실제 versionCode11 예시에서 선택 업데이트 가능, 실제 versionCode가 같거나 낮은 APK는 거절.
- [ ] 새 표시용 번호가 없는 기존 서버와 새 필드가 추가된 서버에서 구버전/신버전 앱의 정책 파싱·캐시·URL·실제 APK 검증을 회귀 테스트.
- [ ] 실제 APK의 패키지, 서명, 해시·크기·내부 versionCode를 기존 계약대로 검증하고, iOS 및 Store 경로에 영향이 없음을 확인.
- [ ] 호환 번호 3 유지 시 호환3 앱에 선택 업데이트만 제공하고, 호환 번호를 올리는 별도 출시에서만 강제 업데이트를 확인.
- [ ] 출시 기록 및 WORKLOG 갱신. 문제 발생 시 최소값 완화/NONE 등 기존 정책 롤백을 적용하고, 이미 배포된 사용자에게 낮은 versionCode를 설치시키지 않고 더 큰 번호로 수정 릴리스를 제공한다.

### 구현 파일과 테스트

- `lib/features/app_update/data/android_apk_installer.dart`: 실제 설치 버전은 Native MethodChannel, 표시용 빌드 번호는 `ANDROID_RELEASE_BUILD_NUMBER`로 읽고 `InstalledApkInfo.display_build_number`를 제공한다. Native 설치 검증은 실제 `build_number`를 그대로 사용한다.
- `lib/features/app_update/domain/app_update_policy.dart`: schema 2 선택 필드 파싱·검증·캐시 직렬화 및 `ApkUpdateMetadata.display_build_number` fallback. 내부 버전·URL·서명 비교는 유지한다.
- `lib/features/auth/presentation/pages/settings_page.dart`, `lib/features/app_update/presentation/apk_update_panel.dart`: 두 표시 지점에만 표시용 번호를 적용한다.
- 서버 정책 타입·검증·OpenAPI에서 같은 선택 필드를 사용한다. [서버 정책](../../shift_calendar_server/_docs/APP_VERSION_POLICY.md#android-versioncode와-표시용-번호-분리).
- `test/features/app_update/android_apk_update_test.dart`, `test/features/auth/presentation/pages/settings_page_test.dart`: 7→8/표시1, 레거시 fallback, cache/필수·선택 비교, UI 검증 및 MethodChannel mock. 기존 APK 실제 서명과 설치 수행은 신규 앱 출시 인수에서 추가 확인한다.

FE·BE 코드와 문서를 반영한 후 1.2.0(8) APK에 내부 번호8을 발급했다. FE 빌드 단계에서는 기존 공개7 및 운영 정책을 유지했으며, 후속 서버 작업에서 최신8 정책을 배포했다. iOS 빌드·정책은 그대로 유지했다.

## 2026-12-06 Release 빌드6 호환1 / 빌드7 호환2 QA

- 사용자 확인 iOS App Store 공개 빌드 1.2.0(2)/호환2(로컬 배포 IPA 동일 버전 및 SHA 확인).
- 실제 Android 빌드6은 호환1로 새로 빌드했고, 기존 공개 빌드7은 호환2/원본 유지. 6의 이전 호환2 APK는 별도 `1.2.0-6-compat2` 디렉터리로 보존한다.
- 빌드6 전용 재현: `flutter build apk --release --flavor direct --no-pub --dart-define-from-file=.env --dart-define=ANDROID_DIRECT_QA_BUILD6_COMPATIBILITY_V1=true --build-name=1.2.0 --build-number=6`. 이 플래그는 .env/일반 출시에서 사용하지 않는다.
- `AppConstants.resolveApiCompatibilityVersion()`으로 Android direct Release 여부를 기준으로 QA 플래그가 있으면 1, 기본 Release/Profile2, Debug override 유지. 실제 빌드6 런타임에서 호환1 확인. [ADR-0129](DECISIONS.md#adr-0129-android-직접-배포-구버전-qa의-호환1을-명시적으로-빌드한다).
- 강제 업데이트를 테스트하려면 서버 Android direct APK 채널에 이미 공개된 빌드7과 **최소 호환 번호2**를 반환한다. iOS·legacy 요청 정책은 변동하지 않는다. 조회 당시 운영 direct는 NONE/최소0. [서버 전달값](ANDROID_APK_UPDATE_SERVER_REQUEST.md#10-빌드6-호환1과-빌드7-호환2-강제-업데이트-qa).

## 2026-12-06 Android 로컬 v0 실행 옵션 보완

- Android 실기기는 `ShiftMate (Android direct debug local update test v0)`를 선택해 기존 디버그 세션을 완전 종료 후 실행한다. iOS는 `ShiftMate (iOS debug local update test v0)`를 사용한다. 기존 no-flavor Android 실행은 1.0.0+6의 stale `app-debug.apk`를 설치하여 Play URL을 열었다(기기/로컬 SHA-256 동일). 신규 구성은 direct flavor를 지정하고 기존 실기기 번호6에 맞춘 Debug versionCode6을 사용한다. VS Code 실행 env `ORG_GRADLE_PROJECT_SHIFTMATE_DEBUG_BUILD_NUMBER=6`을 통해 Gradle debug 변형의 versionCode만 덮어쓴다(`flutter run`은 --build-number 미지원). **호환 번호0은 build-number6과 별개다.**
- 로컬 API 현재 주소는 `http://172.30.1.100:3000/api/v1`(Mac en0와 GET200 직접 확인). 필요 시 Debug 로컬 구성에 `--dart-define=LOCAL_API_BASE_URL=http://<Mac-IP>:3000/api/v1`를 지정한다.
- 로컬 서버 `08ace92`의 v2 구현 확인. 조회 결과 일반 Android는 schema1/min2/Play URL, direct 요청은 schema2/NONE/min0. 따라서 현재 올바른 direct 실행은 차단되지 않는다. 강제 업데이트 로컬 검증에는 실제 공개 다운로드가 가능한 현재 기기보다 높은 APK build-number(6보다 높음)·검증 정보와 v2 APK의 양수 최소값이 필요하다. NONE의 최소값만 높이는 잘못된 설정은 사용하지 않는다. 서버 담당자에게 [신규 계약](ANDROID_APK_UPDATE_SERVER_REQUEST.md)을 전달한다.
- Android CLI 재현: `ORG_GRADLE_PROJECT_SHIFTMATE_DEBUG_BUILD_NUMBER=6 flutter run --debug --flavor direct --dart-define-from-file=.env --dart-define=USE_LOCAL_API=true --dart-define=DEBUG_API_COMPATIBILITY_VERSION=0 -d <Android ID>`. 실제 사용자 기기의 설치/운영 정책 변경은 별도 승인 작업이다.

## 2026-12-06 Android 자체 APK 업데이트 (FE 구현, 서버 요청)

- 기존 schema 1 및 스토어 경로를 보존하면서 Android 직접 배포용 schema 2 협상을 FE에 구현했다. 빌드4 수동 설치 → 빌드5 인앱 설치 인수 순서와 FE 작업은 [ANDROID_APK_UPDATE_FRONTEND_IMPLEMENTATION_PLAN.md](ANDROID_APK_UPDATE_FRONTEND_IMPLEMENTATION_PLAN.md), 신규 서버 계약·개발 요청은 [ANDROID_APK_UPDATE_SERVER_REQUEST.md](ANDROID_APK_UPDATE_SERVER_REQUEST.md)를 따른다. 서버의 신규 v2 계약과 운영 정책 활성화는 여전히 별도 작업이다.
- **현재값/설정 정본 보완**: 앱 호환 번호 2, 기존 Android 빌드3 이후 로컬 빌드4 QA용(1.2.0+4) 생성, 2026-12-06 기존 운영 조회 기록은 IOS/ANDROID 최소2다. 서버 실제 소스 `src/config/appVersionPolicy.ts`가 정책 정본이며 환경변수 override는 지원하지 않는다. 아래 초기 env 설정/최소1 등은 과거 구현 이력이다. 최신 설정은 서버 정본과 새 요청서를 우선 확인한다.

- 서버 담당자 전달·회신은 [APP_VERSION_SERVER_HANDOFF.md](APP_VERSION_SERVER_HANDOFF.md)를 사용한다. 이 문서/가이드는 버전 정책 구현·API 계약·전달 패치에 의존하며, 운영 배포 완료를 의미하지 않는다.

## 목적과 버전 구분

2026-11-08 사용자 요청: 서버 배포로 구버전 앱과 호환되지 않을 때 앱 이용을 차단하고 업데이트로 안내한다. 판정 기준은 App Store 출시 여부가 아닌 별도 API 호환 번호다.

| 값 | 현재 값 | 변경 시점 |
|---|---|---|
| `AppConstants.api_compatibility_version` | `4` | 앱이 새로운 서버 호환 규격을 지원하도록 구현했을 때 코드와 함께 증가 |
| 앱 표시 버전 | `1.4.1` | 새 배포 버전 준비 |
| iOS 빌드 번호 | `1` | 1.4.1(1) 로컬 빌드 |
| 서버 최소 호환 번호 | iOS/direct `3`, Android Store `2`(12-07 19:14 배포 기록 및 인접 서버 소스) | 운영자가 해당 호환 번호 이상의 앱만 허용할 때 변경 |

`앱 호환 번호 < 서버 최소 호환 번호`이면 필수 업데이트다. 같은 값은 허용한다. 서버값 `0`은 차단 비활성이다. 빌드 번호만 올려도 API 호환 번호가 자동으로 증가하지 않는다.

## 2026-11-22 호환2 제출 준비

사용자 요청으로1.1.0(8)의 API 호환 번호를2로 지정했고, 후속 위젯 문구/일요일 시작 수정은1.1.0(9)로 빌드한다. 호환 번호2는 유지하며8은 로컬 보존본이다. 직전1.1.0(7)/호환1은 미제출 보존본이다. 운영 공개 정책은 같은 날짜 직접 조회에서최소1/HTTP200으로 신규 앱2도 허용한다. 서버 최소값을2로 올리는 것은 별도 운영 작업이며 호환2 앱이 App Store에서 제공된 뒤 진행한다. 현재 서버 설정은 변경하지 않았다.

## 흐름과 상태 수명

### 로컬 실기기 구버전 테스트

- `DEBUG_API_COMPATIBILITY_VERSION`은 Debug 빌드에서만 앱 내부 호환 번호를 덮어쓴다. 생략하거나 0~2147483647 범위 밖의 값을 지정하면 기본 번호 4를 사용한다. Profile과 Release도 기본 번호 4를 사용하며, 명시적인 Android Direct Release QA 플래그는 호환 1을 지정한다.
- VS Code/Cursor 실행 구성 `ShiftMate (debug local update test v0)`는 `USE_LOCAL_API=true`와 테스트 번호 0을 전달한다. API는 `http://172.30.1.14:3000/api/v1`, OAuth/Firebase는 기존 Debug Stage 설정을 사용한다. iPhone과 서버의 LAN 접근이 필요하다.
- 로컬 서버 `APP_UPDATE_IOS_MIN_COMPATIBILITY_VERSION=1` 설정 후 프로세스를 실행한다. 공개 정책 응답에서 최소값 1을 확인하고 앱 번호 0의 차단·업데이트 버튼·앱 복귀·다시 확인을 검증한다. 서버값 0에서는 비활성화되므로 음수 앱 번호로 강제 테스트하지 않는다.
- CLI: `flutter run --debug --dart-define-from-file=.env --dart-define=USE_LOCAL_API=true --dart-define=DEBUG_API_COMPATIBILITY_VERSION=0 -d <iPhone ID>`.
- 복구: 기본 `ShiftMate (debug local)` 구성으로 완전히 재실행하면 앱 번호가 1로 돌아온다. 로컬 최소값도 0으로 복원할 수 있다. 운영 서버 정책과 기존 제출용 IPA는 이 테스트로 변경하지 않는다.
- 파일 역할: `AppConstants`는 빌드 모드 제한·번호를 제공하며 기존 Controller 기본값에 의존성을 전달한다. `test/core/constants/app_constants_test.dart`는 `EXPECTED_API_COMPATIBILITY_VERSION`과 실제 빌드 결과를 비교한다. 검증 예: 테스트 번호 0/예상값 0, 음수 번호/예상 기본값 1로 각각 `flutter test`를 실행한다.
- 2026-11-08 검증: 사용자가 로컬 API를 실행한 뒤 공개 정책 200·최소값 1을 확인했다. iPhone 테스트 번호 0에서 ‘업데이트가 필요해요’ 화면 표시를 사용자가 확인했다. Store 버튼·복귀·정상 번호 복구는 아직 미확인이다. 서버 공개 Stage/운영의 초기 최소값은 조회 당시 0이었다.

```text
CupertinoApp.builder → AppUpdateGate (Navigator 전체를 감쌈)
  → AppUpdateController.check()
  → AppUpdateRepository → 공개 Dio GET /app/version-policy?platform=IOS
  → AppUpdatePolicy 검증/비교
      ├─ 지원: 기존 로그인/캘린더/현재 route 표시
      └─ 미지원: 전체 업데이트 화면, 스토어 이동·다시 확인만 제공
```

- 앱 시작과 foreground 복귀 시 확인하며 동시에 발생한 확인은 같은 Future를 공유한다. 상시 서버 polling은 하지 않으므로 계속 foreground인 앱의 다음 검사는 복귀/재실행 시점이다.
- 최초 확인 중에는 기존 Navigator 자식 진입을 보류한다. 확인 후 이미 열린 상세·다이얼로그도 게이트 뒤로 숨기며 우회 가능한 닫기/나중에 버튼은 없다. 기존 route 상태는 유지한다.
- 정책/비교 결과는 앱 전체 domain state로 `StateNotifierProvider`에 유지하며 `autoDispose`는 사용하지 않는다. `ProviderScope` 종료 시 notifier가 dispose되고 뒤늦은 응답은 상태를 바꾸지 않는다. 화면의 스토어 열기 상태·실패 메시지는 위젯 UI state다.
- 정책 요청은 public endpoint로 인증·토큰 갱신을 하지 않는다. 5초 제한·timeout 취소·redirect 금지·no-cache 요청을 적용한다. Dio 오류는 기존 `ApiException` 매핑을 거친다.
- 정상 정책은 SharedPreferences에 API base URL+플랫폼별로 저장한다. 서버가 최소값을 낮추거나 `0`을 반환하면 저장된 차단도 해제한다.
- 조회/파싱 실패 시 이미 알고 있는 차단 정책은 유지한다. 캐시도 없는 최초 조회 실패(미배포 404 포함)는 앱을 허용한다. 따라서 이 게이트는 서버의 인증/인가나 구 API 차단을 대체하지 않으며 오프라인 최초 사용의 강제 차단을 보장하지 않는다. 캐시 저장 장애가 현재 수신한 차단 정책을 무효화하지는 않는다.
- 업데이트는 `url_launcher 6.3.2`의 externalApplication으로 연다. 6.3.3은 Dart 3.11을 요구해 현재 3.10.4와 호환되지 않으므로 6.3.2를 고정했다. 열기 실패는 차단 화면 안에서 재시도를 안내한다.

## 서버 계약

`GET /api/v1/app/version-policy?platform=IOS` (`IOS` 또는 `ANDROID`, 인증 없음).

```json
{
  "success": true,
  "data": {
    "schema_version": 1,
    "platform": "IOS",
    "minimum_compatibility_version": 1,
    "update_url": "https://apps.apple.com/kr/app/id6831957246",
    "message": "안정적인 서비스 이용을 위해 최신 앱으로 업데이트해 주세요."
  }
}
```

- `schema_version=1`, 일치하는 플랫폼, 0~2147483647 정수와 최대 300자 메시지를 검증한다. 최소값이 양수면 스토어 주소가 필수다.
- 스토어 주소는 HTTPS, credential/fragment/비표준 port 금지. iOS는 `apps.apple.com`의 확인된 ID `6831957246`, Android는 `play.google.com/store/apps/details?id=com.hspark.shiftmate`만 허용한다. App ID를 바꿀 때는 양쪽 검증 코드도 함께 변경한다.
- 잘못된 query는 400 `VALIDATION_ERROR`, 잘못된 운영 설정은 안전한 503 `APP_VERSION_POLICY_UNAVAILABLE`이다. 서버는 no-store 응답·request ID·설정 이름만 담은 구조화 오류 로그를 사용하며 DB를 읽거나 쓰지 않는다.
- 서버 구현은 기존 main 작업 보존을 위해 `develop` 기반 `codex/app-compatibility-policy`에 커밋 `90ece07`로 보존했고 origin 기능 브랜치로 push했다. 실제 배포/운영 env 변경/DB 변경은 수행하지 않았다. 서버 저장소에서 해당 커밋을 검토·병합하거나 전달용 `artifacts/app_update_backend/0001-app-compatibility-policy.patch`를 적용한다.

## 서버 환경변수

아래 이름의 `IOS`를 `ANDROID`로 바꾸어 별도로 설정한다. 로컬·Stage·운영은 각 프로세스의 env를 사용하며 서로 정책을 공유하지 않는다.

| 환경변수 | 필수/기본값 | 예시·역할 |
|---|---|---|
| `APP_UPDATE_IOS_MIN_COMPATIBILITY_VERSION` | 선택, `0` | `1`: 현재 호환 번호 1 이상 허용, `2`: 번호 1 차단 |
| `APP_UPDATE_IOS_URL` | 선택, 확인된 App Store URL | `https://apps.apple.com/kr/app/id6831957246` |
| `APP_UPDATE_IOS_MESSAGE` | 선택, 공용 한국어 문구 | 최대 300자 업데이트 안내 |
| `APP_UPDATE_ANDROID_MIN_COMPATIBILITY_VERSION` | 선택, `0` | Android 별도 최소값 |
| `APP_UPDATE_ANDROID_URL` | 최소값 양수일 때 필수 | 해당 package의 Google Play HTTPS URL |
| `APP_UPDATE_ANDROID_MESSAGE` | 선택, 공용 한국어 문구 | Android 별도 안내 |

서버 API 시작 시 설정을 검증하며 잘못된 설정으로 시작하지 않는다. env 변경 후에는 새 env를 읽도록 API 프로세스/컨테이너를 재생성하고 공개 API 응답을 확인한다. 사용자 DB migration은 필요 없다.

## 적용 순서·영향·롤백

1. 신규 서버 API를 최소값 `0`으로 배포하고 Stage/운영 공개 GET 200을 확인한다.
2. 게이트가 포함된 이번 앱(스토어 1.0.0, 빌드 2, 호환 번호 1)을 테스트하고 배포한다. 기존 빌드 1처럼 이 기능이 없는 앱에는 사후 차단을 소급 적용할 수 없다.
3. 추후 호환되지 않는 서버 변경이 필요하면 해당 규격을 지원하는 앱의 내부 번호를 예컨대 `2`로 올리고 새 스토어 버전을 먼저 출시한다.
4. 대한민국 스토어에서 사용자가 실제 새 앱을 받을 수 있음을 확인한 뒤 서버 최소값을 `2`로 올린다. `1` 차단·`2` 허용·업데이트 이동·스토어 복귀를 확인한다. 새 앱이 제공되기 전에 최소값을 올리지 않는다.
5. 긴급 완화는 최소값을 이전 허용값 또는 `0`으로 낮추고 API 프로세스를 재생성한다. 앱의 ‘다시 확인’/복귀에서 200 정책을 받으면 차단이 풀린다.

**Behavior change**: 앱 최초 진입에 최대 5초 정책 확인이 추가되고 미지원 호환 번호는 현재 route 전체에서 이용이 차단된다. 로그아웃·DB 삭제는 하지 않는다. 서버 롤백 시에는 먼저 `0` 응답으로 차단을 해제하고 API를 유지한다. 차단 캐시가 있는 상태에서 endpoint부터 제거하면 404에도 차단이 유지된다. 앱 코드 롤백은 builder의 게이트 연결·신규 feature·public API 항목·상수·의존성을 되돌리고 기존 코드 변경은 보존한다.

## 신규 파일 역할·의존성·사용 예

| 파일 | 역할 / 의존성 / 사용 예 |
|---|---|
| `lib/features/app_update/domain/app_update_policy.dart` | Dart 순수 DTO/도메인·URL/스키마 검증·정수 비교. 예: `requiresUpdate(AppConstants.api_compatibility_version)`. |
| `lib/features/app_update/data/app_update_repository.dart` | Dio·SharedPreferences 의존 조회/환경별 캐시. 예: `fetchPolicy()`, `readCachedPolicy()`. |
| `lib/features/app_update/application/app_update_controller.dart` | Riverpod 상태·중복 합치기·캐시/실패 정책. 예: 시작/복귀 `check()`. |
| `lib/features/app_update/presentation/app_update_gate.dart` | Cupertino·AppTheme·url_launcher 의존 전체 화면 게이트. 예: `CupertinoApp.builder`에서 Navigator 감싸기. |
| `test/features/app_update/app_update_test.dart` | 가짜 HTTP/저장소/launcher로 정수 비교·계약·실패·회귀·중첩 화면 차단 검증. 예: `flutter test --dart-define=KAKAO_NATIVE_APP_KEY_STAGE=test-key test/features/app_update`. |
| `_docs/APP_VERSION_POLICY.md` | FE/BE 계약·설정·배포 및 롤백 기준. 예: 최소 호환 번호 인상 전 순서 점검. |
| `artifacts/app_update_backend/0001-app-compatibility-policy.patch` | 서버 로컬 커밋 90ece07의 전달용 git format-patch. 서버 develop 코드에 의존한다. 예: 서버 작업 브랜치에서 검토 후 `git am <패치 경로>`로 적용. 운영 배포를 실행하는 파일은 아니다. |
| `.gitattributes` | 전달용 `.patch`의 필수 공백 문맥·메일 구분자를 보존하도록 해당 경로만 whitespace 검사를 제외한다. 예: 패치를 재생성한 뒤 `git diff --check`와 서버 `git apply --check`를 함께 확인. 일반 소스 파일에는 적용하지 않는다. |

서버의 신규 service/controller/route/OpenAPI/test 파일 역할은 같은 서버 문서 정본에 기록한다. 실제 기기 Store 이동·정책 endpoint 배포와 최종 IPA 검증 결과는 WORKLOG와 출시 체크리스트에 기록한다.

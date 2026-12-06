# Android 인앱 APK 업데이트 — 프론트엔드 구현 계획

- 작성일: 2026-12-06
- 상태: **FE 구현 반영, 서버 배포 기록상 최신 공개8 및 Stage/운영 정책 배포 완료(2026-12-06 20:45 KST). 실제 사용자 기기 인수 전.** 최초 구현 검증은 10절·WORKLOG·출시 기록 참조.
- 목표: Android 빌드 4에 자체 업데이트 기능을 탑재해 수동 설치하고, 이후 빌드부터 앱 안에서 최신 APK 다운로드 및 시스템 설치를 요청할 수 있게 한다.
- 서버 계약 정본: [ANDROID_APK_UPDATE_SERVER_REQUEST.md](ANDROID_APK_UPDATE_SERVER_REQUEST.md)
- 기존 계약/실적: [APP_VERSION_POLICY.md](APP_VERSION_POLICY.md), [Android 빌드 3 및 직접 다운로드 기록](releases/1.2.0.md)
- 신규 출시 기준: [Android versionCode 관리](APP_VERSION_POLICY.md#android-versioncode-관리). 화면의 별도 표시용 빌드 번호는 FE/BE 코드 및 공개8에 반영되었으며 아래 기존 `latest_build_number`/Native versionCode 비교 계약은 유지한다. `ANDROID_RELEASE_BUILD_NUMBER` 및 선택 필드 `latest_release_build_number`를 사용한다.

## 1. 작업 전 상태와 범위

| 항목 | 확인한 사실 | 이번 변경 목표 |
|---|---|---|
| Android 앱 | 빌드 3 = 1.2.0+3, applicationId `com.hspark.shiftmate`, minSdk 24, 배포물 Debug 서명 | 빌드 4에서 기능 탑재 및 동일 인증서로 제한된 QA 인수 |
| iOS 앱 | 공용 pubspec 1.2.0+2, App Store ID 6831957246 | 현행 스토어 업데이트·표시/빌드 번호 유지 |
| API 호환 번호 | `AppConstants.api_compatibility_version=2` (Release/Profile); 12-06 운영 조회 기록 양 플랫폼 최소 2 | 실질적인 API 계약 변경 없이는 호환 번호 2 유지 |
| 정책 API | `GET /api/v1/app/version-policy?platform=ANDROID`, schema 1, Android Play URL만 허용 | 직접 배포 빌드만 `update_channel=APK` 협상, schema 2 파싱 |
| 화면/다운로드 | `AppUpdateGate`에서 외부 스토어 열기만 지원 | 앱 내부 진행 표시, 취소·재시도, 검증 및 설치 요청 |
| Android 네이티브 | MainActivity는 FlutterActivity; 설치 요청 권한·전용 파일 공유 설정 없음 | 직접 배포 변형에만 설치 기능과 권한 추가 |
| 파일 호스팅 | 기록상 기존 www Nginx 버전별 경로 재사용 가능 | 정책의 동적 URL 사용, 앱에 개별 APK 파일명 하드코딩 금지 |

**포함**: 로그인 전후 필수 업데이트, Android 직접 배포용 수동 업데이트 확인, 다운로드/검증/설치, 오류·권한 안내, 채널 분리, FE 테스트 및 빌드 4→5 인수. **제외**: 무인 설치, 앱 자동 재시작 보장, 백그라운드 지속 다운로드/부분 이어받기, 다른 패키지 설치, iOS/Play 새 기능 구현, DB·인증·일정 로직 수정, 실제 키 전환 및 운영 배포. 빌드 4의 표시 버전은 1.2.0, 앱 호환 번호는 2로 유지한다.

## 2. 사용자 흐름 및 차단 조건

```text
앱 시작 / foreground 복귀 / 다시 확인
  → AppUpdateGate → 정책 조회(5초, 무인증)
      ├─ iOS/기존 Store 채널: 기존 schema 1 → 기존 Store 동선
      └─ Android 직접 배포: schema 2 (APK 또는 NONE)
            ├─ 현재 호환 번호 < 서버 최소값: 전체 화면 필수 업데이트
            └─ 호환됨: 기존 화면 유지
                 └─ 설정 > 버전 정보(업데이트 확인): 더 높은 빌드가 있을 때만 선택 업데이트
  → 사용자 '업데이트' 클릭 → 최신 정책 다시 조회(성공 필수)
  → APK 대상 및 현재 설치 버전 검증 → 다운로드/진행률
  → SHA-256·파일 크기·패키지/버전·서명 검증
  → 필요 시 Android 설치 출처 허용 설정 안내
  → Android 시스템 설치 화면 → 사용자 승인
  → 사용자 재실행 또는 앱 복귀 → 설치 버전 재조회·정책 재확인
```

- 필수 여부는 오직 호환 번호 비교로 결정한다(같은 값 허용, 최소값 0은 비활성). 최신 APK 여부는 실제 설치된 Android `versionCode`와 서버 `latest_build_number`(정수)를 비교한다. 표시 버전 문자열 또는 공용 pubspec으로 설치 빌드 번호를 판단하지 않는다.
- 예: 빌드4/호환2에 서버 최소2·최신 빌드5/호환2이면 앱을 차단하지 않는다. 설정에서 선택 업데이트 가능하다. 빌드5가 실제 새 API 규격을 지원하여 호환3을 탑재하고 배포된 경우에만 최소3 인상을 검토한다. 표시 버전 1.3.0과 빌드5는 예시다.
- 강제 업데이트 화면은 기존처럼 Navigator 전체를 덮고 뒤로가기·닫기·나중에 버튼이 없다. 다운로드 취소는 허용하지만 앱 차단 해제와는 무관하다. 선택 업데이트 화면은 닫을 수 있고 기존 앱 이용을 유지한다.
- Android 직접 배포용 설정의 기존 '버전 정보' 행에 진입 동선을 추가하는 제안이다. iOS/Play의 기존 행 동작은 유지한다. 공용 앱의 자동 선택 업데이트 팝업은 추가하지 않는다.
- 설치 요청 성공은 설치 완료가 아니다. 사용자가 취소하거나 설치 중 앱 프로세스가 종료될 수 있다. 다음 앱 실행에서 실제 설치 버전과 서버 정책을 읽어 판단하며, 요청만으로 완료 표시나 차단 해제를 하지 않는다.

## 3. 아키텍처와 변경 파일

기존 `CupertinoApp.builder`, Riverpod, Dio, SharedPreferences, AppTheme를 재사용한다. 신규 경로의 명칭은 구현 시 아래 제안을 기준으로 검토한다.

```text
AppUpdateGate / 설정 → AppUpdateController → AppUpdateRepository → 공개 API
                    → ApkUpdateController → ApkDownloadRepository → 별도 Dio → www HTTPS
                      → AndroidApkInstaller(MethodChannel) → Android 업데이트 전용 네이티브 구현
```

| 파일(기존/추가 예정) | 역할·의존성·사용 예 |
|---|---|
| 기존 `lib/features/app_update/domain/app_update_policy.dart` | schema 1 유지, schema 2 채널/필드 검증, APK 메타데이터 분리. 예: `requiresUpdate(...)`, `hasNewerBuild(...)` |
| 기존 `lib/features/app_update/data/app_update_repository.dart` | 채널별 query, 캐시·타임아웃 유지; 예: 직접 배포 조회만 `update_channel=APK` |
| 기존 `lib/features/app_update/application/app_update_controller.dart` | 전역 정책, 중복 조회 공유, 실제 빌드 정보 주입; 예: resume 시 `check()` |
| 기존 `lib/features/app_update/presentation/app_update_gate.dart` | 스토어/직접 배포 분기, 필수 UI; 예: 검증된 APK 정책만 다운로드 화면 연결 |
| 기존 `lib/features/auth/presentation/pages/settings_page.dart` | 직접 배포 Android의 수동 업데이트 확인 동선; 예: 현재 버전·최신 여부 표시 |
| 추가 `lib/features/app_update/data/apk_download_repository.dart` | 인증 interceptor 없는 별도 Dio와 앱 전용 파일 저장소; 예: 스트리밍 다운로드·취소·삭제 |
| 추가 `lib/features/app_update/data/android_apk_installer.dart` | MethodChannel 추상화; 예: 설치 가능 여부 조회, 검증 후 설치 요청 |
| 추가 `lib/features/app_update/application/apk_update_controller.dart` | 다운로드 job·검증·권한/설치 결과 및 상태 수명; 예: `startDownload()`, `cancelDownload()`, `retry()` |
| 추가 `lib/features/app_update/presentation/apk_update_panel.dart` | Cupertino·AppTheme의 공통 진행/에러/재시도 UI; 필수 화면과 설정에서 재사용 |
| 기존 `android/app/build.gradle.kts`, Android 변형별 manifest/소스·res | 직접 배포용 빌드 변형과 전용 설치 권한·파일 전달·네이티브 검증 분리. 예: direct 빌드에만 installer bridge 등록 |
| 기존 `test/features/app_update/app_update_test.dart`, 추가 APK 전용 단위/위젯 및 Android 테스트 | 가짜 HTTP/파일/설치 bridge 및 실제 OS 인수 |

- **상태**: 서버 정책과 설치 버전은 기존 전역 domain state. APK 작업도 하나의 전역 실행 상태(Riverpod)로 중복 시작을 차단하고 화면 간 공유한다. 진행률의 표시 방식/버튼 포커스 등은 UI state. ProviderScope 종료 시 Future 콜백 mounted 검사와 취소/정리, route 전환 시 선택 작업 취소 또는 확인. 설치 상태는 다음 실행의 PackageManager 결과로 복구하며 영구 완료 플래그를 저장하지 않는다.
- **빌드 채널**: Android Gradle product flavor 등으로 직접 배포/Store 변형을 물리적으로 분리(구현 제안: `direct`, `store`). 기존 applicationId는 유지하고 직접 배포 여부는 빌드 시 결정한다. Dart 플래그만으로 설치 권한을 제어하지 말고, Store APK/AAB의 병합 manifest와 DEX에 설치 요청 권한/설치 전용 진입점이 없는지 검증한다. iOS/Web/타 플랫폼은 APK 요청·채널 호출 안 함. 개발 Stage와 운영 API 선택 방식은 기존대로 유지하고, 빌드 옵션과 네이티브 채널의 불일치는 비활성으로 처리한다.
- **API·캐시**: 기존 v1 응답(이전 서버가 추가 query를 무시하는 경우)을 이해하되 직접 배포에 Play URL을 설치원으로 사용하지 않는다. 신규 캐시는 API base URL+platform+channel로 분리하고 기존 v1 캐시에는 손대지 않는다. 최초 업그레이드에서 기존 Android v1 차단 정보는 읽어 유지하되 APK 다운로드에는 사용하지 않는다. v2 정책을 한 번 확인한 후 v1 응답으로의 비의도적 회귀는 실패로 취급(마지막 v2 유지); 정상 v2 NONE/낮은 최소값은 차단 해제 가능하다. 캐시가 없는 최초 정책 실패는 기존대로 허용하되 선택 업데이트는 unavailable. 캐시된 APK 메타데이터만으로 설치를 시작하지 않는다.
- **오류**: 정책 조회는 기존 `handleApiError`/ApiException을 유지. APK 관련 오류는 별도 도메인 오류(예: `policy_unavailable`, `invalid_url`, `download_failed`, `insufficient_storage`, `integrity_failed`, `signature_mismatch`, `package_mismatch`, `version_mismatch`, `install_permission_denied`, `installer_unavailable`)로 매핑해 UI에는 한국어 안내만 전달한다.

## 4. 다운로드 및 검증 요구사항

1. 업데이트 버튼 클릭 시 서버 정책을 새로 읽고 APK 방식, URL, 크기, 해시 및 현재/대상 버전을 확인한다. 다운로드는 HTTPS `www.shiftmate.co.kr`의 정확한 `/download/ShiftMate-X.Y.Z-N-android.apk`만 허용한다. URL에 표시 버전/빌드 일치 요구, query·fragment·userinfo·명시적 port·리다이렉트·경로 인코딩 우회 거절. URL 규칙의 세부 계약은 서버 요청서와 동일.
2. 인증 Dio를 재사용하지 않는다. 공개 APK 전용 Dio에는 access/refresh token, 쿠키, 사용자 ID를 넣지 않는다. TLS 검증을 끄지 않는다. 디스크 여유를 확인하고 앱 내부 전용 `cache/updates/` 하위에 앱이 명명한 임시 파일로 저장한다. 외부 저장소/광범위 파일 접근 권한 요청 금지.
3. 다운로드는 200 응답 단일 전체 파일, 기록한 길이 상한 이내 스트리밍, 제한 시간·취소 토큰 적용. 정책 `apk_size_bytes`를 총량으로 실제 수신량/진행률 표시. 헤더의 Content-Length가 존재하면 일치 확인, 응답 본문 길이도 최종 비교. 제안 상한 512 MiB(서버와 동일). 첫 버전은 중단 시 처음부터 재시도하며 이전 부분 파일 제거.
4. 파일 전체 SHA-256을 가장 최근 정상 정책과 비교한다. 해시·크기·URL 중 하나라도 불일치하면 설치 요청 금지 및 파일 삭제. 전송 도중 정책이 바뀌거나 취소되면 기존 작업 취소, 다시 확인을 요구한다.
5. Android 네이티브에서 APK를 파싱해 applicationId=`com.hspark.shiftmate`, versionName=서버 `latest_version`, versionCode=서버 `latest_build_number`이며 현재 설치 versionCode보다 **엄격히 높음** 확인. 현재 설치 앱과 APK의 실제 서명 인증서 집합 일치 및 정책의 서명 SHA-256 일치 검증. 현재 앱의 인증서가 신뢰 기준이며 서버가 알려 준 지문만으로 다른 서명을 허용하지 않는다. 단일 서명만 지원하고 키 회전/다중 서명은 별도 검토 없이는 거절한다. API 28+ SigningInfo/GET_SIGNING_CERTIFICATES, API 24~27 호환 분기 필요. archive 메타데이터를 읽는 것만으로 암호학적 서명 검증을 대체하지 않는다. 대상 Android API 수준에서 동작하는 검증된 APK 서명 검증 수단을 선정·테스트하고 실제 서명 검증에 실패하거나 검증할 수 없는 파일은 설치하지 않는다. 최종 서명·설치 적합성은 Android Package Installer가 독립적으로 확인하도록 한다. 빌드/서버 배포에서도 apksigner 검증 필수.
6. 검증 도중/후 다운로드 파일은 앱 전용 경로에 유지하고 경로 외부나 심볼릭 링크를 받지 않는다. 설치 요청 직전 대상/해시/서명 재검증(권한 설정 복귀 포함). 설치 요청 전에도 최신 정책을 성공적으로 확인하며, APK가 회수/변경/비활성화되었거나 최신 정책을 확인하지 못하면 설치하지 않는다. 실패·취소·검증 불일치 파일은 정리; 설치 화면이 파일을 읽는 동안 삭제 금지, 설치 복귀/다음 시작에 오래된 임시 파일 정리한다.

## 5. Android 시스템 설치 연동

- Android 8(API 26)+ 직접 배포용 manifest에 `REQUEST_INSTALL_PACKAGES` 선언. `PackageManager.canRequestPackageInstalls()`가 false라면 설명 후 사용자가 요청할 때만 `Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES`의 현재 앱 설정을 연다. 설정에서 권한을 허용하지 않으면 안전하게 실패/재시도하며 API 24~25는 해당 per-app API를 호출하지 않고 OS 설치 흐름을 따른다.
- AndroidX FileProvider 또는 OS 공식 PackageInstaller 경로 사용. FileProvider 방식이라면 권한은 exported=false, grantUriPermissions=true, 전용 cache 하위만 노출, `content://` URI와 일시적 읽기 권한, APK MIME `application/vnd.android.package-archive`로 시스템 설치 화면을 요청한다. 임의 path/URI를 외부에서 받는 exported 설치 Activity를 만들지 않는다. 시스템 설치 화면 없는 기기는 실패로 안내.
- Flutter MethodChannel 계약(제안): `getInstalledAppInfo`(package/version/build/signer), `canRequestInstall`, `openInstallSourceSettings`, `verifyApk`, `requestInstall`. 네이티브 앱 내부 검증·허용 경로에서만 동작하며 성공 응답은 요청 접수 의미. 사용자 승인·OS 보안 정책은 우회하지 않는다.
- 업데이트 버튼을 누른 사용자의 다운로드/검증 완료 시 설치 화면 연결. 권한 화면 복귀 후에는 재검증하고 '설치'를 다시 누를 수 있게 한다. 설치 취소/거부·OS 제한·프로세스 종료는 정상 경로로 취급한다.

## 6. UI와 상태 전이

기존 강제 업데이트 화면의 AppTheme 색/텍스트/간격, SafeArea, CupertinoButton, 스크롤 유지. progress indicator에 접근성 진행률 라벨을 제공하고 작은 화면·글자 확대에서 버튼을 숨기지 않는다.

| 상태 | 표시 / 가능한 동작 |
|---|---|
| checking | '업데이트 정보 확인 중' / 중복 요청 차단 |
| required / available | '업데이트가 필요해요' 또는 '새 버전이 있어요', 버전·빌드·용량 / 업데이트, 다시 확인 |
| downloading | '업데이트 다운로드 중' + 퍼센트/받은 용량 / 취소 |
| verifying | '설치 파일 확인 중' / 중복 설치 차단 |
| permission_required | '이 앱의 설치 출처를 허용해 주세요' / 설정 열기, 취소 |
| ready | '설치 준비가 완료됐어요' / 설치 |
| installing | 'Android 설치 화면에서 설치를 완료해 주세요' / 복귀 후 확인 |
| failed/canceled | 네트워크·공간·검증·설치 실패별 메시지 / 다시 확인, 재시도 |
| up_to_date | '최신 버전이에요' (선택 확인) / 닫기 |
| unavailable | '업데이트 정보를 확인하지 못했어요' / 다시 확인, 필요한 경우 공식 고객 지원 안내 |

필수 차단 중 최신 APK의 빌드가 같거나 낮거나 잘못된 경우 '설치 가능한 버전이 아직 제공되지 않았어요'로 표시하고 설치 버튼 비활성. 실패나 취소 후 차단은 정책이 실제 완화될 때까지 유지. iOS에는 위 APK 상태/문구를 노출하지 않는다. 로그는 상태/오류 코드·대상 build·request ID만 남기고 토큰/개인 정보/로컬 파일 경로는 기록하지 않는다.

## 7. 개발 및 수용 테스트 체크리스트

- [ ] v1 기존 정책·URL 검증, iOS App Store 이동·캐시/5초/복귀/게이트 회귀; Android 빌드3 v1 요청 유지.
- [ ] v2 파싱 APK/NONE, 필드 누락/타입·정수 범위·잘못된 URL/해시/size/버전/채널, v1 구서버 fallback과 v2 다운그레이드 방지, 정책 변경/캐시 분리 및 초기 조회 실패.
- [ ] 빌드4/호환2 → 최소2·최신5의 선택 업데이트; 최소3·지원호환3 APK의 필수 업데이트; 빌드4와 같은/이전 빌드 설치 금지, 최소0에서 정상 차단 해제.
- [ ] HTTP 모의: TLS 오류, 30x, 404/503, 다운로드 끊김·timeout·정책보다 크거나 작은 파일, 공간 부족, 중복 탭, 취소/실패 후 파일 삭제와 재시도; token/쿠키 전송 없음.
- [ ] SHA-256 불일치, 다른 package, 버전 불일치, 다른 서명/손상 APK 실패; 검증되지 않은 파일로 MethodChannel 설치가 호출되지 않음.
- [ ] 실기기 API 24~25, API 26+, 현재 target/OS 및 Galaxy A31(Android 12)에서 가능한 조합 확인(가용하지 않은 버전은 별도 인수 항목). 권한 허용/거절, 설정 복귀, 시스템 설치 취소·재시도·성공, 앱 프로세스 재시작/kill, 기존 계정 및 설정·로컬 데이터 유지.
- [ ] Navigator 하위 화면 차단 유지, 작은 화면/글자 확대/스크린 리더, 기존 iOS/App Store와 Android 카카오/네이버/Google/전화 인증·FCM, 일정 기능 회귀. 자체 업데이트 없는 Store variant의 manifest 검증.
- [ ] `flutter test --no-pub --dart-define=KAKAO_NATIVE_APP_KEY_STAGE=test-stage-key test/features/app_update`, 전체 Flutter 테스트, 변경 파일 정적 분석 및 Android 네이티브 테스트·merge manifest/assemble, `apksigner verify --verbose --print-certs <APK>` 검증. 기존 lint 이슈는 이번 범위 밖 코드와 구분한다. 새 변형 실행/빌드 명령은 실제 Gradle 설정 확정 후 출시 기록에 남긴다.

## 8. 배포 순서·릴리스 서명·롤백

1. 서버 v2 계약을 비활성(NONE/최소0)으로 먼저 제공하고 v1은 최소2/기존 URL을 그대로 둔다. 프론트는 구서버 응답에도 안전해야 한다.
2. **빌드4**를 동일 QA 서명/패키지, Android 전용 증가 build-number 4, 호환2로 준비. 기존 빌드3 설치 사용자에게 새 파일을 제한된 QA 대상에게 공식 경로로 수동 배포 및 데이터 유지 설치 확인. 빌드4가 앱 자체 설치 기능을 포함하기 전에는 빌드3을 앱 안에서 업데이트할 수 없다.
3. 동일 QA 서명의 실제 빌드5 시험 APK를 준비해 Stage 또는 격리된 QA 정책에서 최신 대상 등록; 빌드4→5 실제 다운로드, 사용자 승인, 업데이트 완료 후 앱 재실행, 데이터/기기 등록 재확인. 호환2→3 강제 차단은 Debug override 등 격리 테스트로 검증하며 운영 호환 번호를 임의로 올리지 않는다.
4. 인수된 최신 APK의 공개 GET/크기·해시·패키지·서명/버전과 새 정책 응답 확인 후 운영 direct 채널 활성. 운영 최소는 먼저 2 이하의 검증된 값. 호환성이 실제 변경된 신버전과 기존 유저 마이그레이션이 확인된 뒤에만 최소값 인상 및 구 API 종료 검토. iOS/v1 정책을 APK URL로 바꾸지 않는다.
5. **서명**: 현재 Release 모드 APK의 Debug 서명은 QA 전용. 공개 배포용 정식 키 전환은 별도 출시 인수(키 소유·보관/백업·인증서 및 OAuth/Firebase SHA 등록/Play App Signing 호환). 기존 QA 서명 설치에 다른 키의 APK를 일반 덮어쓰기하는 방식은 불가하므로 별도의 마이그레이션·필요 시 사용자 승인 재설치 및 로컬 데이터 영향 안내를 계획한다. 키 전환 전 장기 공개 배포 금지.
6. **롤백**: 서버 direct 채널에서 이전 호환 최소값으로 완화 또는 schema 2 NONE/최소0을 정상 반환해 캐시 차단 해제, 잘못된 APK 광고/파일 회수. endpoint 제거로 해결하지 않는다. 이미 설치된 빌드를 디바이스에서 downgrade/데이터 삭제로 강제하지 말고 정상 키·더 큰 versionCode의 수정본을 재배포한다. FE 소스 롤백 시 신규 APK variant/bridge/다운로드/설정 동선·정책·테스트만 복원, 기존 iOS/Play 기능은 보존한다.

**Behavior change(예정)**: Android 직접 배포 변형만 기존 스토어 업데이트 대신 자체 APK 다운로드/설치 안내·수동 업데이트를 제공. DB schema, 인증/인가, 개인 일정·근무표, iOS의 동작은 유지.

## 9. 참고(공식 문서)

- [Android 직접 배포](https://developer.android.com/distribute/marketing-tools/alternative-distribution)
- [PackageManager — 설치 권한 및 서명 조회](https://developer.android.com/reference/android/content/pm/PackageManager)
- [FileProvider — 안전한 content URI](https://developer.android.com/reference/androidx/core/content/FileProvider)
- [앱 서명 및 업데이트 키](https://developer.android.com/studio/publish/app-signing)
- [Google Play 설치 권한 정책](https://support.google.com/googleplay/android-developer/answer/12085295)

## 10. 실제 FE 구현과 빌드 명령

- Flutter 3.38.5/Dart 3.10, 기존 Dio/Riverpod/SharedPreferences/Cupertino+AppTheme를 사용한다. 새로운 Flutter 패키지 설치 없이 Android Gradle의 direct 변형에만 AGP와 동일한 `com.android.tools.build:apksig:8.11.1`을 연결했다.
- Gradle `distribution` = `direct` 또는 `store`. Flutter의 `appFlavor`와 Android 플랫폼 확인으로 정책 요청을 분리한다. 기존 Android no-flavor CLI는 새 변형을 명시해야 한다. iOS CLI에 flavor를 추가하지 않는다.
- 직접 배포용 공개 URL을 문자열 정본으로 검증하며 별도 인증 없는 Dio로 512 MiB 상한/크기/리다이렉트/연결 15초·수신 무응답 30초·전체 10분 제한/중단 파일 정리를 적용한다. 설치 전에 정책 재조회 및 Native apksig 암호학적 검증을 수행한다. API 28+ 현재 signer/legacy API 24~27 호환 처리, 키 회전/다중 서명은 거절. 시스템 설치 요청은 system-only handler로 제한하고 사용자 승인에 의존한다.
- 다운로드 중 사용자 취소 또는 최신 정책 대상 변경은 네트워크 stream을 중단한다. 권한 설정 복귀 시 자동 설치하지 않고 명시적 설치 버튼을 제공한다. 시스템으로 전달한 파일은 OS가 읽을 수 있어 즉시 제거하지 않고 다음 준비 시 24시간 지난 임시 파일만 청소한다.
- Android 직접 배포 빌드의 APK용 정책 캐시는 legacy와 별도이며 구서버 v1 fallback은 v2 최초 수신 전만 허용한다.

| 신규/이동 파일 | 역할·의존성·사용 예 |
|---|---|
| `lib/features/app_update/domain/apk_update_channel.dart` | Flutter appFlavor/platform + Riverpod provider. 직접 배포 UI/정책 선택, 예: `ref.watch(directApkChannelProvider)`. |
| `lib/features/app_update/domain/apk_update_error.dart` | Dart APK 일관 오류 코드·한국어 문구. 예: `ApkUpdateError.integrity_failed.message`. |
| `lib/features/app_update/data/apk_download_repository.dart` | Dio/IO, 앱 cache 파일로 스트리밍·취소. 예: `download(target: ..., path: ..., cancel_token: ..., on_progress: ...)`. |
| `lib/features/app_update/data/android_apk_installer.dart` | Flutter MethodChannel, 실제 설치 앱 메타데이터·safe cache 준비·파일 검증/설치/삭제. 예: `getInstalledAppInfo()`, `verifyApk(path, target)`. |
| `lib/features/app_update/application/apk_update_controller.dart` | Riverpod의 단일 전역 작업, 정책 변경과 다운로드/권한/검증/설치 상태 제어. 예: `startDownload()`, `cancelDownload()`, `install()`, `onResume()`. |
| `lib/features/app_update/presentation/apk_update_panel.dart` | Cupertino·AppTheme 기반 상태/진행·설치 권한 안내 공유 panel과 설정 진입 page. 예: 게이트의 `ApkUpdatePanel(required_update: true)`. |
| `android/app/src/direct/AndroidManifest.xml`, `res/xml/apk_update_paths.xml` | direct 전용 설치 권한, provider·cache/updates 경로만 제공. 예: direct 병합 manifest 검증. |
| `android/app/src/direct/kotlin/com/hspark/shiftmate/MainActivity.kt` | FlutterActivity + direct 전용 MethodChannel lifecycle. 예: native installer 등록 및 cleanUp. |
| `android/app/src/direct/kotlin/com/hspark/shiftmate/ApkUpdateInstaller.kt` | Android PackageManager, StatFs, apksig, SHA-256, FileProvider·시스템 installer 연결. 예: `verifyApk`/ `requestInstall` native 호출. |
| `android/app/src/store/kotlin/com/hspark/shiftmate/MainActivity.kt` | 기존 main Activity 소스를 이동; FlutterActivity만, 설치 bridge 없음. |
| `test/features/app_update/android_apk_update_test.dart` | Flutter test·모의 Dio·가짜 installer·Riverpod의 DTO/캐시/작업/UX 검증. 예: `flutter test --no-pub test/features/app_update`. |
| `artifacts/android_apk_update_qa/runner.dart` | 격리 에뮬레이터 전용 Flutter 진입점. 실제 bridge와 controller/download/UI, 파일 HTTP adapter 및 고정 테스트 정책 사용. APK fixture가 없는 운영 진입점에는 연결되지 않는다. 예: 아래 QA 하네스 빌드. |

```bash
# 빌드4 — 기존 .env 및 Android Naver project property/현재 QA 서명 필요
flutter build apk --release --no-pub --flavor direct --dart-define-from-file=.env --build-name=1.2.0 --build-number=4

# 스토어 변형 빌드/개발 (설치 권한/네이티브 설치기 미포함)
flutter build apk --debug --no-pub --flavor store --dart-define-from-file=.env
```

QA 하네스는 빌드4에 동일 서명의 실제 빌드5 시험 APK를 설치 검증하는 별도 디버그 산출물이다. 이 파일·빌드5 fixture는 운영 또는 사용자에게 배포하지 않는다. `--target=artifacts/android_apk_update_qa/runner.dart`, `--flavor direct --debug --build-name=1.2.0 --build-number=4` 및 fixture 실제 `--dart-define=QA_APK_SIZE=...`, `QA_APK_SHA256=...`, `QA_APK_SIGNER=...`으로 빌드하고, 테스트 에뮬레이터의 app-private cache로 fixture를 전달한다. 실제 외부 HTTPS/운영 정책은 BE Stage 인수 시 검증한다.


## 11. 완료 결과 및 남은 수용 기준 (2026-12-06)

- [x] FE v2 계약·legacy 캐시 fallback/하향 거부·정책 완화, 실제 versionCode 비교, DTO URL/해시 규격, 무인증 요청 등 단위·위젯 테스트.
- [x] 스트리밍/무응답 중 취소·중복 방지, 30x/404/503, 파일 크기·헤더 검증 및 실패 정리, 서명/패키지/버전 오류를 모의로 검증. 실제 native SHA-256 정상·손상 파일 검증.
- [x] 직접 배포 설정 진입 및 필수 게이트(320px/글자 2배), 기존 iOS/Store 위젯 회귀. 최종 전체 Flutter 테스트 781건 통과·기존 1건 skip, 변경 Dart/QA 영역 정적 분석 진단 0건.
- [x] Android direct Release 빌드4/빌드5 QA fixture 및 direct/Store Debug 빌드. 최종 빌드4에 기존 빌드3과 동일한 인증서/패키지 및 더 큰 versionCode를 확인. Store Debug 병합 manifest 및 DEX에 APK 권한/설치 bridge/apksig 없음.
- [x] API34 에뮬레이터: 실제 Release 빌드3→4 설치, 로그인 화면과 운영 기존 정책 HTTP200 확인. 이후 Debug 빌드4 하네스에서 모의 정책/파일 adapter를 사용해 실제 파일 다운로드·서명 검증·미허용 권한 화면·허용 복귀·OS 시스템 설치 승인/취소/재시도·빌드5 설치 및 최초 설치 시각 유지 확인. 설치 완료 뒤 OS Open 버튼으로 새 Release 빌드5를 실행해 로그인 화면 및 정책 HTTP200 재조회 확인.
- [ ] 서버 담당자의 v2 Stage/운영 구현 및 실제 공개 HTTPS GET/리다이렉트·TLS/서버 파일 해시 인수, 서버 응답에 따른 실제 Release 빌드4→새 운영 후보 APK 업데이트 검증.
- [ ] Galaxy A31 Android12 및 API24~25/API26+ 실제 기기 가용 조합, 저장 공간 부족, 앱 강제 종료/회복, 실제 계정 로그인·FCM/로컬 데이터 보존, iOS 실제 Store 실기기 및 Play 정식 배포 검증. 이번 인수는 에뮬레이터/모의 정책·파일 테스트이므로 위 항목 완료를 의미하지 않는다.

최종 배포 후보 파일·서명·SHA-256 및 QA 스크린샷 경로는 [빌드4 출시 검증 기록](releases/1.2.0.md#android-빌드-4-2026-12-06-직접-배포-qa용) 참조. 공개 다운로드 파일 및 운영 정책을 변경하지 않았고 연결된 실제 사용자 Galaxy A31에는 설치하지 않았다.


## 12. Android 실기기 local v0 실행 구성 확인 (2026-12-06)

사용자가 기존 공용 `ShiftMate (debug local update test v0)`로 실행했을 때 Play Store 항목 없음 메시지를 확인했다. no-flavor build는 새 두 변형을 만들어도 오래된 generic `app-debug.apk`를 선택했다. Galaxy A31의 실제 설치 버전 1.0.0+6과 stale APK의 SHA-256이 동일하며 설치 전용 권한이 없었다.

- 기존 설정을 iOS 전용 이름으로 명확화하고 `ShiftMate (Android direct debug local update test v0)`에 `--flavor direct` 및 기존 debug local/호환0 옵션을 지정했다. 현재 Flutter run은 --build-number를 지원하지 않으므로 실행 env의 `ORG_GRADLE_PROJECT_SHIFTMATE_DEBUG_BUILD_NUMBER=6`을 Android Gradle debug variant의 output.versionCode에 적용한다. 일반 Android debug/local에도 direct, Store 검증에는 store를 명시한다. 재실행 전 현재 디버그 세션을 완전히 종료한다. 과거 generic APK는 `build/android/qa/legacy-no-flavor/`에 보존했다.
- Android 실기기의 기존 versionCode는 6이며 이전 QA 빌드4/5보다 높다. 동일 서명 Debug6으로 다시 실행할 수 있도록 했다. 실제 업데이트 대상에는 더 높은 versionCode(최소7)의 승인된 서명 APK가 필요하다. 앱 API 호환 번호 및 iOS 공용 pubspec은 변경하지 않는다.
- 현재 로컬 Mac 서버 IP .100과 GET200 확인. 기존 .93은 연결 timeout. Local API 기본 주소 갱신, 필요 시 Debug compile-time `LOCAL_API_BASE_URL` 지정 가능.
- 서버 로컬 구현 커밋 `08ace92` 및 v2 조회 응답 `NONE/minimum_compatibility_version=0` 확인. 올바른 direct 채널에서는 기존 Play 링크 대신 현재 업데이트 없음이 정상이며 강제 게이트가 뜨지 않는다. 로컬 서버 담당자는 공개 가능한 검증 APK(6보다 높은 build) 및 유효한 v2 APK 정책으로 별도 강제 업데이트를 검증한다. 운영 정책은 변경하지 않는다.

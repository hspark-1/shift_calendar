# 서버 담당자 요청서 — Android 인앱 APK 업데이트 정책 확장

- 작성일: 2026-12-06
- 상태: **FE 구현 완료, 서버 배포 기록상 최신 공개8 및 Stage/운영 정책 배포 완료(2026-12-06 20:45 KST)**. 기존 v2/NONE부터의 구현 및 요청 이력은 아래에 보존한다.
- 대상 저장소: `shift_calendar_server` (Express/TypeScript), 기존 www Nginx APK 직접 다운로드 경로
- FE 연계: [ANDROID_APK_UPDATE_FRONTEND_IMPLEMENTATION_PLAN.md](ANDROID_APK_UPDATE_FRONTEND_IMPLEMENTATION_PLAN.md)
- 신규 출시 기준: [Android versionCode 관리](APP_VERSION_POLICY.md#android-versioncode-관리). 표시용 번호를 분리하더라도 기존 `latest_build_number`와 URL에는 실제 내부 versionCode를 계속 사용한다. FE/BE에 선택 필드 `latest_release_build_number`(APK에서 양의 정수 1~2147483647 또는 생략/null, NONE은 생략/null)가 추가되었다. 기존 필드는 유지한다.
- 요청 목적: Android 직접 배포 빌드4 이후 앱이 로그인 없이 최신 APK 정보를 조회하고, 공식 HTTPS에서 다운로드하여 검증 후 사용자 승인 설치를 진행하도록 기존 앱 버전 정책 API를 확장해 주세요.

## 1. 배경 및 기존 구현 확인

기존 `GET /api/v1/app/version-policy?platform=IOS|ANDROID`는 schema_version=1, minimum_compatibility_version, update_url, message를 반환합니다. 로컬 서버 소스 `src/config/appVersionPolicy.ts`의 `app_version_policies`는 IOS/ANDROID 최소값 2로 설정되어 있으며, 2026-12-06 운영 조회 기록에서도 양 플랫폼 최소 2를 확인했습니다. 기존 Android URL은 `https://play.google.com/store/apps/details?id=com.hspark.shiftmate`, iOS URL은 `https://apps.apple.com/kr/app/id6831957246`입니다.

**현행 정책 정본은 소스 설정 파일입니다.** 과거 전달 문서의 APP_UPDATE_* 환경변수 설정 방식은 현재 사용하지 않습니다. 신규 APK 정책도 소스에서 검토·관리하고 재빌드·배포하는 방식으로 요청합니다. DB/ORM/migration/seed 변경, 토큰 갱신, 사용자 일정 API 수정은 필요 없습니다.

기존 빌드3(1.2.0+3, 호환2)은 schema_version=1 및 Play URL만 파싱합니다. 이 정책을 APK URL로 일괄 교체하거나 schema 2를 기존 요청에 전달하면 구버전이 정책 전체를 거절합니다. 따라서 **신규 직접 배포 채널을 명시한 요청에서만 APK 정책을 반환**해야 합니다.

### 프론트 전달 산출물 (2026-12-06)

| 항목 | 빌드4 QA 값 |
|---|---|
| 파일 | `build/android/releases/1.2.0-4/ShiftMate-1.2.0-4-android.apk` |
| versionName / versionCode / 호환 번호 | `1.2.0` / `4` / `2` |
| package | `com.hspark.shiftmate` |
| size (bytes) | `65577786` |
| SHA-256 | `4dddf64be2031e85a4e5da6195f1d07e06228ad5c319c35ce7c69423dab928d6` |
| 서명 인증서 SHA-256 (기존 QA Debug 서명) | `7a037ff5fa6ba80c20f4af898af745d5fd7c4b6870f19ab2a0a936032b23dfa4` |
| 사용자 승인 배포 후보 URL(미공개) | `https://www.shiftmate.co.kr/download/ShiftMate-1.2.0-4-android.apk` |

API34 에뮬레이터에 빌드3→빌드4 설치 및 동일 인증서·기존 최초 설치 시각 유지 확인. 별도 빌드4 Debug 하네스와 동일 소스 빌드5 fixture를 이용한 실제 APK 무결성 검사, Android 사용자 O/S 설치 화면·권한 설정·취소·재시도·versionCode5 설치 검증까지 완료했습니다. **실제 서버 v2 및 공개 HTTPS 다운로드 연동은 아직 미수행입니다.** 빌드5 QA fixture를 최신 운영 파일로 제공하지 말고 초기 NONE 정책과 새 정식 인수 APK만 사용해 주세요.

## 2. REST API 계약

```http
GET /api/v1/app/version-policy?platform=ANDROID&update_channel=APK
```

- 기존 path·인증 없음 유지. `platform` 필수 단일 문자열 IOS 또는 ANDROID. `update_channel` 생략 시 기존 동작, 값이 있으면 ANDROID의 정확한 단일 문자열 APK만 허용. 빈 값, 배열/객체/중복, 미지원 값, IOS+APK 요청은 400.
- 구버전/Play/iOS의 기존 요청(`update_channel` 미지정)에는 schema 1 및 기존 필드/URL/최소값을 변경 없이 제공합니다. 별도 직접 배포 정책을 추가하고 최소값을 독립 관리합니다. 일반 일정/인증 API의 접근 권한을 이 query로 제어하지 않습니다.
- 아래는 **빌드5 출시 후 응답의 예시**이며 해시/서명/크기/버전은 모두 테스트용 가상 값입니다. 실제 APK에서 추출한 값으로 전부 대체하고 공개 다운로드 확인 후 사용해야 합니다.

```json
{
  "success": true,
  "data": {
    "schema_version": 2,
    "platform": "ANDROID",
    "minimum_compatibility_version": 2,
    "latest_compatibility_version": 2,
    "latest_version": "1.3.0",
    "latest_build_number": 5,
    "update_method": "APK",
    "update_url": "https://www.shiftmate.co.kr/download/ShiftMate-1.3.0-5-android.apk",
    "apk_size_bytes": 65000000,
    "apk_sha256": "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
    "apk_package_name": "com.hspark.shiftmate",
    "apk_signing_certificate_sha256": "bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb",
    "message": "안정적인 서비스 이용을 위해 최신 앱으로 업데이트해 주세요."
  }
}
```

초기 배포·긴급 중지용 정상 응답(신규 채널에만 적용, APK 정보 없음):

```json
{
  "success": true,
  "data": {
    "schema_version": 2,
    "platform": "ANDROID",
    "minimum_compatibility_version": 0,
    "latest_compatibility_version": null,
    "latest_version": null,
    "latest_build_number": null,
    "update_method": "NONE",
    "update_url": null,
    "apk_size_bytes": null,
    "apk_sha256": null,
    "apk_package_name": null,
    "apk_signing_certificate_sha256": null,
    "message": "현재 제공되는 업데이트가 없습니다."
  }
}
```

### 필드 검증

| 필드 | 값/검증 |
|---|---|
| `schema_version` | v2 채널에서 정수 2, legacy에서 1 |
| `platform` | v2는 ANDROID 고정 |
| `minimum_compatibility_version` | 정수 0~2147483647. 앱 번호 < 최소값만 차단하며 앱 번호 ≥ 최소값은 허용. NONE은 0 고정 |
| `latest_compatibility_version` | APK의 실제 내부 API 호환 번호(정수 0~2147483647), 최소값 이상. NONE은 null |
| `latest_version` | APK의 실제 versionName, 현재 파일명 규칙에 맞춘 X.Y.Z(각 숫자 0 또는 leading zero 없는 양의 정수). NONE은 null |
| `latest_build_number` | 실제 Android versionCode 정수 1~2147483647, 새 배포 시 이전보다 크게 지정. NONE은 null |
| `latest_release_build_number` | 선택 표시 번호 정수 1~2147483647, 버전 변경 시 1부터 시작 가능. 생략/null은 실제 versionCode 표시. NONE은 생략/null |
| `update_method` | APK 또는 NONE. v1에는 이 필드를 추가하지 않음 |
| `update_url` | APK 방식의 정확한 HTTPS URL(아래 허용목록), NONE은 null |
| `apk_size_bytes` | 최종 파일의 바이트 수, 양의 정수, FE/BE 공통 제안 상한 536870912(512 MiB). NONE은 null |
| `apk_sha256` | 최종 서명된 APK 전체 SHA-256, 콜론 없는 소문자 hex 64자리. NONE은 null |
| `apk_package_name` | `com.hspark.shiftmate` 정확히 일치. NONE은 null |
| `apk_signing_certificate_sha256` | 실제 APK 단일 signer 인증서 SHA-256, 콜론 없는 소문자 hex 64자리. NONE은 null. 서명 값은 매 APK와 검증된 기존 배포 키에 대조 |
| `message` | trim 후 비어 있지 않은 문자열, 최대 300자(기존 검증 기준 유지) |

기존 v2 필드는 모두 필수 존재하며 신규 `latest_release_build_number`만 선택입니다. APK에서는 기존 메타데이터 전부 non-null, NONE에서는 기존 nullable 필드 모두 null이어야 합니다. 표시 버전 및 빌드 번호와 API 호환 번호는 서로 자동 연동하지 않습니다. 예시에서 최소2/최신호환2는 기존 빌드4를 차단하지 않고 최신 빌드가 존재함을 알려 줍니다. 호환3을 지원하는 APK가 실제 출시된 후에만 최신호환3/최소3 정책 인상을 검토합니다. 서버에서 최신 값을 디렉터리 이름 또는 문자열 정렬로 자동 선택하지 않고 검증된 메타데이터 한 건을 명시적으로 선택합니다.

### URL 허용목록

- 정확하게 `https://www.shiftmate.co.kr/download/ShiftMate-X.Y.Z-N-android.apk` 형태만 허용. X.Y.Z와 N은 정책의 latest_version, latest_build_number와 정확하게 일치해야 합니다. 임의 다른 호스트/하위 도메인·HTTP·사용자 정보·fragment·query·명시적 포트·경로 탐색·불필요한 percent encoding·redirect는 거절합니다. 대상은 기존 Nginx 파일명 제약에도 맞아야 합니다. FE·BE 같은 규칙 및 거부 테스트를 사용합니다.
- APK 파일명/URL은 최신 정책에서 동적으로 제공하므로 앱 재빌드 없이 변경할 수 있습니다. 동일 파일명으로 내용 덮어쓰기 금지. 서버는 요청 query의 URL을 받거나, 클라이언트 지정 URL을 대신 조회하지 않습니다.
- 서명은 Android에 설치된 동일 앱과 호환해야 하며 SHA-256은 전송 무결성 확인용입니다. 인증서 검증을 대체하지 않습니다. Debug 인증서는 QA 전용이며 키 교체는 별도 승인/인수합니다.

## 3. Express 구현 파일과 처리 규칙

```text
Router (platform/update_channel 검증, public)
 → validateRequestMiddleware → AppVersionPolicyController
 → AppVersionPolicyService (설정과 계약 검증)
 → appVersionPolicy.ts (불변 소스 설정)
 → 기존 success/error 응답
```

| 기존 파일 | 요청 내용 |
|---|---|
| `src/config/appVersionPolicy.ts` | legacy 정책 그대로 유지, APK 전용 불변 설정/타입 추가. 초기 NONE/최소0. 정책은 URL/버전/키 지문/크기/해시를 한 번에 바꾸는 원자적 릴리스 단위 |
| `src/services/appVersionPolicyService.ts` | v1/v2 타입 분리 및 검증, 채널별 정책 선택, 앱 시작 시 새 설정도 검증. 기존 v1 함수·검증 유지 |
| `src/routes/appVersionPolicyRoutes.ts` | express-validator로 선택 query와 platform 조합 검증, route/path/인증 제외 유지 |
| `src/controllers/appVersionPolicyController.ts` | 검증된 채널에 맞는 schema 응답, no-store, 기존 에러/요청 추적 규칙 |
| `src/routes/index.ts`, `src/index.ts` | 기존 mount/시작 검증 유지, 필요할 때 최소 변경 |
| `src/openapi/appVersionPolicyOpenApi.json`, `src/openapi.ts` | query, v1/v2 응답 구별(oneOf 등), APK/NONE nullable와 예시, 헤더·오류 계약 반영 |
| `test/appVersionPolicy.test.cjs` | 기존 테스트 유지, APK 정책/HTTP/구버전/에러·초기화·DB 미접근·OpenAPI 회귀 추가 |
| 서버 `_docs/PROJECT_CONTEXT.md`, `APP_VERSION_POLICY.md`, `DECISIONS.md`, `WORKLOG.md` | 최종 계약, 파일 역할·사용 예, 배포/롤백 및 결과 반영 |

| HTTP | 규칙 |
|---|---|
| 200 | 기존 `{ "success": true, "data": {...} }`; v1 및 v2 APK/NONE |
| 400 | 기존 `VALIDATION_ERROR`; 잘못된 platform/channel 조합·형식 |
| 503 | 기존 `APP_VERSION_POLICY_UNAVAILABLE`; 런타임 설정 오류, 안전한 공통 문구·request_id |

- 200/400/503 모두 `Cache-Control: no-store`, 기존 `X-Request-ID` 및 오류 형식 유지. 정책 endpoint에서 redirect·로그인 요청·JWT refresh·개인 정보 응답 없음.
- 설정 오류는 기존 `AppVersionPolicyConfigurationError`와 `configuration_field` 로깅 규칙을 따른다. 설정의 값 원문, 인증 토큰/비밀키/개인 정보 기록 금지. 시작 시 잘못된 설정을 거절하며 CI의 검증으로 배포 전 방지한다.
- DB 접근/DDL/트랜잭션/마이그레이션 없음. 새로운 환경변수도 요청하지 않음(기존 APP_UPDATE_* 무시 정책 유지). 로컬/Stage/운영에 동일 서버 바이너리를 적용한 경우 동일 정책이므로 격리된 QA/Stage 테스트 구성 또는 별도 검토된 이미지로 실험하고, 테스트 APK 정책을 운영 이미지에 반영하지 않는다.
- Nginx/프록시에서 query 문자열을 전달하고 정책 응답을 캐시하지 않는지 확인. 인증 없는 공개 endpoint이지만 주소나 파일 선택을 임의 입력으로 받아 변경하는 관리 API는 추가하지 않는다.

## 4. Nginx 및 APK 릴리스 운영 요청

2026-12-03 적용 확인 기록상 www vhost는 `/download/ShiftMate-X.Y.Z-N-android.apk` 형식만 허용하고 GET/HEAD 제한, no-store, nosniff, 심볼릭 링크 차단, autoindex off, 다운로드 attachment를 제공하고 있습니다. [기존 배포 기록](releases/1.2.0.md#https-직접-다운로드-준비-2026-12-03) 기준으로 재사용하고, 실제 현재 설정/파일 권한과 파일 경로를 서버 담당자가 확인해 주세요. 새 다운로드 서버나 API 프록시 스트리밍 endpoint를 만들 필요는 없습니다.

**새 APK 하나를 배포할 때마다:**

1. FE 배포 산출물(직접 배포용 전체 단일 APK, split 단독 파일/AAB 제외), applicationId/versionName/versionCode/API 호환 번호, 서명 지문·해시·바이트 수 수령. 기존 사용자가 업데이트할 수 있는 서명인지 비교. `apksigner verify --verbose --print-certs <APK>`, `sha256sum <APK>`, `stat -c %s <APK>` 등으로 최종 APK의 서명/해시/크기를 확인하고 APK manifest에서 패키지·빌드를 확인(호환 번호는 FE 빌드 증빙을 대조).
2. 기존 웹 루트와 root 관리 정책에 따라 새 파일명으로 공개. 기존 파일을 덮어쓰거나 다운로드 URL을 redirect하지 않음. 업로드가 완료된 파일만 공개되도록 준비·해시 대조 후 이동. 서명 개인키·키스토어·서버 비밀값은 APK/웹 디렉터리에 포함하지 않음. 기존 앱의 클라이언트 설정과 민감정보 노출 여부는 출시 인수에서 검토.
3. 외부에서 HTTPS HEAD 200, MIME `application/vnd.android.package-archive`, 정확한 크기/파일명, no-store/nosniff 및 redirect 없음 확인. 서버 외부 네트워크에서 전체 GET 파일을 다운로드하여 SHA-256·길이·APK 서명을 원본과 재차 대조. 목록/제한 외 파일 요청 거절 및 기존 지원/개인정보 페이지와 Stage/운영 API health 회귀 확인. HEAD 결과만으로 해시 검증 완료라고 하지 않음.
4. 공개 파일 검증이 끝난 후 소스 정책의 APK 메타데이터 전체를 한 번에 변경하여 검토 및 테스트·빌드·배포. 동일 파일명 해시를 변경하지 않음. 최소 호환 번호 인상은 별도 출시 승인에서 적용.
5. 응답과 공개 파일/서명, 다운로드 요청 오류/용량 관련 로그 및 앱 사용자 승인 인수 결과 확인. 기존 파일 보존 기간은 운영 담당자가 정하고, 정책이 가리키거나 구버전 사용자가 전환 중인 파일은 예고 없이 제거하지 않음.

## 5. 개발·배포 테스트 및 완료 기준

- [ ] 기존 iOS·Android v1 요청의 schema/응답/최소값/Store URL이 회귀 없이 동일; 기존 빌드3에서 조회 성공.
- [ ] Android v2 APK/NONE 응답의 타입/필수 필드·검증·URL/해시/크기/빌드/호환 번호 경계 테스트(이상값 거절).
- [ ] 잘못된 platform/채널/중복/객체/배열 400, 잘못된 설정 시작 실패 및 안전한 503, 모든 응답 no-store/request ID, env 무시·DB 미접근.
- [ ] OpenAPI 공개 GET/기존 및 신규 query·응답 스키마/오류/예시 반영. `npm run build`, `node --test test/appVersionPolicy.test.cjs` 및 기존 서버 회귀 테스트·lint 수행(실제 서버 스크립트 확인).
- [ ] Stage/격리 환경에서 v2 NONE → APK(최소2/최신5, 호환2) → 최소값 완화/NONE(0) 순으로 실제 HTTP 확인; 이 테스트에서 운영 최소값 인상 없음.
- [ ] APK 공개 전체 다운로드 및 SHA-256/크기/패키지·서명·빌드 일치, HTTPS/경로 제한 확인, 다른 웹/API health 유지.
- [ ] FE 빌드4→5 실기기 설치 및 데이터 유지 확인, iOS/Play/구 빌드 회귀, 서버 설정과 FE DTO 합의.
- [ ] 정책 변경/롤백 기록, 서버 문서와 테스트 결과를 회신. 실제 운영 활성화 여부를 별도로 명시.

확인할 요청 예(운영 조회는 배포 담당자가 실행):

```http
GET /api/v1/app/version-policy?platform=IOS
GET /api/v1/app/version-policy?platform=ANDROID
GET /api/v1/app/version-policy?platform=ANDROID&update_channel=APK
GET /api/v1/app/version-policy?platform=IOS&update_channel=APK
```

## 6. FE/BE 합동 배포 순서와 롤백

| 단계 | 서버 | 프론트/운영 |
|---|---|---|
| 1: 계약 배포 | v1 변경 없음, v2 NONE/최소0 제공 | 빌드4 개발, v1 서버 fallback 테스트 |
| 2: 부트스트랩 | 기존 정책 유지, 빌드4 공개 경로 검증 | 동일 QA 서명 빌드4/호환2 수동 설치 |
| 3: 인수 | 격리 QA v2에 실제 빌드5 정보(최소2) 등록 | 빌드4→5 선택 업데이트 및 격리 필수 업데이트 QA |
| 4: 출시 | 승인된 신 APK 공개·검증 후 v2 APK 활성, 최소값은 먼저 검증된 값(2 이하) | 공식 배포·실제 사용자 대상 업데이트 검증 |
| 5: 이후 호환성 변경 | 신규 규격 지원 앱이 설치 가능하고 레거시 사용자의 이동/지원 종료가 확인된 후 APK 채널 최소값 인상 검토 | 강제 업데이트 확인, iOS 및 legacy는 독립 출시 절차 |

- 직접 배포 빌드4 미만에는 인앱 APK 기능이 없습니다. 기존 빌드3을 내려받은 사용자에게는 공식 수동 설치 경로로 빌드4 이상 전환을 안내해야 합니다. legacy v1 Android URL은 구버전 때문에 변경하지 않습니다. legacy 정책을 그대로 두는 것만으로 구 API 호환성이 유지되는 것은 아니므로, 구 API 자체를 막거나 제거하기 전에 전환/지원 종료를 합의해야 합니다.
- **정책 롤백**: 해당 APK 채널의 최소값을 이전 허용값(또는 NONE/0)으로 낮춘 정상 schema 2 응답을 먼저 배포·확인해 클라이언트의 차단 캐시를 해제합니다. 새 다운로드를 막으려면 NONE으로 전환 후 문제 파일 회수. v1으로만 회귀하거나 endpoint부터 제거하면 이미 차단된 클라이언트가 풀리지 않을 수 있습니다. iOS/기존 Store 정책은 불필요하게 변경하지 않습니다.
- **파일/빌드 롤백**: 잘못된 APK 파일만 광고 중지 후 격리, 기존 지원/개인정보/API 경로 유지. 이미 더 높은 빌드가 설치된 사용자는 강제 다운그레이드나 앱 삭제 대신 같은 신뢰 서명과 더 높은 build-number의 수정 APK로 복구합니다. API 호환성 자체를 되돌리는 경우 서버 기능과 최소값을 함께 검토합니다.
- **Behavior change(예정)**: 새로운 direct 채널을 선택한 Android만 APK 업데이트 메타데이터를 받습니다. 기존 요청 계약·인증/DB는 그대로입니다.

## 7. 서버 담당자 회신 요청 양식

```text
작업 상태: 구현/Stage 검증/운영 배포 여부를 각각 명시
커밋/PR:
변경 파일 및 정책 정본:
v1 IOS/ANDROID 실제 응답(기존과 동일 여부):
v2 NONE / APK 실제 응답 및 HTTP/헤더:
APK 실제 versionName, versionCode, 호환 번호, package:
APK SHA-256 / 서명 인증서 SHA-256 / bytes / 공개 HTTPS URL:
전체 외부 GET 해시·서명 일치 여부:
Swagger/테스트/lint 결과:
Nginx 및 기존 health 회귀:
Stage/운영 활성 상태와 최소 호환 번호:
롤백 검증 결과(정상 v2 NONE/0 또는 이전 허용값):
남은 제약/FE 전달 사항:
```

참고: [Android 직접 배포](https://developer.android.com/distribute/marketing-tools/alternative-distribution), [앱 서명](https://developer.android.com/studio/publish/app-signing). 이 요청서의 v2 계약을 FE에 구현했습니다. 서버 repository/운영 정책·DNS/파일·DB는 프론트 작업에서 변경하지 않았으므로, 서버 담당자는 구현·검증 및 결과 회신을 진행해 주세요.


## 8. 로컬 실기기 테스트 보완 (2026-12-06)

로컬 서버 커밋 `08ace92`와 공개 API 응답 확인 결과 일반 ANDROID는 schema1/min2/Google Play URL, `platform=ANDROID&update_channel=APK`는 schema2/NONE/min0입니다. 이 초기 비활성 정책은 의도한 동작입니다. 프론트의 `ShiftMate (Android direct debug local update test v0)` 구성은 현재 설치에 맞춰 Android Debug versionCode6(실행 env Gradle property), API 호환번호0을 사용합니다.

강제 업데이트를 테스트하려면 로컬 서버의 별도 테스트 정책에서 실제 공개 HTTPS 다운로드로 검증된 동일 서명 APK(설치 버전6보다 높은 versionCode)와 정상 메타데이터, 최소 호환 번호1 이상을 적용해 주세요. `NONE`의 최소값만 양수로 변경해서는 안 됩니다. 지난 빌드4/QA 빌드5는 이미 versionCode6인 실기기에 설치하는 다운그레이드 대상이 아닙니다. 운영 정책 또는 사용자 데이터를 변경하거나 시험용 fixture를 운영 최신 APK로 배포하지 않습니다.


## 9. 실제 빌드7 QA 전달값 (2026-12-06)

사용자 요청에 따라 **빌드7 APK를 생성·검증**했습니다. 실제 실기기 빌드6이 foreground에 있고, 로컬 v2 서버의 최소1 및 기존 대상 빌드3 응답에서 강제 업데이트 화면('설치 가능한 새 버전이 아직 제공되지 않았어요')을 확인했습니다. 최소값1은 유지하고 새 APK가 공개된 뒤 아래 실제 값으로 전체 정책을 교체해 주세요. 서버용 JSON 파일은 `build/android/releases/1.2.0-7/android-apk-qa-policy.json`입니다.

- 실제 파일: `build/android/releases/1.2.0-7/ShiftMate-1.2.0-7-android.apk`
- URL은 생성 당시 HEAD 404이므로 공개 이후 전체 GET SHA-256/크기/서명 재검증 전에는 활성화하지 않습니다.
- 빌드7 Release/호환2/현재 실기기 동일 QA 서명. 사용자 기기는 기존 Debug6/호환0을 유지합니다. Release 업데이트 후에는 기존 앱 설정에 따라 운영 API로 재실행됩니다.

```json
{
  "minimum_compatibility_version": 1,
  "latest_compatibility_version": 2,
  "latest_version": "1.2.0",
  "latest_build_number": 7,
  "update_method": "APK",
  "update_url": "https://www.shiftmate.co.kr/download/ShiftMate-1.2.0-7-android.apk",
  "apk_size_bytes": 65577782,
  "apk_sha256": "0b20c41b918aca465d170631069278563647a278201224fb7f1d0d84d48e0f34",
  "apk_package_name": "com.hspark.shiftmate",
  "apk_signing_certificate_sha256": "7a037ff5fa6ba80c20f4af898af745d5fd7c4b6870f19ab2a0a936032b23dfa4",
  "message": "안정적인 서비스 이용을 위해 최신 앱으로 업데이트해 주세요."
}
```

이 요청의 **빌드7 공개 업로드와 정책 갱신은 아직 미수행**입니다. 빌드5 시험 fixture가 아닌 위 실제 빌드7 파일을 사용합니다.


## 10. 빌드6 호환1과 빌드7 호환2 강제 업데이트 QA

사용자 요청으로 Android 테스트용 Release6의 내장 API 호환 번호를1로 변경해 새로 빌드했습니다(에뮬레이터 실제 runtime 확인). 기존 Release7은 호환2이며 공개 다운로드 전체 SHA-256이 기존 원본과 동일합니다. 사용자 확인 iOS App Store 1.2.0(2) 역시 호환2입니다.

- 초기 설치용 APK: `build/android/releases/1.2.0-6/ShiftMate-1.2.0-6-android.apk` (이전 호환2 빌드6은 `1.2.0-6-compat2/`에만 보존).
- 업데이트 대상: 이전에 공개한 `ShiftMate-1.2.0-7-android.apk` 변경 없음.
- 6→7 강제 업데이트 검증에서는 **Android direct 채널의 최소 호환 번호를2**로 설정하고 실제 공개 최신7/호환2를 제공합니다. 최소1이면 최신 기능 안내(선택 업데이트)만 가능하며 강제 차단은 되지 않습니다.
- 새 전달용 JSON `build/android/releases/1.2.0-7/android-apk-qa-policy-min2.json`에 검증된 공개 최신7 값 및 minimum=2가 포함됩니다. 기존 min1 JSON과 iOS/legacy 정책은 보존했습니다. 실제 서버 정책 변경 또는 6 APK 공개 업로드는 아직 수행하지 않았습니다.

## 11. Android 빌드8 전달값

2026-12-06 사용자 요청으로 표시용 빌드 번호 분리 구현을 포함한 1.2.0(8)/실제 versionCode8/표시 번호8/호환2 APK를 로컬 생성했습니다. [출시 기록](releases/1.2.0.md#android-빌드-8-2026-12-06).

- 파일: `build/android/releases/1.2.0-8/ShiftMate-1.2.0-8-android.apk`, 65,577,782 bytes, SHA-256 `0507793ce44045a5b54e679cd97d5e8eb7e9596f2e6c1260c26dcb538a3bd554`, 기존7과 동일 signer.
- `build/android/releases/1.2.0-8/android-apk-policy-candidate.json`에 실제 신규 APK 값, 최소2·최신호환2 및 `latest_release_build_number: 8`을 기록했습니다. 표시 번호는 FE 빌드 define과 일치합니다.
- 공개 다운로드 예정 URL: `https://www.shiftmate.co.kr/download/ShiftMate-1.2.0-8-android.apk`. 이번 작업에서는 업로드/전체 외부 GET/서버 정책 반영을 하지 않았습니다. 기존 공개7 정책 및 파일을 유지하고, 신규 파일의 공개 검증과 출시 승인 후에만 후보값을 적용합니다.

- **후속 배포 기록 대조**: 서버 develop `c896042` 및 `52c7452`는 승인된 APK 공개, 전체 GET·SHA/크기/서명 일치와 최신8/표시8/최소·최신호환2의 Stage·운영 HTTP 검증(20:45 KST)을 기록합니다. 위 JSON은 현재 적용된 파일·정책과 동일하며, 실기기 업데이트 인수는 별도입니다. [서버 버전 정책](../../shift_calendar_server/_docs/APP_VERSION_POLICY.md).

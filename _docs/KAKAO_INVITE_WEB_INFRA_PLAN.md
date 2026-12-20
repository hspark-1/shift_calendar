# 카카오톡 초대 Phase 3 웹·인프라 작업 계획

2026-12-14 · 구현 계획

카카오톡에서 ShiftMate 앱을 열지 못했을 때 웹에서 초대 상태를 확인하고, 사용자가 앱 열기 또는 설치를 직접 선택할 수 있게 한다. Stage에서 먼저 웹과 앱 연결 파일을 검증한 뒤 Phase 4에 링크 계약을 인계한다. 운영 웹과 API는 신규 앱 출시 전에 준비하고, 실제 카카오톡 초대 발송은 Phase 5 통합 검증을 거쳐 Phase 6에서 시작한다.

Android 1.4.0(내부 빌드 11)의 서버 반영은 진행 중인 별도 출시 작업이다. Phase 3의 웹 개발은 바로 시작하고, 다운로드 안내는 배포 정책 API가 반환하는 버전과 공식 APK URL을 표시한다. Phase 3 인수에서는 화면과 다운로드 링크가 서로 일치하는지 확인한다.

## 1. 확인한 기준

활성 Nginx·Alloy 배치, Stage 웹 후보, 공개 조회 경로와 HTTP 응답은 [스텝 1 환경 확인 및 공개 조회 계약안](KAKAO_INVITE_WEB_STEP1.md)을 참조한다.

| 영역 | 확인 결과 |
|---|---|
| 공개 웹 | `www.shiftmate.co.kr`의 `/support`, `/privacy`, `/support-board-terms`는 HTTPS 200이었다. `/download`, 합성 토큰으로 요청한 `/invite/{token}`, 두 `/.well-known/` 경로는 404였다. 기존 vhost와 파일 배치 방식은 [웹 배포 가이드](app_store_web/DEPLOY_GUIDE.md)를 따른다. |
| APK 배포 | 기존 버전별 APK 다운로드 경로와 `GET /api/v1/app/version-policy?platform=ANDROID&update_channel=APK`의 schema 2 계약을 재사용한다. 정책 API가 게시한 버전·크기·URL이 설치 안내의 기준이다. [기존 APK 경로 규칙](releases/1.2.0.md) · [1.4.0 빌드](releases/1.4.0.md) |
| Android 앱 | 배포 패키지는 `com.hspark.shiftmate`다. 기존 출시 APK 두 개의 서명 인증서 SHA-256은 같았고 인증서 DN은 `CN=Android Debug`였다. 운영 `assetlinks.json`에는 초대 지원용 배포 APK를 `apksigner`로 확인한 지문을 사용한다. [Gradle 설정](../android/app/build.gradle.kts) |
| iOS 앱 | 내보낸 1.4.0 App Store IPA에서 앱 식별자 `65S23F4TQL.com.hspark.shiftmate`를 확인했다. 이후 Runner 소스에 `applinks:www.shiftmate.co.kr`을 등록했으며, 해당 권한이 포함된 빌드의 실제 Universal Link 동작은 실기기 인수에서 확인한다. 기획서의 App Store URL은 `https://apps.apple.com/kr/app/id6831957246`이며 최초 공개 조회는 429였다. [Runner 권한](../ios/Runner/Runner.entitlements) |
| Phase 2 | 인접 서버의 확인한 작업 트리에는 기존 계정 지정 그룹 초대 라우트가 있다. 공통 링크 초대 및 웹 공개 검증의 구현·배포 근거는 확인하지 못했다. Phase 2와 공개 상태 조회 계약을 먼저 고정한다. [그룹 라우트](../../shift_calendar_server/src/routes/groupRoutes.ts) · [서버 스키마](../../shift_calendar_server/schema.drawio) |
| 로그 | Express의 `morgan` `safe-path`는 쿼리를 제거하지만 일반 경로는 그대로 기록한다. Stage·운영 설정에 `API_RAW_PAYLOAD_LOG_ENABLED=true`가 있으며, 현재 원본 본문 저장은 푸시 설정과 근무 타입의 제한된 허용 목록을 사용한다. 배포된 Nginx 설정, Alloy 수집 대상 및 Stage 웹 호스트는 구현 착수 시 확인한다. [요청 로거](../../shift_calendar_server/src/index.ts) · [본문 로거](../../shift_calendar_server/src/middlewares/rawHttpPayloadLog.ts) |

## 2. 경로와 동작

아래 경로와 공개 상태 응답은 구현 제안이다. 운영의 공유 URL은 `https://www.shiftmate.co.kr/invite/{token}`을 기준으로 한다. Stage는 확인된 별도 HTTPS 웹 호스트와 Stage API를 연결한다.

| 경로 | 역할과 작업 |
|---|---|
| `GET /invite/{token}` | 친구·그룹 공통 안내 HTML을 제공한다. 유효한 응답에 한해 ‘친구 초대’ 또는 ‘그룹 초대’를 표시한다. iOS는 App Store, Android는 `/download`, PC·Mac은 휴대폰 카카오톡에서 초대 메시지를 다시 여는 안내를 제공한다. 웹뷰에서 앱이 열리지 않으면 외부 브라우저로 여는 방법을 보여준다. 설치 안내에는 기존 카카오톡 메시지의 초대 버튼을 다시 누르는 절차를 넣는다. |
| `POST /invitation-status` | 같은 origin의 공개 상태 조회 경로 제안. 토큰을 JSON 본문으로 받고 환경에 맞는 Phase 2 검증기로 연결한다. 유효 시 `invite_type`만 반환한다. 형식 오류·미등록·만료·폐기·횟수 소진은 동일한 ‘이 초대 링크를 사용할 수 없어요’로 표시하고, `429`와 일시 장애는 다시 확인할 수 있는 상태로 분리한다. 조회에는 작은 본문 제한과 요청 제한을 적용한다. 조회·미리보기로 사용 횟수나 친구·그룹 상태가 바뀌는 일이 없어야 한다. |
| `GET /download` | Android 설치 안내 HTML을 제공한다. `/download/release`에서 받은 최신 버전·크기·APK URL을 표시하고 사용자가 버튼을 누르면 다운로드한다. 외부 앱 설치 권한은 Android에서 요구할 때 브라우저 또는 파일 앱별로 허용하는 절차를 안내한다. 배포 정보가 없거나 응답 형식·파일 URL 검증에 실패하면 다운로드 버튼 대신 다시 확인을 제공한다. |
| `GET /download/release` | 기존 공개 APK 정책에 연결하는 같은 origin의 고정 프록시 경로 제안. 환경별 업스트림과 `platform=ANDROID&update_channel=APK`를 고정한다. 웹에서는 `schema_version=2`, `update_method=APK`, 정확한 공식 HTTPS APK URL을 확인한다. URL은 버전·내부 번호와 일치하고 쿼리·프래그먼트 없이 기존 www 파일 경로를 사용한다. `latest_release_build_number`는 표시용으로만 사용한다. |
| `/download/ShiftMate-X.Y.Z-N-android.apk` | 기존 APK 파일 응답을 재사용한다. `/download`와 `/download/release`는 exact location으로 추가해 버전별 파일 규칙과 충돌을 막는다. APK 게시와 정책 전환은 기존 출시 절차를 따르므로, 이후 새 버전은 웹 수정 없이 안내에 반영된다. |
| `/assets/kakao/friend-invite.png`, `/assets/kakao/group-invite.png` | 브랜드 색상과 ShiftMate 로고를 사용하는 친구·그룹 이미지 두 종을 HTTPS 200·`image/png`로 제공한다. 인물·일정 예시는 가상 데이터로 제작한다. 실제 이미지 크기와 크롭은 카카오 템플릿 미리보기·발송에서 확정한다. 변경 시 새 URL을 부여해 기존 메시지와 캐시의 이미지 호환성을 관리한다. [카카오 공유 FAQ](https://developers.kakao.com/docs/latest/ko/kakaotalk-share/faq) |
| `/.well-known/assetlinks.json`, `/.well-known/apple-app-site-association` | 각 연결 호스트에서 exact location으로 JSON을 제공한다. HTTPS GET 200, `Content-Type: application/json`, 리다이렉트 없는 공개 접근을 검증한다. 파일 이름은 `apple-app-site-association`으로 유지한다. [Android 웹사이트 연결](https://developer.android.com/training/app-links/configure-assetlinks) · [Apple Associated Domains](https://developer.apple.com/documentation/xcode/supporting-associated-domains) |

초대 페이지와 상태 응답에는 `Cache-Control: no-store`, `Referrer-Policy: no-referrer`, `X-Robots-Tag: noindex, nofollow`를 적용하고 오류 응답에도 확인한다. 자산과 상태 조회는 자체 origin에서 제공할 수 있도록 CSP를 구성한다. 초대자 이름·연락처·그룹명·구성원·일정은 웹 공개 응답에 포함하지 않는다. 토큰은 외부 링크, 다운로드 URL, 웹 저장소와 추적 스크립트에 전달하지 않는다. 공개 조회의 오류 문구는 서버 응답 본문을 직접 삽입하지 않고 사람이 읽을 수 있는 고정 문구로 표시한다.

## 3. 플랫폼 연결과 Phase 4 인계

- **Android** — Phase 1에서 카카오 콘솔의 자체 `/download` URL 저장과 실제 미설치 갤럭시의 이동을 확인한다. 성공하면 카카오 네이티브 실행 링크를 우선 사용하고, 실패하면 모바일 웹 링크에 공식 초대 HTTPS URL을 지정한다. App Links는 일반 HTTPS 공유와 웹 폴백에도 적용한다. Phase 3에서 `assetlinks.json`을 준비하고 환경별 APK 서명 지문을 적용한다. Phase 4에서 배포 variant의 `MainActivity`에 `autoVerify` 및 `/invite/` 범위 필터를 추가한다. 초대 지원 빌드의 지문이 기존 공개 APK와 달라지면 운영 등록 전 업데이트 호환성을 확인한다. Stage용 서명은 Stage 웹에만 등록하며, 운영 앱과 Stage 앱이 각각의 초대 환경을 검증한다. [카카오 플랫폼 설정](https://developers.kakao.com/docs/latest/ko/app-setting/app) · [Android App Links 필터](https://developer.android.com/training/app-links/add-applinks)
- **iOS** — AASA는 `applinks`의 대상 앱과 `/invite/*` 범위를 지정한다. Phase 4에서 Runner에 환경별 `applinks:` 도메인과 배포 프로파일을 연결한다. Safari에서는 같은 호스트의 Universal Link를 다시 눌러도 웹에 머물 수 있으므로 ‘앱 열기’ 버튼은 ShiftMate가 관리하는 별도 연결 서브도메인의 HTTPS 링크로 검증한다. 해당 호스트에도 자체 AASA·TLS·로그 정책을 적용하고, 앱이 열리지 않을 때는 웹 안내로 돌아갈 수 있게 한다. 서브도메인과 실제 카카오 인앱 브라우저 동작은 Stage에서 확정한다. iOS 설치 버튼은 고정 App Store 링크를 사용한다. [Apple Universal Links 진단](https://developer.apple.com/documentation/technotes/tn3155-debugging-universal-links)
- **공통 인계** — 환경별 웹 호스트·APK 서명·iOS 앱 식별자, `/invite/{token}` 형식, 토큰 문자·길이, 카카오 실행 인자 `action=invite`와 `invite_token`, 웹 폴백과 앱 열기 동작을 Phase 4 작업에 넘긴다. Flutter는 최초·재진입 링크를 한 처리부에 연결해 로그인·가입 완료 뒤 서버 검증을 이어간다. 카카오 로그인 콜백과 앱 링크 등록은 별도 필터로 검증한다. [기획서와 연결되는 앱 인증 흐름](PROJECT_CONTEXT.md#카카오-인증-및-프로필-저장-흐름)

## 4. Nginx와 관측

1. 현행 `nginx -T`에서 www·Stage·API vhost, include 순서, APK 파일 location, HTTP 및 기본 vhost 리다이렉트, access/error 로그 경로를 확인한다. 신규 설정은 초대, 설치 안내, 이미지, 연결 파일과 필요한 고정 프록시 경로에 한정한다. 프록시는 호스트·업스트림·메서드를 고정하고 불필요한 인증·쿠키·Referer 헤더를 전달하지 않는다. 브라우저의 `Origin` 헤더가 있으면 환경별 웹 origin과 일치하는지 해당 경로에서 검사하고, Express의 기존 CORS 정책을 유지할 수 있도록 업스트림 요청을 구성한다. 기존 지원·개인정보·약관 및 APK 다운로드와 API health를 배포 전후 비교한다.
2. 초대 로그는 `/invite/:token` 같은 고정 경로명만 사용한다. `$request`, `$request_uri`, `$uri`, `$args`, 원본 Referer·본문은 초대 로그에 포함하지 않는다. 내부 리다이렉트, 4xx·5xx, 요청 제한, 업스트림 오류가 일반 포맷이나 원문이 포함된 `error_log`로 기록되는지도 확인한다. `error_log`는 access log 포맷과 별개이므로 원문이 남는 로그는 해당 저장·수집 지점에서 차단한 뒤 공개한다. Express `safe-path`에도 초대 경로 템플릿을 적용하고 공개 조회·생성 응답·친구 요청 및 그룹 수락의 토큰 필드가 원본 본문 로그 허용 목록에 들어가지 않는지 검증한다. [Nginx access log 동작](https://nginx.org/en/docs/http/ngx_http_log_module.html)
3. Stage에서 `request_id`, 환경, 처리 단계, 상태 코드, 소요 시간으로 웹 요청을 추적한다. 웹 안내 GET 건수에는 카카오 미리보기 요청이 포함될 수 있고, 앱으로 곧바로 연결된 진입은 빠질 수 있다. 웹 안내 요청, 상태 조회 성공·실패, 앱 내 초대 처리는 서로 다른 이벤트로 조회한다. Grafana Explore에서 Alloy/Loki까지 합성 토큰 원문이 유입되지 않는지 확인한다.

## 5. 작업 순서와 완료 기준

**웹·인프라 작업은 5~6영업일**로 추정한다. 첫날부터 웹 페이지·이미지·Nginx 설정을 병행한다. Stage 웹 주소와 Phase 2 검증기는 실제 연동에 필요하다. 앱 실행과 토큰 전달의 최종 인수는 Phase 4 빌드로 진행한다.

| 작업 | 작업일 | 담당 범위와 선행 작업 | 완료 조건 |
|---|---|---|---|
| 1. 환경·공개 조회 계약 확인 | 1일차 | 인프라가 Stage 웹 호스트·vhost·로그 경로를 확인한다. 서버와 토큰 형식·공개 조회 응답·요청 한도를 합의하고, 모바일 담당과 Phase 1의 카카오 링크 검증 결과를 공유한다. | 환경별 주소, 공개 응답표, 웹·앱 간 링크 계약 정리. |
| 2. 초대·설치 안내 개발 | 1~3일차 | 웹 담당이 상태별 모의 응답으로 착수한다. Phase 2 공개 검증기가 Stage에 준비되면 실제 호출로 전환한다. | 친구·그룹·사용 불가·조회 오류 화면과 플랫폼별 설치 안내. APK 정책 응답에 맞는 버전과 파일을 표시하고 사용자 클릭으로 다운로드. |
| 3. 카카오 메시지 이미지 제작 | 1~3일차 | 웹·디자인 담당이 친구·그룹 이미지 두 종을 병행 제작한다. | PNG 두 종의 HTTPS 응답, 템플릿 미리보기의 잘림 확인 및 이미지 URL 전달. |
| 4. 앱 연결 파일 준비 | 2~4일차 | 인프라·모바일 담당이 호스트별 `assetlinks.json`과 AASA를 준비한다. | Stage HTTPS 200·JSON·리다이렉트 없음 확인. Phase 4에 서명 지문·앱 식별자·허용 경로 인계. |
| 5. Nginx 라우팅·로그와 Stage 배포 | 2~5일차 | 인프라·서버 담당이 공개 조회를 연결하기 전에 토큰 없는 로그를 적용한다. | `nginx -t`, Stage 보안 헤더, 예외 경로의 토큰 미검출과 기존 공개 URL 회귀 통과. |
| 6. Stage 인수와 후속 인계 | 5~6일차 | 웹·운영 담당이 실제 Phase 2 공개 검증으로 웹 흐름을 확인하고 모바일 담당에 인계한다. | HTTP·브라우저·로그 결과와 롤백 기록. Phase 5는 앱 실행·가입 후 복원을 통합 검증하고 Phase 6는 운영 전환을 담당한다. |

모바일 착수에 필요한 운영 웹 경로, 앱 링크 규격, 플랫폼 설정 및 미확인 항목은 [Phase 4 개발 계획의 인계 항목](KAKAO_INVITE_FLUTTER_PLAN.md#1-phase-3-스텝-6-인계)에 기록했다. Flutter는 모의 응답으로 착수할 수 있다. 실제 공개 조회와 로그 검증 결과는 Stage 인수에 추가한다.

### Stage 인수 항목

Phase 3의 웹 인수는 신규 경로의 HTTP 응답, Phase 2 공개 조회, 로그 마스킹과 구버전 웹 폴백을 기준으로 한다. 네이티브 도메인 인증은 Phase 1 테스트 빌드가 있으면 함께 확인하고, 최종 앱 열기·토큰 전달 증빙은 Phase 4의 초대 지원 빌드로 채운다.

- **HTTP와 격리** — 유효한 친구·그룹, 미등록, 만료, 폐기, 소진, 잘못된 형태, 응답 지연/장애, `429`와 Stage↔운영 교차 접근을 확인한다. URL 쿼리를 통한 토큰 전달과 `/invite`, 임의 하위 경로도 점검한다. 브라우저 네트워크 기록에서 외부 Referer 및 설치 URL에 토큰이 없음을 확인한다.
- **설치와 앱 열기** — iPhone과 실제 서명된 APK가 설치된 갤럭시에서 카카오 인앱 브라우저·Safari/Chrome, 설치·미설치, 앱 종료·실행 중, 설치 뒤 기존 메시지 재클릭을 확인한다. Android는 `adb shell pm get-app-links com.hspark.shiftmate`의 대상 호스트 `verified`와 실제 탭을 확인한다. iOS는 Apple CDN의 AASA 반영과 메시지에서 탭했을 때의 전달 값을 확인한다. PC, 좁은 화면, 다크 모드와 글자 확대에서도 버튼과 안내가 읽히는지 확인한다. 로그인·가입 후 복원은 Phase 4 빌드가 있는 Phase 5 인수에 포함한다. [Android 기기 검증](https://developer.android.com/training/app-links/verify-applinks) · [Apple CDN 및 기기 진단](https://developer.apple.com/documentation/technotes/tn3155-debugging-universal-links)
- **배포와 로그 회귀** — APK 정책 응답에 연결된 파일을 내려받아 MIME·첨부 파일명·크기·해시를 대조한다. 도메인 파일을 리다이렉트 없이 검증하고 기존 `/support`, `/privacy`, `/support-board-terms`, 기존 APK URL, 운영·Stage API health를 재확인한다. 합성 토큰으로 성공·404·429·5xx·내부 리다이렉트 경로를 점검하고 Nginx access/error, Express, 컨테이너 및 Loki에서 원문이 없는 증거를 남긴다.

### 운영 배포와 롤백

1. 설정과 웹 정적 파일을 버전별로 백업한다. Phase 2의 공개 상태 조회와 로그 경로를 확인한 뒤 새 웹·이미지·연결 파일을 배포하고 `nginx -t`와 reload를 수행한다. 외부 HTTPS를 확인하고 새 앱에 연결된 경로를 검증한 뒤 카카오 템플릿을 운영용으로 전환한다.
2. 재현 가능한 장애가 발생하면 새 초대 발급과 템플릿 전환을 중지한다. 이미 발송된 링크가 있으면 토큰 보호 헤더·마스킹이 적용된 안전한 안내를 제공하고 앱 열기와 상태 조회를 중지할 수 있게 한다. 설정과 웹 파일을 직전 검증본으로 복원한 뒤 `nginx -t`, reload, 기존 공개 경로와 정책 API를 확인한다. 이미 공개된 APK와 메시지 이미지 URL은 링크 복구를 위해 유지한다. 앱 연결 파일을 되돌리는 경우 Apple CDN과 Android 도메인 재검증 시점을 별도로 확인한다.

### 구현 산출물의 위치와 역할

| 구현 예정 산출물 | 의존성과 사용 예 |
|---|---|
| [초대 안내 배포본](app_store_web/standalone/invite.html), [설치 안내 배포본](app_store_web/standalone/download.html) | 두 HTML에 공유 CSS·JS와 앱 로고를 내장한다. 동일 origin의 공개 검증 및 APK 정책 API를 사용하며, `www` Nginx에서 각각 `/invite/{token}`과 `/download`로 제공한다. [배포 및 재생성 방법](app_store_web/DEPLOY_GUIDE.md#2026-12-14-배포용-단일-html-두-파일) |
| `_docs/app_store_web/assets/kakao/`의 PNG 두 종 | [앱 로고](../assets/icons/app_icon.png)와 카카오 템플릿 검수에 의존한다. 친구·그룹 템플릿의 이미지 URL로 등록한다. |
| [Android 연결 파일](app_store_web/association/assetlinks.json), [iOS 연결 파일](app_store_web/association/apple-app-site-association), Nginx 스니펫 | 현재 배포 APK·Stage 디버그 APK의 서명 및 iOS 앱 식별자를 대조해 작성했다. 호스트별 DNS·TLS·vhost 준비 뒤 HTTPS exact location에서 제공한다. 정적 자산 경로와 초대 로그 설정은 [배포 가이드](app_store_web/DEPLOY_GUIDE.md#2026-12-14-앱-연결-파일과-nginx-설정)를 따른다. |
| 웹 배포 가이드 및 인수 기록 | Stage의 HTTP·실기기·로그 결과와 직전 설정 백업에 의존한다. 릴리스 담당자가 Phase 6 배포 및 롤백에 사용한다. [기존 웹 배포 가이드](app_store_web/DEPLOY_GUIDE.md) |

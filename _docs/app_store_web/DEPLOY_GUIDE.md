# ShiftMate 지원·개인정보처리방침 페이지 전달 가이드

카카오톡 초대 안내, APK 설치 안내, 앱 연결 파일을 추가하는 작업은 [Phase 3 웹·인프라 계획](../KAKAO_INVITE_WEB_INFRA_PLAN.md)을 따른다.

## 2026-12-20 운영 초대 안내 연결

현재 공개 www의 `/invite/{token}` 정적 페이지는 `POST /invitation-status`의 404를 받아 사용 불가를 표시한다. 센터 OpenAPI와 Express 등록 경로에서 공개 `POST /api/v1/invitations/public-status`를 확인할 수 없다. 아래의 12월 14일 정적 안내 계획은 해당 공개 계약을 별도로 배포하는 경우에 적용한다.

센터의 기존 공개 `GET /invite/{token}`을 사용하려면 www의 기존 `location ^~ /invite/`를 아래 라우팅으로 교체한다. 센터가 유효한 초대에 앱 열기와 설치 경로를 응답하고 `INVITATION_LINKS_ENABLED`를 적용한다. 운영 카카오 앱 열기에는 센터 환경의 `INVITATION_KAKAO_LINK_SCHEME`이 필요하다. [Express 라우트](../../../shift_calendar_server/src/routes/invitationWebRoutes.ts) · [서버 Nginx 예시](../../../shift_calendar_server/_docs/app_store_web/invitation-locations.conf.example)

```nginx
# http 컨텍스트
limit_req_zone $binary_remote_addr zone=invitation_landing:10m rate=60r/m;

# www HTTPS server 컨텍스트
location ^~ /invite/ {
    limit_req zone=invitation_landing burst=30 nodelay;
    limit_req_status 429;
    proxy_pass http://shiftmate_center_api_cluster;
    proxy_set_header Host api.shiftmate.co.kr;
    proxy_set_header Referer "";
    proxy_cache off;
    proxy_intercept_errors off;
}
```

HTTP 리다이렉트와 HTTPS vhost에 [고정 경로 로그](nginx/shiftmate-invite-log.conf)를 적용하고, `/.well-known/`과 `/download`를 유지한다. 계획된 두 `/assets/kakao/` 이미지 위치는 현재 404이므로 해당 URL을 쓰는 템플릿에 적용하려면 자산을 먼저 게시한다. `nginx -t`와 reload 뒤 실제 테스트 초대의 앱 열기·설치 버튼, 만료 응답과 `no-store`·`no-referrer`, 합성 경로의 로그 마스킹을 확인한다. 웹 라우팅 롤백은 직전 vhost를 복구한다.

## 2026-12-14 기존 www에 API와 로그 연결

[스텝 5 공개 검증](../KAKAO_INVITE_WEB_STEP5.md)에서 `www`의 안내 HTML은 200, 두 데이터 경로는 404였다. 기존 vhost에 `/invite`·`/download` location이 있으므로 [API 경로 스니펫](nginx/shiftmate-invite-api.conf)만 추가해 API를 연결한다.

1. 현재 www HTTPS vhost와 www를 포함하는 HTTP 리다이렉트 vhost를 백업한다. [HTTP 공통 맵](nginx/shiftmate-invite-http.conf)을 `conf.d/`에 한 번 포함하고, `shiftmate-invite-api.conf`·`shiftmate-invite-proxy.conf`·`shiftmate-invite-log.conf`를 `/etc/nginx/snippets/`에 배치한다.
2. 두 vhost의 `server` 범위에 `include snippets/shiftmate-invite-log.conf;`를 추가한다. HTTPS의 기존 초대 location에 있던 `access_log off;`를 제거하면 정상 접근도 고정 경로명으로 확인할 수 있다. HTTP의 기존 ACME challenge location과 HTTPS의 `/support`, `/privacy`, `/support-board-terms`, APK 다운로드 location은 보존한다.
3. www HTTPS vhost에는 다음 값을 추가한다. 이 구성이 연결되면 APK 정책 프록시는 동작하고, 공개 초대 조회가 준비될 때까지 `/invitation-status`는 `503`을 반환한다. 전체 웹 스니펫을 사용하는 새 vhost에는 API 스니펫이 이미 포함돼 있다.

   ```nginx
   set $shiftmate_invite_api_host api.shiftmate.co.kr;
   set $shiftmate_invite_api_upstream shiftmate_center_api_cluster;
   set $shiftmate_invite_status_enabled 0;
   include snippets/shiftmate-invite-api.conf;
   ```

4. `/var/www/shiftmate/assets/kakao/`에 [친구](assets/kakao/friend-invite.png)·[그룹](assets/kakao/group-invite.png) 원본을 배치한다. `nginx -t`와 reload 뒤 `/download/release`, 다운로드 화면, 공식 APK, 두 PNG의 상태 및 기존 페이지를 확인한다. HTTP 리다이렉트와 경로 정규화 요청에서 합성 토큰이 Nginx 접근·오류 로그에 남지 않는지 확인한다. Phase 2 공개 검증기는 Stage 인수 후 활성화한다.

프록시 장애 시 API include를 제거해 이전 라우팅을 복원하고, 초대 토큰 보호 로그 설정은 유지한다. 공개 로그에 실제 토큰이 기록된 것으로 확인되는 경우 해당 초대를 폐기하고 로그 접근 범위를 점검한다.

## 2026-12-14 배포용 단일 HTML 두 파일

`www.shiftmate.co.kr`의 `$shiftmate_invite_web_root`에 아래 두 HTML을 같은 이름으로 올린다. 두 파일 각각에 CSS·JS·앱 아이콘이 내장되어 있다.

| 배포 파일 | Nginx 공개 경로 |
|---|---|
| [standalone/invite.html](standalone/invite.html) | `/invite/{token}` |
| [standalone/download.html](standalone/download.html) | `/download` |

- 화면의 데이터는 같은 호스트의 `POST /invitation-status`와 `GET /download/release`를 사용한다. 앞 경로는 Phase 2 공개 초대 상태 API, 뒤 경로는 기존 APK 배포 정책 API에 연결한다. `www` 단일 호스트 배포본은 `data-app-link-origin`을 빈 값으로 사용한다.
- 모바일 도메인 검증은 `/.well-known/` 연결 파일 두 개를, 카카오톡 메시지 이미지 제공은 `/assets/kakao/`의 PNG를 각 경로에 배치한다. [연결 파일과 이미지 배치](#2026-12-14-앱-연결-파일과-nginx-설정)
- [build_standalone.py](build_standalone.py)는 아래 개발 원본과 앱 아이콘을 읽어 `standalone/`에 HTML 두 개를 생성한다. 인라인 스크립트·스타일에 정확히 일치하는 SHA-256 CSP 해시를 포함한다. 화면을 수정할 때는 원본을 수정하고 프로젝트 루트에서 다시 생성한다.

```bash
python3 _docs/app_store_web/build_standalone.py
python3 _docs/app_store_web/build_standalone.py --check
```

## 2026-12-14 앱 연결 파일과 Nginx 설정

### 파일과 배포 위치

| 원본 | 역할과 사용 방법 |
|---|---|
| [assetlinks.json](association/assetlinks.json) | Android 패키지 `com.hspark.shiftmate`와 실제 APK 서명 인증서 SHA-256을 연결한다. 공개 direct 빌드 11과 로컬 directDebug APK의 인증서 지문은 일치했다. 인증서 DN은 `CN=Android Debug`다. 초대 지원 앱 빌드에서 서명을 재확인한 뒤 각 환경의 `/.well-known/assetlinks.json`에 게시한다. [Android 웹 연결 사양](https://developer.android.com/training/app-links/configure-assetlinks) |
| [apple-app-site-association](association/apple-app-site-association) | iOS 앱 `65S23F4TQL.com.hspark.shiftmate`와 `/invite/{token}`을 연결한다. 빈 토큰과 중첩 경로는 제외한다. 각 연결 호스트의 `/.well-known/apple-app-site-association`에 확장자 없이 게시한다. [Apple 연결 도메인 사양](https://developer.apple.com/documentation/xcode/supporting-associated-domains) |
| [shiftmate-invite-http.conf](nginx/shiftmate-invite-http.conf) | `http`에 한 번 포함하는 맵과 JSON 로그 포맷이다. 요청 경로를 허용된 고정 경로명으로 변환하고 HTTPS 웹 origin을 검사한다. |
| [shiftmate-invite-log.conf](nginx/shiftmate-invite-log.conf) | 초대를 받는 `server` 전체에 적용한다. Nginx 접근 로그에는 호스트·고정 경로명·상태·요청 ID·소요 시간만 기록한다. 원래 요청 줄을 붙일 수 있는 웹 vhost의 `error_log`는 이 범위에서 폐기한다. API vhost의 기존 오류 로그는 별도로 사용한다. [Nginx 접근 로그 동작](https://nginx.org/en/docs/http/ngx_http_log_module.html) |
| [shiftmate-invite-server.conf](nginx/shiftmate-invite-server.conf), [shiftmate-invite-api.conf](nginx/shiftmate-invite-api.conf), [shiftmate-invite-proxy.conf](nginx/shiftmate-invite-proxy.conf) | 전체 웹 vhost용 초대·설치·정적 자산·연결 파일 경로와 API 전용 include다. 기존 HTML location을 유지할 때는 API 전용 include를 사용한다. 프록시는 고정 API 경로와 서버에서 생성한 요청 ID를 전달한다. 초대 공개 검증기의 활성화 값이 `0`이면 상태 조회 경로는 `503`을 반환한다. |
| [친구 이미지](assets/kakao/friend-invite.png) 및 [그룹 이미지](assets/kakao/group-invite.png) | 제공받은 800×400 원본을 그대로 사용한다. 각각 `/assets/kakao/friend-invite.png`, `/assets/kakao/group-invite.png`로 제공한다. 첨부된 1:1 이미지는 카카오 메시지 중앙 크롭 확인용이다. |

### Stage 적용 순서

1. Stage 웹 후보 `stage-www.shiftmate.co.kr`과 앱 열기 후보 `stage-open.shiftmate.co.kr`의 DNS·인증서를 준비한다. 2026-12-14 재확인에서 두 주소와 운영 앱 열기 후보 `open.shiftmate.co.kr`은 DNS에 등록되지 않았다. 두 Stage 호스트의 HTTP 요청 처리는 기존 ACME 경로와 함께 구성하고, HTTP에서 초대 URL을 받을 수 있는 vhost에도 `shiftmate-invite-log.conf`를 적용해 리다이렉트의 원문 로그를 방지한다.
2. `shiftmate-invite-http.conf`는 `/etc/nginx/conf.d/`에, 나머지 Nginx 스니펫은 `/etc/nginx/snippets/`에 배치한다. 별도 웹 문서 루트에 [배포용 HTML 두 파일](#2026-12-14-배포용-단일-html-두-파일)과 연결 파일 `association/`, 공유 이미지 `assets/kakao/`를 배치한다. Stage 예시는 아래와 같다. 두 TLS 호스트에서 `$shiftmate_invite_web_root`와 API 업스트림을 공유하고 `server_name`은 각 도메인으로 구성한다.

   ```nginx
   set $shiftmate_invite_web_root /var/www/shiftmate-invite-stage;
   set $shiftmate_invite_api_host stage-api.shiftmate.co.kr;
   set $shiftmate_invite_api_upstream shiftmate_stage_api_cluster;
   set $shiftmate_invite_status_enabled 0;
   add_header X-Content-Type-Options nosniff always;
   include snippets/shiftmate-invite-server.conf;
   ```

3. `nginx -t` 후 reload하고 두 Stage 호스트에서 연결 파일의 HTTPS GET·HEAD `200`, `Content-Type: application/json`, 리다이렉트 없는 응답을 확인한다. 초대 페이지와 공개 조회의 보안 헤더 및 합성 토큰의 access/error 로그 미검출을 확인한다. 현재 Stage Alloy는 Docker 로그를 수집하므로 Nginx 전용 호스트 로그는 로컬 파일을 직접 확인한다. Loki에 수집할 때는 `shiftmate_invite_web_access.json`을 대상으로 한다.
4. Phase 2 공개 상태 조회가 Stage에 배포되면 `POST /api/v1/invitations/public-status`를 확인하고 `$shiftmate_invite_status_enabled`를 `1`로 바꾼다. Phase 4에서 Stage 앱에 해당 환경 호스트와 초대 수신을 연결한다. Android `adb shell pm get-app-links com.hspark.shiftmate`와 iOS의 실제 앱 열기 검증을 통과한 뒤 승인된 별도 연결 호스트를 `invite.html`의 `data-app-link-origin`에 지정한다.

운영은 기존 `www.shiftmate.co.kr` vhost에 적용하며 업스트림은 `shiftmate_center_api_cluster`, API 호스트는 `api.shiftmate.co.kr`을 사용한다. 먼저 기존 www vhost를 백업하고 기존 지원·개인정보·약관과 APK `location`을 확인한다. 초대 상태 조회는 Phase 2 연동을 확인한 뒤 활성화한다. 급히 롤백할 때는 초대 조회를 `0`으로 전환하고 안전한 로그 설정을 유지한 채 직전 웹 파일과 vhost를 복원한다. 이미 배포한 앱 연결 파일을 되돌릴 경우 Android 재검증과 Apple CDN의 반영 지연을 고려한다.

## 2026-12-14 초대·APK 설치 안내 페이지

| 개발 경로 | 원본과 역할 |
|---|---|
| `GET /invite/{token}` | [invite.html](invite.html). 같은 origin의 `POST /invitation-status`에 링크의 한 경로 세그먼트를 JSON으로 전달한다. 친구·그룹, 링크 사용 불가, 요청 제한, 일시 오류, iPhone·Android·PC 안내를 표시한다. 검색 비노출과 Referer 차단 메타 태그를 포함한다. |
| `GET /download` | [download.html](download.html). 같은 origin의 `GET /download/release`로 기존 Android APK 정책 schema 2를 제공받는다. 정책이 반환한 버전·크기·공식 URL을 검증한 뒤 사용자 클릭으로 APK를 내려받는다. |
| `/assets/shiftmate-web/invite-download.css` | [공유 스타일](invite-download.css). 두 안내 페이지의 색·간격, 좁은 화면과 다크 모드, 키보드 초점과 48px 버튼을 적용한다. |
| `/assets/shiftmate-web/invite-download.js` | [공유 클라이언트](invite-download.js). 두 고정 API 경로의 응답을 읽고 화면 상태와 공식 설치 링크를 갱신한다. 브라우저 저장소, 분석 스크립트와 외부 자산을 사용하지 않는다. |
| `/assets/shiftmate-web/app-icon.png` | [기존 앱 아이콘](../../assets/icons/app_icon.png). 두 안내 페이지의 브랜드 이미지와 페이지 아이콘으로 같은 origin에서 제공한다. |

- Stage에서 `/invite/{token}`과 `/download`를 해당 HTML에 연결한다. `POST /invitation-status`는 [공개 조회 계약안](../KAKAO_INVITE_WEB_STEP1.md#공개-상태-조회-계약안), `GET /download/release`는 기존 `GET /api/v1/app/version-policy?platform=ANDROID&update_channel=APK`에 연결한다. 신규 경로를 추가할 때 `/download/ShiftMate-X.Y.Z-N-android.apk` 파일 규칙을 재사용한다. `/invite/{token}` 및 공개 조회의 성공·오류 응답에 `Cache-Control: no-store`, `Referrer-Policy: no-referrer`, `X-Robots-Tag: noindex, nofollow` 헤더를 적용한다.
- 환경별 앱 연결 호스트에서 Android·iOS 기기 검증을 마치면 `invite.html`의 `data-app-link-origin`에 해당 환경에서 승인된 HTTPS origin만 넣는다. 예를 들어 전용 호스트의 `https://<연결-호스트>.shiftmate.co.kr`을 경로·끝 슬래시 없이 넣으면 `ShiftMate 앱 열기`에 `/invite/{token}`이 붙는다. 비어 있으면 설치 버튼과 카카오톡 메시지에서 다시 여는 안내가 표시된다. 이 값은 배포본의 고정 설정으로 관리한다.
- 배포 검증에는 유효한 친구·그룹 응답, 만료·폐기 `404`, `429`, `5xx` 및 응답 시간 초과를 포함한다. 다운로드 정책의 URL은 공식 www 경로·버전·내부 빌드 번호와 일치해야 한다. 롤백은 해당 안내 페이지·공유 자산과 이후 추가할 exact location만 되돌린다.

## 2026-12-06 문의 게시판 이용 규칙 신규 정적 페이지 (배포 준비)

- 정본: [support-board-terms.html](support-board-terms.html). 기존 공개 API의 `builtin-v1` 규칙 본문·제목·목록을 그대로 가져와 기존 고객지원·개인정보처리방침의 카드, 배경, 글자 크기, 탐색 링크 스타일을 적용했다. 외부 CSS/JS/이미지/폼/빌드/API 의존성이 없다. 새 파일만 배치하며 기존 `privacy.html`, `support.html`과 APK location은 교체하지 않는다.
- 최종 URL: **`https://www.shiftmate.co.kr/support-board-terms`**. 원본 SHA-256: `f009c8a153d56c8b5017baf9877bc2f69e1aaf459c0c359aeab312dfddfdfcb6`.
- 2026-12-06 공개 HTTPS GET 결과: 기존 `/support`·`/privacy`는 200 및 로컬 HTML과 byte 단위 일치, `https://api.shiftmate.co.kr/api/v1/support-board/terms`는 200 및 서버 내장 HTML과 일치, 신규 URL은 아직 404. 새로운 페이지를 먼저 공개한 뒤에만 서버의 기본 링크 변경을 배포한다.
- 파일 역할/의존성/사용 예: `support-board-terms.html`은 서버 내장 규칙 [defaultSupportBoardTerms.ts](../../../shift_calendar_server/src/config/defaultSupportBoardTerms.ts)의 정책 본문 및 버전에 의존하는 단독 HTML이다. 운영 www vhost의 아래 exact location에서 제공하고 Flutter는 서버 `GET /api/v1/support-board/capabilities`의 `terms.url`을 연다. 규칙 내용 개정 시 정적 HTML·내장 규칙 및 동의 버전을 함께 갱신한다.

### 배포 순서 (www HTML → API URL)

1. 기존 www Nginx vhost의 실제 경로·문서 위치를 확인한다(2026-12-06 APK 기록: `/etc/nginx/sites-available/shiftmate-www`, `/var/www/shiftmate`). 설정 파일을 백업한다. 운영 파일이 이미 있으면 별도 비공개 백업을 만들고 예상 밖의 내용은 검토한다. 서버에 **이 HTML 한 개만** 전달하고 준비 디렉터리에서 실행한다.

```bash
sudo install -m 644 support-board-terms.html /var/www/shiftmate/support-board-terms.html
```

2. `www.shiftmate.co.kr` HTTPS `server` 블록 안에 아래 두 exact location만 추가한다. 기존 location이 있다면 중복 추가하지 않는다. 다른 host·API·APK 라우팅 및 TLS는 그대로 유지한다.

```nginx
location = /support-board-terms {
    alias /var/www/shiftmate/support-board-terms.html;
    default_type text/html;
    charset utf-8;
}

location = /support-board-terms/ {
    return 301 /support-board-terms;
}
```

3. `sudo nginx -t` 성공 시 `sudo systemctl reload nginx`(실제 서비스 관리 방식에 맞춰 실행). 아래 외부 검증에서 200·HTML Content-Type·SHA 일치를 확인한다.

```bash
curl -fsSI https://www.shiftmate.co.kr/support-board-terms
curl -fsS https://www.shiftmate.co.kr/support-board-terms -o /tmp/shiftmate-terms-check.html
sha256sum /tmp/shiftmate-terms-check.html
curl -fsSI https://www.shiftmate.co.kr/support
curl -fsSI https://www.shiftmate.co.kr/privacy
```

4. Express [기본 약관 설정 변경](../../../shift_calendar_server/src/config/supportBoard.ts)을 Stage → 운영 순으로 배포한다. 두 외부 약관 설정이 공란인 `OPEN` 모드의 기본 응답은 `builtin-v1`과 새 www URL이다. 서버에 이미 명시적 override가 있거나 현재 서버를 먼저 사용하는 경우에는 동일한 문안·버전을 확인한 뒤 두 환경변수를 한 쌍으로 지정한다. 모드와 기존 동의 버전을 임의로 바꾸지 않는다.

```dotenv
SUPPORT_BOARD_TERMS_VERSION=builtin-v1
SUPPORT_BOARD_TERMS_URL=https://www.shiftmate.co.kr/support-board-terms
```

5. 인증된 테스트 계정의 `GET /api/v1/support-board/capabilities`에서 `terms.url`·`terms.version`을 확인한다. 이미 동의한 계정은 계속 `accepted: true`여야 한다. 게시판 헤더와 첫 문의/추가 설명 동의 화면에서 같은 공개 페이지를 확인한다. FE는 서버 주소를 그대로 사용하므로 앱 재빌드가 필요 없다. 기존 API HTML `/api/v1/support-board/terms`는 호환·롤백용으로 계속 유지한다.

**롤백:** 링크 전환 뒤 문제 발생 시 먼저 서버의 두 외부 약관 설정을 모두 이전 값으로 복원하거나, 같은 `builtin-v1`에 해당 환경의 이전 API HTTPS URL을 명시하고 서버 재적용한다. 기존 API HTML을 확인한 후에만 신규 Nginx location과 파일을 되돌린다. 새 이용 규칙 버전 발급·DB 동의 삭제는 하지 않는다. 실제 운영 HTML 업로드·Nginx 수정·서버 배포는 이번 작업에서 수행하지 않았다.


## 2026-11-12 정책 외 화면 사용 안내 제거 — 최신 교체본

- privacy.html에서 표 사용 안내5개와 관련CSS/ARIA참조를 제거했고, 공개 변경 이력도 개인정보 처리 변경만 남겼다. 정책 본문·75%크기·표 스크롤과support는 유지한다. 최신privacy SHA-256은 `c6584bf896d9d3c47dfa55071cc024fef89ed1c2cc943b4f44c5c0b945557d8d`, support는 아래75%교체본의 `c9163d45be924ab4a73f614e54b2d2029efa66e5aa226c6cee94dd857e77799f` 그대로다. 아래 이전privacy hash는 당시 이력이다.
- HTML구조·14절/5표·MD표 셀·연령/동의 보존·안내 잔존0/누락참조0·diff검사를 통과했다. 운영 배포는 수행하지 않았다. 교체/원격 확인/롤백은 아래 절차를 따른다.

## 2026-11-12 두 페이지75% 크기 조정 — 최신 교체본

- `privacy.html`과 `support.html`을 함께 교체한다. 글자·여백·최대 폭·표 크기를75%로 줄였고 본문/링크/정책 문구는 직전 파일과 동일하다. 내비게이션·문의 버튼44px·브라우저 확대·표 가로 스크롤은 유지한다. 아래 이전 privacy 단독 교체본/hash와 고객지원 미변경 설명은 당시 이력이다.
- 최신 SHA-256: privacy `6f4306bd6352ddfe8d4d19b4e203376ffcda68d9b3e07fb52f0d80660e3b4553`, support `c9163d45be924ab4a73f614e54b2d2029efa66e5aa226c6cee94dd857e77799f`.
- 축소 직전 로컬본 hash: privacy `02cf90b8accd0b1b463e01fd013e122af6e11de47489634088c2dcd66eb6f3e6`, support `34867bdcc0c4726b1c6f09b2b1cf1bc2810391ad5beed18b915a9cc13446a3a2`. 이는 원격 반영 여부를 뜻하지 않는다. 두 운영 파일을 각각 비공개 경로에 백업하고 교체 실패 시 해당 백업을 복원한다.
- 검증:320/375/844/1440px·375px 본문200%/다크 선호·동작 줄이기 조건을 두 페이지에 적용해12조건 통과.375px 두 페이지 PNG를 확인했다. 원문 보존·개인정보 표/MD 셀·연령/동의 원문·HTML 구조 검증도 통과했다. 결과는 `/private/tmp/shiftmate_web_scale_2026-11-12`에 있다.
- 운영 배포는 수행하지 않았다. 담당자가 기존 `/privacy`·`/support`의 실제 정적 파일 경로에 교체한 뒤 HTTPS GET200·위 최신hash·모바일 표시/상호 링크를 확인한다. URL은 유지하므로 앱 새 빌드는 필요하지 않다.

## 2026-11-12 교체용 문안 v1.1 — 로컬 수정·검증 완료

- 배포 대상: 이 디렉터리의 `privacy.html`을 기존 `https://www.shiftmate.co.kr/privacy` 응답 파일에 교체한다. `PRIVACY_POLICY.md`·검토/작업 문서·임시QA스크립트는 공개 디렉터리에 복사하지 않는다. 고객지원 HTML·앱 바이너리·API/Nginx 라우팅은 변경하지 않는다.
- 변경:600px 이하 table block 변환을 제거하고5개 표를 내부 가로 스크롤로 제공한다. 나만 보기/그룹 공유·SDK·공휴일 API·그룹 시간대 설명을 정정했다. 사용자 지시에 따라 연령/항목별 동의 문구와 기존 보관 정책은 유지한다. 내용 근거와 남은 국외 처리 확인 사항은 PRIVACY_REVIEW 상단을 참조한다.
- 교체본 SHA-256: `02cf90b8accd0b1b463e01fd013e122af6e11de47489634088c2dcd66eb6f3e6`. 교체 전 공개본은 `859e3da0fcabceceb84a5f39f0c8b2572bb2f9d9ba1837915bc89d2902063e02`였다. 해당 공개본을 비공개 경로에 백업한 뒤 기존 파일 경로/권한으로 교체하고 실패 시 백업을 복원한다. 기존 정적 파일 교체만으로 서비스되는 경우 앱 새 빌드는 필요하지 않다.
- 검증:11개 viewport/본문 확대/시스템 선호 조건에서 표 정렬·본문 가로 넘침·키보드 스크롤·HTML/MD표 동기화를 확인했다.375px 수정 전후·가로·큰글자·마지막 열 PNG와 measurements.json은 `/private/tmp/shiftmate_privacy_qa_2026-11-12`에 있다.
- 운영 반영 상태: 현재 세션에는 확인된 서버 배포 연결/경로가 없어 직접 교체하지 않았다. 아래 `/var/www/shiftmate/privacy.html`은 기존 전달 예시이며 실제 경로를 확인한 값이 아니다. 담당자가 교체한 뒤 인증서 검증을 유지한 HTTPS GET200·위 SHA 일치·375px Safari에서 표 내부 좌우 스크롤과 지원 링크를 확인한다. 운영 페이지가 이미 바뀌었다고 간주하지 않는다.
- 아래 v1.0/초안/404 설명은 당시 이력이다. 현재 원격 페이지는 이 작업 시작 시200·v1.0이었으며 이번 수정 파일은 v1.1이다.

## 최신 전달물 — 공개 문안 v1.0

`privacy.html`과 `PRIVACY_POLICY.md`를 2026-10-18 최초 시행 공개 문체로 갱신했다. 검토 배너·운영 메모·미확정 자리표시자는 제거했다. 아래 과거 초안 상태 설명보다 이 기록을 우선한다. 서버에는 HTML만 전달한다. 계약별 외부/국외 처리 고지 대조는 PRIVACY_REVIEW의 최신 주의사항을 확인하고 완료한 뒤 심사에 제출한다. 서버 재게시·공개 검증은 담당자 수행 사항이다.


기준일: 2026-10-18. 대상: 홈서버 운영 담당자. 이 문서의 명령은 담당자가 서버 환경에 맞게 실행할 예시이며 실제 배포는 수행하지 않았다.

## 2026-10-18 후속 작성·확인

- 실제 지원 주소는 `https://www.shiftmate.co.kr/support`, GET 200 확인. 개인정보 주소는 `https://www.shiftmate.co.kr/privacy`, GET 404로 게시 전이다. 아래 루트 도메인 경로 예시는 실제 운영의 www 호스트에 맞춰 적용한다.
- `PRIVACY_POLICY.md`는 사용자 채택 정책·코드 근거로 갱신한 본문, `privacy.html`은 같은 본문의 검토본이다.
- 먼저 `PRIVACY_REVIEW.md`의 잔여 기기/이미지 삭제·국외 이전·작업 기록 보관·연령 제한 등 공개 전 확인 목록을 완료한다. 정책 채택만으로 운영 적용 완료로 처리하지 않는다.
- 실제 서버에 적용하거나 게시하는 작업은 이번에 수행하지 않았다.

## 후속 수정 인계

- 공개 개인정보 URL도 이후 GET 200으로 확인했다. 아래 최초 404 기록은 조회 이력이며 현재 페이지는 검토본 공개 상태다.
- 로컬 MD/HTML은 제공자별 연결 해제·정책/운영 증거 구분·연령 제한 문구를 정정했으며 서버 재게시 전이다.
- `PRIVACY_ACTION_PLAN.md`: 문서/프로그램/운영 작업표.
- `BACKEND_PRIVACY_REQUEST.md`: 서버 담당자가 구현/운영하고 증거를 회신할 요청서. 두 가이드는 공개 디렉터리에 복사하지 않는다.

## 전달 파일과 완료 상태

| 파일 | 역할 | 상태·의존성 | 사용 예 |
|---|---|---|---|
| `support.html` | 공개 문의 방법·탈퇴 요청 경로 | 공개 이메일 확정. 외부 CSS·JS·이미지·빌드·API 의존성 없음 | `/support`의 응답 본문 |
| `privacy.html` | 개인정보처리방침 검토용 HTML | **공개 전 초안**. 서버 운영 정책 확인 및 담당자 최종 작성 필요. 외부 자산 의존성 없음 | 확정 후 `/privacy`의 응답 본문 |
| `DEPLOY_GUIDE.md` | 파일 전달·Nginx 연동·검증·롤백 | 서버 설정·권한·TLS는 담당자가 확인 | 이 문서는 공개 디렉터리에 복사하지 않음 |

앱은 iPhone 전용 최초 출시, 대한민국 한정·무료·IAP 없음이다. 공개 문의 이메일은 `sspp8585@gmail.com`이다. 두 HTML은 UTF-8 한국어, 모바일 반응형, 내부 CSS만 사용하며 폼·분석 스크립트·자동 API 호출이 없다. `/support`와 `/privacy`로 서로 연결된다.

## 요청하는 최종 URL

| URL | 서버 파일 예시 |
|---|---|
| `https://shiftmate.co.kr/support` | `/var/www/shiftmate/support.html` |
| `https://shiftmate.co.kr/privacy` | `/var/www/shiftmate/privacy.html` |

`api.shiftmate.co.kr`, `stage-api.shiftmate.co.kr`의 API 라우팅은 유지한다. 루트 홈페이지는 이번 전달 범위에 필수가 아니며 별도 필요하면 `/support`로 연결할 수 있다.

DNS 관리 화면에는 `@`·`api`·`stage-api`가 동일 IP로 설정되어 있었다. 서버의 현재 공인 IP와 일치하면 추가 DNS 변경 없이 진행할 수 있다. 화면 확인만 했으며 실제 전파 상태는 검증하지 않았다.

## 개인정보처리방침 공개 전 확인

`privacy.html`은 그대로 공개하거나 심사 URL로 제출하지 않는다. ‘운영 확인 필요’가 남은 이유는 프론트 코드만으로 보유 기간·위탁·파기 정책을 확인할 수 없기 때문이다. 정책 확정은 서버 담당자와 개인정보 운영 책임자가 진행한다.

- [ ] 개인정보처리자 명칭·담당자·시행일·변경 안내 확정
- [ ] 실제 수집·저장 항목, 필수/선택, 처리 목적·근거·수집 경로 대조
- [ ] 로그인 제공자별 데이터 및 친구·그룹 공유 대상·항목·권한·철회 확인
- [ ] 계정·일정·로그·문의·기기·파일·백업의 보유 및 삭제 기한 확정
- [ ] 탈퇴 비동기 작업의 완료·오류·재처리·소셜 연결 해제·백업 파기 확인
- [ ] 외부 서비스 수신자·위탁/제공 관계·처리 국가·국외 이전·근거 확인
- [ ] 권리 행사·본인 확인·아동 이용·안전성 조치·구제 안내 확정
- [ ] Nginx 로그·홈페이지 쿠키·문의 이메일 처리까지 정책과 대조
- [ ] 초안 안내 상자, 제목의 ‘공개 전 초안’·‘검토 초안’, `.pending` 문구를 최종 본문으로 교체
- [ ] 확정본에서 `robots`의 `noindex,nofollow` 제거 여부 결정(검색 노출 선택 사항이며 접근 인증 수단이 아님)

빠른 잔여 문구 검사 예시:

```bash
rg -n '운영 확인 필요|공개 전 초안|검토 초안' privacy.html
```

공개 준비가 끝나면 위 검색에 결과가 없어야 한다. 문구를 단순 삭제하는 것이 아니라 실제 정책으로 채운 뒤 검토한다.

현재 작성 근거는 프론트의 `User`, `AuthRemoteDataSource.completeProfile/deleteAccount`, `DeviceRemoteDataSource.syncCurrentDevice`, `EventApiModel`, `FriendService`와 관련 프로젝트 문서다. 탈퇴 API의 `202 Accepted`는 삭제 완료가 아니라 접수 성공이다. 서버 검증 없이 즉시 삭제·정해진 보관 기간·국외 이전 없음 등을 약속하지 않는다.

## 서버 준비·파일 배치

1. `shiftmate.co.kr` 요청을 받는 기존 HTTPS 설정을 찾는다. API용 `server_name`만 있으면 담당자가 루트 도메인 전용 서버 설정을 추가한다. `www`를 운영하면 루트 주소로 리다이렉트한다.
2. TLS 인증서가 `shiftmate.co.kr`을 포함하는지 확인한다. `*.shiftmate.co.kr` 또는 API 전용 인증서만으로 루트 도메인이 포함되는 것은 아니다.
3. 기존 HTML과 수정할 Nginx 설정 파일을 백업한다. 파일명·위치는 서버 담당자가 관리한다.
4. **정책 확정 후**, 전달 파일 중 HTML 두 개만 서버의 준비 디렉터리에 복사한다. 서버 내 해당 디렉터리에서 다음 예시를 실행한다.

```bash
sudo install -d -m 755 /var/www/shiftmate
sudo install -m 644 support.html /var/www/shiftmate/support.html
sudo install -m 644 privacy.html /var/www/shiftmate/privacy.html
```

Nginx 실행 계정이 상위 디렉터리를 탐색하고 파일을 읽을 수 있어야 한다. 소유권·SELinux/AppArmor·컨테이너 볼륨은 현재 운영 방식에 맞춘다. 두 페이지는 로그인·접근 토큰 없이 공개할 문서다.

## Nginx 설정 예시

다음 `location`들만 **`shiftmate.co.kr`을 처리하는 기존 HTTPS `server` 블록 안에 병합**한다. 서버 블록 전체를 덮어쓰거나 API의 `proxy_pass`·포트·인증서 경로를 교체하지 않는다. 같은 경로의 기존 `location`이 있으면 중복 생성하지 않고 병합한다.

```nginx
location = /support {
    alias /var/www/shiftmate/support.html;
    default_type text/html;
    charset utf-8;
}

location = /privacy {
    alias /var/www/shiftmate/privacy.html;
    default_type text/html;
    charset utf-8;
}

location = /support/ {
    return 301 /support;
}

location = /privacy/ {
    return 301 /privacy;
}
```

`alias`로 확장자가 없는 URL을 단일 HTML 파일에 연결한다. `default_type`은 HTML Content-Type을 명시한다. 전역 인증·접근 제한·캐시·다운로드 헤더·`error_page` 상속에 따라 실제 응답이 달라질 수 있으므로 최종 응답을 확인한다. 광범위한 파일 공개 규칙 대신 위 두 경로만 제공한다.

설정 변경 후:

```bash
sudo nginx -t
```

성공했을 때만 reload한다. systemd 운영 예시는 다음과 같다. Docker/NAS는 해당 관리 도구의 검증·reload 방식으로 대체한다.

```bash
sudo systemctl reload nginx
```

## 배포 후 검증 및 인계 결과

가능하면 홈서버 밖의 네트워크에서도 확인한다. `curl -k`로 인증서 오류를 숨기지 않는다.

```bash
curl -I https://shiftmate.co.kr/support
curl -I https://shiftmate.co.kr/privacy
curl -I https://shiftmate.co.kr/support/
curl -I https://shiftmate.co.kr/privacy/
curl --fail --show-error https://shiftmate.co.kr/privacy -o /tmp/shiftmate_privacy_check.html
rg -n '운영 확인 필요|공개 전 초안|검토 초안' /tmp/shiftmate_privacy_check.html
curl --fail --show-error https://stage-api.shiftmate.co.kr/api/v1/health
```

- [ ] `/support`, `/privacy`: 인증 없이 `200`, `Content-Type: text/html`과 UTF-8 본문
- [ ] TLS 인증서 정상·도메인 일치, 쿠키/로그인/인증 챌린지 불필요
- [ ] 끝 슬래시 경로는 대응하는 기본 경로로 정상 리다이렉트
- [ ] GET 응답이 HTML 문서이며 앱 다운로드나 JSON 오류가 아님
- [ ] 지원 이메일과 두 페이지 간 링크 동작
- [ ] iPhone Safari에서 글자·표·링크가 읽히며 가로 넘침 없음
- [ ] 개인정보처리방침 초안 안내·미확정 문구 없음
- [ ] 기존 API health 응답 유지, 운영 API도 기존 점검 절차로 회귀 확인

서버 담당자는 배포 시각, 최종 URL, 응답 상태·Content-Type, 정책 시행일, 정책 검토 완료 여부와 API 회귀 결과를 공유한다. 그 결과를 받은 뒤 `_docs/APP_STORE_RELEASE_CHECKLIST.md`를 갱신한다.

검증이 끝나면 App Store Connect의 Support URL에 `/support`, Privacy Policy URL에 `/privacy` 전체 HTTPS 주소를 입력한다. Flutter 로그인·설정 화면에서 정책 URL로 이동하는 기능은 별도 앱 작업이다. 현재 로그인 안내는 일반 텍스트이며 이 파일 전달만으로 앱 내 연결이 완료되지는 않는다.

## 롤백

- HTML 내용만 변경했다면 백업한 파일을 복구한다. 정책 이전 버전의 보관·고지 규칙도 따른다.
- Nginx 문제가 있으면 추가·수정한 해당 도메인 설정만 백업으로 복구한다.
- `nginx -t` 성공 후 운영 방식에 맞춰 reload하고 기존 API health를 재확인한다.
- 기존에 공개·심사 제출한 정책 URL은 페이지를 없애지 말고 정상 동작하는 직전 확정본으로 복구한다.

## 이번 제작 검증과 한계

HTML 구문 구조·모바일 viewport·링크·외부 자산 의존성·이메일·초안 표시를 로컬에서 검사했다. 서버 Nginx 실행 환경이 없어 실제 설정 검사·공개 HTTP/TLS·실기기 브라우저 검증은 서버 담당자가 수행한다. HTML 파일만으로 개인정보 운영 정책의 법적 적합성을 검증한 것은 아니다.

근거: [Nginx alias/default_type 공식 문서](https://nginx.org/en/docs/http/ngx_http_core_module.html), [Apple 개인정보 URL 안내](https://developer.apple.com/help/app-store-connect/manage-app-information/manage-app-privacy), [Apple 지원 URL 안내](https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information/).

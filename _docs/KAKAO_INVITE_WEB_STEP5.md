# 카카오톡 초대 Phase 3 스텝 5 검증 결과

2026-12-14 · 공개 배포 확인, API 프록시 보완, Stage 통합 인수 조건

## APK 정책 프록시 적용 후 재검증

운영자가 `/download/release`를 적용한 뒤 HTTPS GET 200과 운영 API의 Android APK 정책 응답 전체가 일치함을 확인했다. 클라이언트가 다른 플랫폼 쿼리를 보내도 Android APK 정책으로 고정됐다. 공개 `/download`를 Android 환경으로 설정한 Chrome에서 열었을 때 `1.4.0 (1)`·`66.2 MB`와 `APK 다운로드` 버튼이 표시됐고, 링크는 내부 빌드 11의 공식 APK를 가리켰다. APK HEAD는 200이며 정책의 파일 크기와 일치했다. 이번 재검증 범위는 다운로드 정책과 화면이다.

## 초기 공개 HTTPS 점검

| 경로 | 결과 |
|---|---|
| `www`의 `/download`, `/invite/{token}` | 두 배포 HTML 모두 HTTPS 200이며 저장소의 `standalone/` 원본과 바이트가 일치했다. 초대 페이지는 `Cache-Control: no-store`, `Referrer-Policy: no-referrer`를 반환했다. |
| `www`의 `/download/release`, `POST /invitation-status` | 둘 다 HTTP 404다. 공개 페이지를 실제 Chrome으로 열어 APK 버튼이 숨겨진 조회 오류와 초대 사용 불가 화면을 각각 재현했다. 브라우저의 CSP 오류는 없었다. |
| Android·iOS 연결 파일 | 두 URL은 리다이렉트 없이 200과 `application/json`을 반환했고 저장소 JSON과 일치했다. |
| 카카오 메시지 PNG | `/assets/kakao/friend-invite.png` 및 `/assets/kakao/group-invite.png`는 모두 404였다. |
| 기존 서비스 | `/support`, `/privacy`, `/support-board-terms` 및 운영·Stage API health는 200이었다. |
| APK | 운영·Stage 정책이 모두 `1.4.0`, 내부 빌드 `11`, 표시 번호 `1`을 반환했다. 공식 APK의 HEAD·전체 GET은 200이었다. `66,167,950`바이트, SHA-256, APK 서명, 패키지 `com.hspark.shiftmate`, 내부 빌드 `11`이 정책과 일치했다. |
| Stage | `stage-www.shiftmate.co.kr`과 `stage-open.shiftmate.co.kr`은 DNS에서 해석되지 않았다. Stage OpenAPI는 200이며 기존 계정 지정 그룹 초대 경로를 제공한다. Phase 2의 `/api/v1/invitations/public-status`는 OpenAPI에 없고 합성 요청은 401이었다. |

일반 HTTPS `/invite/{token}` 요청의 합성 값은 `/var/log/nginx/access.log` 또는 `error.log`에 남지 않았다. 같은 형식의 합성 값이 HTTP→HTTPS 리다이렉트 요청과 경로 정규화 뒤 `/support`에 도달한 HTTPS 요청에서는 공용 `access.log`에 기록됐다. 활성 `www` 설정은 초대 location의 접근 로그만 끄고 vhost 전체에는 고정 경로 로그를 적용하지 않았다. 확인한 Alloy 설정은 Stage·운영 컨테이너 로그를 수집한다. Nginx 호스트 파일의 Loki 수집은 별도 작업이다.

## 적용 준비와 검증

- [API 경로 스니펫](app_store_web/nginx/shiftmate-invite-api.conf)에 `/download/release`와 `/invitation-status`를 분리했다. 기존 HTML location과 동일한 이름의 location을 추가할 필요 없이 웹 vhost에 포함할 수 있다. [공유 프록시](app_store_web/nginx/shiftmate-invite-proxy.conf)는 경로별 보안 헤더와 고정 경로 로깅을 적용한다.
- Stage 서버의 격리된 루프백 Nginx에서 `nginx -t`와 HTTPS 검증을 통과했다. 실제 Stage API에 연결한 `/download/release`는 `1.4.0` 빌드 `11`을 반환했다. 기존 HTML·APK location 공존, 초대 조회 비활성화 시 `503`, HTTP 리다이렉트·경로 정규화·상태 오류에서 합성 토큰 로그 미검출도 확인했다.
- 현재 공개 www와 HTTP vhost는 root 소유이며 이 세션에서 비대화형 `nginx -t` 권한을 확인할 수 없었다. 공개 설정 변경, DNS 발급, Phase 2 API 배포는 적용하지 않았다. [기존 www에 적용할 설정](app_store_web/DEPLOY_GUIDE.md#2026-12-14-기존-www에-api와-로그-연결)

## Stage 인수 완료 조건

1. Stage 웹 DNS·TLS·vhost를 준비하고 초대 HTTP·HTTPS 진입 모두에 고정 경로 로그를 적용한다. 공개 Stage에서 두 종류의 로그 누락을 합성 값으로 재검증한다.
2. `GET /download/release` 200과 정책·화면·공식 APK의 일치를 확인한다. 친구·그룹 PNG의 공개 200과 원본 해시 일치를 확인한다.
3. Phase 2 공개 상태 API가 배포되면 상태 조회를 활성화한다. Stage에서 생성한 친구·그룹 초대의 `200`, 만료·폐기의 `404`, 일시 장애 및 요청 제한을 실제 응답으로 검증한다. Phase 4 빌드에서 앱 열기와 토큰 전달을 확인한다.

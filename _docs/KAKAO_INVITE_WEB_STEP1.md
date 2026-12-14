# 카카오톡 초대 Phase 3 스텝 1 결과

2026-12-14 · 환경 확인 및 공개 상태 조회 계약안

## Stage 웹과 운영 구성

| 항목 | 읽기 전용 확인 결과 | 적용할 작업 |
|---|---|---|
| Stage API | `https://stage-api.shiftmate.co.kr/api/v1/health`와 `/api-docs/openapi.json`은 200이다. OpenAPI에서 확인된 초대 경로는 계정 지정용 `/groups/{group_id}/invitations`다. | 기존 Stage API를 초대 상태 조회 업스트림으로 사용한다. Phase 2가 공개 상태 API를 구현하면 Stage OpenAPI와 모의 응답의 계약을 대조한다. |
| Stage 웹 | 서버의 활성 Nginx vhost에 Stage 웹 전용 이름이 없다. `stage-www.shiftmate.co.kr`, `stage.shiftmate.co.kr`은 공개 DNS 조회에서 해석되지 않았다. | `stage-www.shiftmate.co.kr`을 후보로 잡는다. 웹 배포 때 DNS·TLS·전용 vhost를 함께 구성한다. 웹 화면과 모의 API 개발은 먼저 진행할 수 있다. |
| 운영 웹 | `/etc/nginx/sites-available/shiftmate-www`가 `www.shiftmate.co.kr`을 제공한다. `/support`, `/privacy`, `/support-board-terms`는 HTTPS 200, 설치 안내 `/download`는 404였다. 기존 버전별 APK는 `/var/www/shiftmate/download/`에서 제한된 파일명 패턴으로 제공한다. | 신규 `/download`는 exact location으로 등록한다. APK 설치 안내는 현재 배포 정책 응답의 버전·크기·URL을 사용한다. `/.well-known/`의 연결 파일 두 개는 각 HTTPS vhost에 exact location으로 둔다. 기존 인증서 갱신 경로는 HTTP vhost에서 제공된다. [기존 배포 가이드](app_store_web/DEPLOY_GUIDE.md) |
| Nginx 로그 | 운영 www는 별도 로그 지시문이 없어 `/var/log/nginx/access.log`와 `error.log`를 상속한다. 운영·Stage API vhost는 각각 `shiftmate_center_access.json`·`shiftmate_center_error.log`, `shiftmate_stage_access.json`·`shiftmate_stage_error.log`를 사용한다. | 초대 경로의 접근 로그는 고정 경로명을 사용한다. 오류·내부 리다이렉트에서 상위 로그로 원문이 빠지는지도 Stage에서 확인한다. |
| Alloy → Loki | `shiftmate-observability-stage-alloy-1`과 Loki 컨테이너가 실행 중이었다. 확인한 Alloy 설정은 Stage·운영 Docker 로그를 각각 처리한 뒤 Loki로 보낸다. 이 설정에는 Nginx 호스트 access/error 파일을 읽는 소스가 없다. | Phase 3 로그 검증에 Nginx 원본 파일과 Loki 결과를 모두 포함한다. 초대 웹 로그를 Loki에 연결할 때는 토큰이 제거된 전용 로그만 연결한다. |

카카오톡 공유 버튼에서 자체 `/download`를 사용할 수 있는지 기록된 실기기 결과는 확인하지 못했다. Stage의 기본 테스트 흐름은 초대 HTTPS 링크 → 웹 안내 → 플랫폼별 설치다. 카카오 콘솔의 Android 스토어 URL 동작은 템플릿 확정 전에 별도로 인수한다. 앱 링크 전달값은 `/invite/{token}`과 카카오 네이티브 실행 인자 `action=invite`, `invite_token`을 사용한다. [Phase 3 계획](KAKAO_INVITE_WEB_INFRA_PLAN.md#3-플랫폼-연결과-phase-4-인계)

## 공개 상태 조회 계약안

웹 브라우저는 현재 웹 호스트의 `POST /invitation-status`로 요청한다. Nginx는 운영·Stage별 API의 `POST /api/v1/invitations/public-status`에만 연결한다. 앱에서 로그인 후 상세 정보를 조회하는 경로와 분리한다. 웹 프록시는 인증 헤더·쿠키·Referer를 넘기지 않고, 브라우저가 `Origin`을 보내면 해당 환경의 웹 주소와 일치하는지 확인한다. API 공개 라우트는 Express의 가입 완료 미들웨어 앞에 연결한다. [현재 라우터 순서](../../shift_calendar_server/src/routes/index.ts)

```json
{"invite_token":"<발급된 초대 토큰>"}
```

`Content-Type: application/json`이며 본문에는 `invite_token` 문자열 한 개를 사용한다. URL의 토큰에서 한 개 경로 세그먼트만 읽고 쿼리의 값은 사용하지 않는다. 토큰의 허용 문자와 길이는 Phase 2의 생성기·검증기와 동일한 규칙을 공유한다. 정확한 형식이 확정될 때까지 웹은 토큰을 변형하지 않고 서버 상태를 기준으로 화면을 표시한다. 초대의 존재 여부·유효기간·폐기·사용 한도·초대 권한·환경은 Phase 2 서버가 확인한다. 공개 조회를 반복하거나 카카오 미리보기가 페이지를 열어도 사용 횟수·친구 관계·그룹 가입 상태에 변화가 없어야 한다.

| HTTP | 응답 예 또는 조건 | 화면 동작 |
|---|---|---|
| `200` | `{"success":true,"data":{"invite_type":"FRIEND_INVITE"}}`. 그룹 값은 `GROUP_INVITE`다. | 유형별 안내와 설치·앱 열기 버튼을 표시한다. |
| `400`, `413`, `415` | 본문 형식 오류는 `VALIDATION_ERROR`. 크기 및 미디어 유형 거부는 HTTP 상태를 기준으로 처리한다. | 링크를 다시 여는 공통 안내를 표시한다. |
| `404` | `INVITATION_UNAVAILABLE`. 미등록·형식이 잘못된 토큰·만료·폐기·횟수 소진·권한 상실·환경 불일치에 공통 응답을 사용한다. | “이 초대 링크를 사용할 수 없어요”를 표시한다. |
| `429` | `INVITATION_STATUS_RATE_LIMITED`. 제한 계층에서 남은 대기 초를 계산할 수 있으면 `Retry-After`를 제공한다. | 잠시 후 다시 시도할 수 있음을 안내한다. |
| `5xx` 또는 네트워크 실패 | 일시 장애. API가 응답을 구성할 수 있으면 `INVITATION_STATUS_UNAVAILABLE`을 사용한다. | 새로고침이나 재시도를 안내한다. 초대 사용 불가로 처리하지 않는다. |

API 오류는 기존 `success`, `error.code`, `error.message`, `request_id` 응답 형태를 따른다. Nginx가 직접 반환하는 오류는 웹에서 HTTP 상태만으로 표시할 수 있게 한다. `Cache-Control: no-store`는 전체 응답에 적용한다. 응답에는 이름·전화번호·그룹명·그룹 구성원·사용자 ID·토큰 원문이 들어가지 않는다. Stage의 초기 요청 제한은 클라이언트당 분당 30회, 본문 상한은 1 KiB를 제안한다. 실제 공유 테스트 후 수치를 확정하고 기존 로그인 요청 제한과 독립시킨다. 요청 상관관계는 서버가 생성한 `X-Request-ID`를 이용하며, 공개 프록시에서 브라우저가 보낸 값을 그대로 전달하지 않는다. [현재 요청 ID 처리](../../shift_calendar_server/src/middlewares/requestContext.ts) · [현재 로그인 요청 제한](../../shift_calendar_server/src/middlewares/rateLimit.ts)

## 구현 인계 기준

- **웹 착수** — `200`의 두 유형, `404`, `429`, `5xx`를 모의 응답으로 연결한다. 토큰은 화면 문구나 외부 링크에 삽입하지 않는다.
- **Stage 연동** — 후보 웹 호스트의 DNS·인증서·vhost와 Phase 2 API가 준비되면 실제 조회를 연결한다. 운영 토큰이 Stage에서, Stage 토큰이 운영에서 `404`가 되는지 확인한다.
- **로그 인수** — 합성 토큰을 사용해 Nginx access/error, Express와 Loki를 각각 확인한다. Nginx 호스트 로그에 토큰이 남아 있지만 Loki 검색 결과에 없으면 실패로 처리한다. 전용 로그를 수집한 뒤 고정 경로명과 `request_id`로 검색할 수 있는지도 확인한다.

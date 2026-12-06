# 앱 내 익명 고객 지원 게시판 백엔드·DB 계획

2026-11-30 · 구현 제안

대상은 인접 `shift_calendar_server` 저장소다. 인증된 사용자가 익명으로 문의하고 운영자가 접수·검토·답변·공개 여부를 관리할 수 있게 한다. [프론트엔드 화면과 인수](SUPPORT_BOARD_FRONTEND_IMPLEMENTATION_PLAN.md)

## 현재 서버에서 재사용할 경계

- Express 4·TypeScript의 `/api/v1` 라우터 뒤에 JWT, 활성 계정, 프로필 완료 검사를 적용한다. 게시판 Router는 프로필 완료 검사 뒤, 여러 경로를 받는 캘린더·친구 라우터 앞에 장착한다. `express-validator → validateRequestMiddleware → Controller → Service → Sequelize → PostgreSQL` 흐름을 사용한다. [API 등록](../../shift_calendar_server/src/routes/index.ts) · [프로필 진입 검사](../../shift_calendar_server/src/middlewares/profileSetup.ts) · [입력 검증](../../shift_calendar_server/src/middlewares/validateRequest.ts)
- 현행 `users.user_id`를 문의 소유권과 답변 연결에 사용한다. 두 Flutter drawio는 예전 `calendars`·`calendar_shares` 구조를 포함한다. 운영 마이그레이션은 서버 모델과 초기화 DDL, 이미 반영된 증분 SQL을 대조한다. 게시판의 접근 제어는 일정·근무표의 친구 공개 레벨과 독립적이다. [스키마 도면](../schema.drawio) · [일정 공개 도면](../visibility_flow.drawio) · [서버 초기화 DDL](../../shift_calendar_server/migrations/final_schema.sql)
- 웹 고객 지원은 별도로 제공되는 공개 페이지이며 운영 연락처와 계정·개인정보 안내를 제공한다. 게시판 출시와 장애 전환 때 같은 주소를 사용한다. [웹 고객 지원 배포 가이드](../../shift_calendar_server/_docs/app_store_web/DEPLOY_GUIDE.md)

## 게시와 답변 정책 제안

| 항목 | 1차 구현 기준 |
| --- | --- |
| 분류 | `BUG_REPORT` 오류 접수, `USAGE_QUESTION` 기능 문의, `FEATURE_REQUEST` 신규 기능 요청 |
| 글 공개 | API 요청에서 `audience`를 생략하면 `PRIVATE`로 처리한다. Flutter는 공개 스위치 상태에 따라 `BOARD` 또는 `PRIVATE`를 명시한다. `PRIVATE`는 작성자와 운영자만 읽는다. `BOARD`는 `PENDING`으로 접수하고 운영자 승인 시 `PUBLISHED`가 된다. 공개 글은 활성 상태의 로그인·프로필 완료 사용자에게 보인다. 운영자가 내리면 `HIDDEN`으로 바꾸고 작성자는 내 문의에서 결과를 확인한다. 작성자가 삭제하면 `WITHDRAWN`으로 전환해 두 목록과 상세에서 즉시 제거한다. 비공개로 접수한 글의 공개 전환은 지원 범위에서 제외한다. |
| 문의 진행 | 접수 `RECEIVED`, 검토 `IN_REVIEW`, 답변 `ANSWERED`, 종료 `CLOSED`. 첫 답변 또는 재답변 시 답변 완료로 바꾼다. 작성자 추가 설명 시 검토 중으로 돌아간다. 운영자가 종료하면 쓰기를 닫는다. |
| 대화 | 작성자의 추가 설명은 항상 `OWNER_ONLY`다. 공식 답변도 기본은 `OWNER_ONLY`다. `PUBLISHED` 글에서 운영자가 공개를 명시해 새로 보낸 공식 답변만 `BOARD`로 노출된다. 기존 비공개 답변의 공개 범위는 고정한다. 공개 상세에서는 비공개 답변과 추가 설명의 본문·건수·시각을 제외하고, 비공개 대화 진행 상태는 내 문의에서 표시한다. |
| 익명 | 일반 응답은 `익명` 또는 `개발자` 라벨과 현재 사용자 기준 권한만 내보낸다. 서버는 계정 ID로 소유권·신고·차단을 처리한다. 다른 사용자의 계정 ID, 프로필·연락처, 여러 글을 연결할 수 있는 작성자 식별자를 응답에 넣지 않는다. 운영 CLI 기본 출력도 문의와 사건 번호를 중심으로 구성하고 계정 연결 조회는 필요한 운영 권한에 한정한다. |
| 계정 탈퇴 | 글과 답변은 보존한다. 작성자 계정이 삭제되면 글의 `author_user_id`를 `NULL`로 바꾼다. 이미 공개된 글과 공개 답변은 계속 표시하고 작성자 라벨은 `익명`이다. 비공개·검토 대기·숨김·철회 글과 비공개 대화는 기존 공개 제한을 적용한다. 탈퇴 접수 후에는 운영 승인과 새 답변을 닫는다. |
| 신고와 차단 | 게시글·익명 작성자·개발자 공개 답변을 신고할 수 있다. 작성자 숨기기는 선택한 공개 글의 내부 작성자에 적용해 해당 사용자의 공개 글을 내 목록·상세에서 제외한다. 작성자 계정이 탈퇴 중이거나 삭제된 경우에도 글과 공개 답변을 신고할 수 있다. 작성자 신고·차단은 활성 계정에 적용한다. 운영자는 신고를 검토해 긴급 숨김·답변 제거·게시판 글쓰기 제한을 적용하고 결과를 기록한다. |

Apple의 사용자 생성 콘텐츠 지침은 유해 콘텐츠 필터링, 신고와 적시 대응, 악용 사용자 차단, 개발자 연락 경로를 요구한다. Google Play는 약관 또는 사용자 정책 동의, 지속적인 관리, 콘텐츠·사용자 신고와 차단을 요구한다. 공개 활성화 전 앱에서 위 동작과 운영자 처리까지 인수하고 스토어 제출 정보에 반영한다. [Apple App Review Guidelines 1.2](https://developer.apple.com/app-store/review/guidelines/#user-generated-content) · [Google Play 사용자 생성 콘텐츠 정책](https://support.google.com/googleplay/android-developer/answer/9876937?hl=ko)

Apple의 계정 삭제 안내는 공개 텍스트 게시글을 삭제 대상에 포함한다. Google Play도 계정에 연결된 사용자 데이터의 삭제를 요구한다. 글을 남기는 제품 설계의 스토어 적용 여부와 본문에 남은 개인정보의 처리 기준은 출시 전에 확인한다. [Apple 계정 삭제 안내](https://developer.apple.com/help/app-review/guideline-reference/5-1-1-account-deletion/) · [Google Play 사용자 데이터 정책](https://support.google.com/googleplay/android-developer/answer/10144311?hl=ko)

## API 인계 계약 초안

아래 경로의 공통 접두사는 `/api/v1/support-board`다. 게시판 API는 `success`, `data`와 실패 시 `error.code`, `error.message`, `request_id`를 제공한다. 성공 응답에도 요청 ID를 포함한다. 운영 도구의 호출은 별도 권한 경계에 둔다.

| 메서드와 경로 | 계약 제안 |
| --- | --- |
| `GET /capabilities` | `mode`는 `OFF`, `READ_ONLY`, `OPEN` 중 하나다. 게시가 활성 상태이면 약관 버전·열람 경로와 현재 계정의 동의 여부를 반환한다. |
| `POST /terms-acceptances` | 현재 약관 `version` 동의를 기록한다. 같은 버전의 중복 동의는 성공으로 처리한다. |
| `GET /posts?scope=board\|mine` | 유형·`cursor`·`limit` 필터와 `items`, `next_cursor`를 계약에 포함한다. 공개는 `published_at DESC, post_id DESC`, 내 문의는 `created_at DESC, post_id DESC`를 기준으로 한다. 작성자용 요약에만 문의 상태·마지막 개발자 답변 시각을 포함한다. |
| `POST /posts` | 유형, 제목, 본문과 `audience=PRIVATE\|BOARD`를 받는다. JWT에서 작성자를 결정한다. 성공 201에는 `post_id`, 노출 상태와 진행 상태를 반환한다. |
| `GET /posts/:post_id` | 현재 사용자에게 허용된 글 필드와 답변 첫 페이지를 반환한다. `is_mine`·`can_reply`·`can_report`에 더해 `can_report_author`·`can_block_author`로 작성자 대상 동작을 표시한다. 운영자 조회는 별도 CLI를 사용한다. |
| `GET /posts/:post_id/replies?cursor=…` | 같은 열람 정책으로 허용된 답변만 고정 정렬·커서로 반환한다. 비공개 답변은 공개 응답의 커서나 건수에 포함하지 않는다. |
| `POST /posts/:post_id/replies` | 작성자만 비공개 추가 설명을 보낸다. 종료, 삭제, 글쓰기 제한과 약관을 확인한다. |
| `DELETE /posts/:post_id` | 작성자 요청 시 즉시 공개 철회와 삭제 표시를 처리한다. 같은 삭제 재요청은 같은 성공으로 처리한다. |
| `POST /posts/:post_id/reports` | 공개 글에서 `target=POST\|AUTHOR\|OFFICIAL_REPLY`, 열거형 사유 및 답변 신고 시 공개 `reply_id`를 받는다. 작성자 신고는 글에서 대상 계정을 확인하고 동일 작성자의 여러 글에서 들어온 같은 신고자의 신고를 통합한다. 해당 글의 작성자가 탈퇴 중이거나 삭제됐으면 작성자 신고에 409 `SUPPORT_AUTHOR_UNAVAILABLE`을 반환한다. |
| `POST /blocks`, `GET /blocks`, `DELETE /blocks/:block_id` | 생성은 현재 볼 수 있는 공개 `post_id`를 입력으로 받는다. 해당 글의 작성자가 탈퇴 중이거나 삭제됐으면 409 `SUPPORT_AUTHOR_UNAVAILABLE`을 반환한다. 조회는 차단 항목 ID와 일시만 반환하며 현재 사용자만 해제할 수 있다. |

- 권한을 먼저 확인하고 타인의 비공개·검토 대기·숨김·삭제 글과 차단한 작성자의 공개 글은 일반 상세에서 404 `SUPPORT_POST_NOT_FOUND`로 통일한다. 작성자 본인은 숨김 글도 내 문의에서 확인한다. 인증·프로필·탈퇴 진행은 기존 오류 계약을 따른다.
- 기본 필드는 글의 `post_id`, `category`, `title`, 상세의 `body`와 노출에 맞는 시각이다. 작성자 응답에는 `publication_status`, `workflow_status`, `last_developer_reply_at`을 더한다. 답변은 `reply_id`, `author_kind`, `body`, `created_at`을 반환하고, 작성자가 열람할 때 `audience`를 제공한다. 시각은 UTC ISO 8601로 전달한다.
- 초깃값 제안은 제목 1~100자, 글 본문 1~4,000자, 추가 설명·답변 1~2,000자, 한 페이지 20개·최대 50개다. 필드 공백과 Unicode 길이 계산, UUID·허용 enum 및 커서 범위를 양쪽 계약 테스트로 맞춘다. 일반 JSON 텍스트를 저장하고, 화면에서 사용자 HTML·자동 링크를 실행하지 않는다.
- 글쓰기·추가 설명은 `Idempotency-Key`를 필수로 받는다. 사용자·동작·대상·키로 중복을 막고 정규화 요청 해시를 비교한다. 최초 처리와 응답 식별자는 같은 트랜잭션으로 기록한다. 재시도에도 현재 읽기 권한을 확인한 뒤 같은 내용은 최초 결과를 재사용하고, 다른 내용이면 409 `IDEMPOTENCY_CONFLICT`를 반환한다.
- 검증은 400 `VALIDATION_ERROR`, 약관 갱신·종료는 409, 쓰기 제한은 403을 사용한다. 계정별 한 시간 구간에 새 문의(`POST /posts`)는 공개·비공개를 합쳐 10건, 작성자 추가 설명(`POST /posts/:post_id/replies`)은 모든 문의를 합쳐 100건까지 허용한다. 두 동작의 카운터는 독립적이다. 성공해 커밋된 새 요청만 한 건으로 계산하며 같은 키로 성공 결과를 다시 받는 재시도에는 추가 집계가 없다. 한도에 도달한 동작의 새 요청은 429와 다음 시간 구간까지 남은 초를 `Retry-After`로 반환한다. 읽기·신고는 각각의 호출 한도를 따른다.
- 기능 비활성·의존성 장애는 503과 구분 가능한 오류 코드를 반환한다. 기능 확인 자체가 404면 Flutter는 구 서버로 처리한다. 상세 오류 코드와 필드 오류의 스키마는 OpenAPI에서 확정한다.
- 응답은 인증별 `private, no-store`를 적용한다. 공개 목록·상세는 `PUBLISHED`, 삭제 표시, 조회자의 작성자 차단을 함께 확인한다. 탈퇴 진행 또는 계정 삭제 후에도 이 조건을 만족하는 글은 익명으로 읽을 수 있다. 작성자 ID가 `NULL`인 글에서는 소유권과 계정 대상 동작 권한을 `false`로 반환한다. 목록은 허용 행을 먼저 필터링한 뒤 페이지를 만든다. [현행 API 응답 헤더와 요청 로그](../../shift_calendar_server/src/index.ts) · [OpenAPI 등록](../../shift_calendar_server/src/openapi.ts)

## DB와 트랜잭션

| 예정 테이블 | 역할과 인덱스 |
| --- | --- |
| `support_posts` | UUID PK, `author_user_id`는 `users.user_id`를 참조하는 nullable FK `ON DELETE SET NULL`이다. 카테고리·제목·본문, 생성 시 공개 범위, 노출·진행 상태, 공개·수정·삭제 시각을 저장한다. 공개 부분 인덱스와 작성자별 생성 시각/ID 인덱스를 둔다. |
| `support_replies` | 글 FK, 작성 주체, 공개 범위, 본문과 시각·숨김 상태를 저장한다. 글·시각·ID 순 인덱스로 조회한다. 작성자 메시지는 글과 작성 주체로 연결하고 별도 사용자 ID를 저장하지 않는다. 공식 답변은 내부 운영자 식별자로 연결한다. |
| `support_reports`, `support_user_blocks` | 신고자와 대상 종류별 부분 고유 인덱스를 둔다. 대상 키는 글 신고 `post_id`, 작성자 신고 `reported_author_user_id`, 답변 신고 `reply_id`다. 답변 신고는 `(post_id, reply_id)` 복합 FK로 같은 글의 답변을 참조하며 저장 시 공식 답변·`BOARD`·숨김 여부를 검사한다. 차단은 차단자·대상 계정에 복합 고유 제약을 둔다. |
| `support_terms_acceptances`, `support_idempotency_receipts` | 계정별 동의 버전과 요청 중복 제거 정보를 저장한다. 영수증에 `UNIQUE NULLS NOT DISTINCT (user_id, operation, target_post_id, idempotency_key)`를 적용한다. 첫 문의 생성의 `target_post_id`는 `NULL`, 추가 설명은 대상 글 ID다. 영수증은 요청 원문 없이 저장하고 만료 시 정리한다. |
| `support_write_rate_limits` | 계정·작성 동작·시간 구간을 복합 PK로 하고 사용 건수와 만료 시각을 저장한다. 만료 인덱스로 지난 구간을 정리하고 계정 삭제 시 카운터도 제거한다. |
| `support_moderation_actions`, `support_write_restrictions` | 운영자 처리 이력과 게시판 쓰기 제한을 저장한다. 감사 이력은 운영자·대상 객체·작업·시각·사유 코드만 남기며 보유 범위를 정한다. |

- 승인·답변·추가 설명과 작성자 대상 신고·차단은 대상 작성자 계정 행을 잠그고 `ACTIVE`를 확인한 뒤 글 행을 잠가 권한과 상태를 재확인한다. 여러 계정 행을 잠그는 요청은 사용자 ID 순으로 잠근다. 숨김·삭제는 글 행 잠금과 상태 전이 검사를 적용한다. 운영 명령과 변경 이력은 같은 트랜잭션으로 기록한다. 공개 범위를 생성 후 비공개에서 공개로 바꿀 수 없도록 제약과 서비스 검증을 둔다.
- 새 글·추가 설명은 트랜잭션에서 계정 행을 잠근 후 요청 영수증을 먼저 확인한다. 최초 요청에만 PostgreSQL의 계정·작성 동작·시간 구간별 카운터를 원자적으로 갱신하고 글·답변 변경과 영수증을 함께 커밋한다. [공유 카운터 구현 예](../../shift_calendar_server/src/services/phoneVerificationService.ts#L54)
- DB 반영은 기존 PostgreSQL 데이터 위에 적용하는 증분 SQL, Sequelize 모델·연관관계, 초기화 DDL로 구성한다. 적용 전후 제약·인덱스·기존 데이터 영향·구 서버 기동을 격리 DB에서 검사한다. 운영 DB에는 초기화 DDL의 스키마 초기화 구문을 사용하지 않는다.
- 탈퇴 워커가 사용자 행을 지우는 트랜잭션에서 작성자 FK를 `NULL`로 바꾼다. 계정에 연결된 신고·차단·동의·영수증·쓰기 제한·카운터를 같이 정리한다. 보존하는 운영 이력은 탈퇴 계정 ID를 참조하지 않는 범위로 제한한다. 전환 전후 공개 글 노출, 비공개 범위, 구 워커의 탈퇴 완료, 백업 복원 후 계정 연결 제거 재적용과 보관 종료 배치를 확인한다. [현행 회원 탈퇴 처리](../../shift_calendar_server/src/services/accountDeletionService.ts#L171)

## 운영 도구·환경 설정

- 1차 운영은 접근이 통제된 서버 환경에서 내부 CLI를 사용한다. 대기열 분류·상세 확인 → 접수 검토·공개 승인 → 공식 답변·종료 → 신고 처리·글 숨김·글쓰기 제한 순으로 처리한다. 기존 내부 삭제 운영 CLI의 실행 패턴을 참고한다. 운영자 권한은 식별 가능한 개별 운영 계정에 부여하며 일반 사용자 JWT나 그룹 `ADMIN`에 부여하지 않는다. 담당자와 당직 대체자, 신고·응답 목표 시간 및 에스컬레이션을 출시 전에 확정한다. [현재 내부 운영 CLI 예](../../shift_calendar_server/src/scripts/accountDeletionOps.ts)
- 공개 전에는 개인정보·토큰·유해 표현의 서버 검사로 자동 차단 또는 검토 대기시키고, 운영자 대기열에서 공개 글과 공개 공식 답변을 확인한다. 반복 요청은 인스턴스 간 공유되는 계정별 한도를 적용하고, 신고 처리와 정상 읽기에 별도 한도를 둔다. 로그·오류 응답·모니터링에는 본문, 연락처, 신고 원문, 인증 토큰을 수집하지 않는다. 요청 ID, 오류 코드, 대기 건수·최장 대기 시간과 응답 지표를 수집한다.

| 설정 제안 | 역할과 환경별 적용 |
| --- | --- |
| `SUPPORT_BOARD_MODE=OFF\|READ_ONLY\|OPEN` | 기본 `OFF`. 로컬·Stage에서 `OPEN` 인수 후 Center에서 활성화한다. `READ_ONLY`는 읽기·신고·차단·삭제를 허용한다. 신규 글·추가 설명·공개 승인·새 답변은 중단한다. `OFF`는 기능 확인과 외부 웹 지원을 남기며 사용자 게시판 데이터 API를 잠근다. 운영자 숨김·삭제와 탈퇴 정리는 계속 제공한다. |
| `SUPPORT_BOARD_TERMS_VERSION` | 공개·비공개 첫 제출 전에 확인할 이용 규칙 버전. `OPEN`에서는 필수다. 변경 시 새 제출과 추가 설명에서 재동의를 받는다. |
| `SUPPORT_BOARD_POST_LIMIT_PER_HOUR` | 계정당 새 문의의 시간당 한도. 초기 기본값은 `10`건이며 PostgreSQL에서 사용 건수를 API 인스턴스 간에 공유한다. |
| `SUPPORT_BOARD_REPLY_LIMIT_PER_HOUR` | 계정당 작성자 추가 설명의 시간당 한도. 초기 기본값은 `100`건이며 PostgreSQL에서 사용 건수를 API 인스턴스 간에 공유한다. |
| 보유·파기 설정 | 문의·답변, 신고 및 운영 이력의 보유기간과 만료 작업 주기를 운영자와 확정한다. 문서는 현재 이메일 문의 보유 조항과 별도로 앱 게시판의 계정 연결, 공개 범위와 파기 방식을 설명한다. |

## 구현·검증·배포 순서

| 작업 | 결과와 인수 조건 |
| --- | --- |
| BE-01 계약과 운영 범위 | 공개·비공개 응답 예시, 오류·커서·중복 계약, 이용 규칙과 운영자 권한을 확정한다. Flutter에 OpenAPI 초안과 샘플을 전달한다. |
| BE-02 DB | 증분 SQL, 모델과 초기화 DDL, 탈퇴 시 계정 연결 정리를 구현한다. 구 워커의 사용자 삭제와 공개 글 보존, `NULL` 대상의 동시 영수증 충돌을 검증한다. |
| BE-03 기본 API | 권한 검사, 기능 상태, 동의, 목록·상세·접수·추가 설명·삭제를 구현한다. 같은 시간 구간의 11번째 새 문의와 101번째 추가 설명에 각각 429가 반환되는지 확인한다. 한쪽 한도 소진 후 다른 동작의 쓰기, 한도 소진 후 성공 요청 재시도, 동시 쓰기의 초과 방지와 교차 계정 조회를 테스트한다. |
| BE-04 운영과 공개 기능 | CLI와 공개 검토, 공식 답변, 신고·차단·쓰기 제한, 감사 이력을 구현한다. 동일 작성자의 다른 글을 통한 신고 중복, 다른 글의 답변 및 비공개 답변 신고 거절, 운영 숨김을 검증한다. |
| BE-05 Stage 인수 | 두 사용자와 운영자로 탈퇴 전후 같은 공개 글의 `익명` 표시, 비공개 글·답변 제한, 글·공개 답변 신고 유지와 작성자 신고·차단 종료를 확인한다. 사용자 삭제 후 재가입 계정의 소유권, 구버전 앱/서버·운영 모드 전환, 공개 웹 링크, SQL 및 OpenAPI 계약을 검증한다. |
| BE-06 운영 전환 | 계정 연결이 끊긴 게시글의 보존 방식과 스토어 계정 삭제 정책을 대조하고 개인정보처리방침과 심사 메모에 반영한다. FE-05와 BE-05 인수 뒤 Center DB 스키마 → 서버 `OFF` 상태 배포 → 심사자가 볼 수 있는 검증 환경과 계정 준비 → 새 앱 배포와 기능 활성화 순으로 진행한다. |

### 예정 파일의 역할과 사용 예

| 서버 경로 | 역할·의존성·사용 예 |
| --- | --- |
| `migrations/add_support_board.sql`, `migrations/final_schema.sql` | PostgreSQL 증분 적용과 신규 DB 구성. 격리 DB에서 적용 전후와 재실행을 확인한다. |
| `src/routes/supportBoardRoutes.ts`, `src/controllers/supportBoardController.ts`, `src/services/supportBoardService.ts`, `src/models/` | API 입력과 권한·응답·트랜잭션을 분리한다. 사용자 앱의 목록 요청은 서비스의 공개 범위 필터와 Sequelize 모델을 사용한다. |
| `src/scripts/supportBoardOps.ts` | 배포 환경 운영 CLI. 서비스와 검증된 운영자 권한에 의존하며 대기 글 확인, 검토 완료, 공식 답변과 신고 조치에 사용한다. |
| `src/config/supportBoard.ts`, `src/openapi/supportBoardOpenApi.json`, `test/` | 모드·약관·상한, Flutter에 전달할 API 문서와 격리 테스트. Stage에서 모드 전환과 `/api-docs/openapi.json`의 사례를 검증한다. |

신규 쓰기 장애는 우선 `READ_ONLY`, 노출 사고나 잘못된 권한은 `OFF`로 전환한다. 새 앱에는 외부 웹 고객 지원이 표시되며, 기존 앱의 웹 링크도 사용할 수 있다. 서버 롤백 시 운영 데이터는 보존하고 구 이미지가 추가 스키마에서 동작하는지 검증한 뒤 전환한다. 스키마 물리 삭제는 수집 데이터가 없거나 보유·정리 절차를 거친 뒤 별도로 처리한다.

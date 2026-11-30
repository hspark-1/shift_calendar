# 고객 지원 게시판 ‘기타’ 유형 서버 구현 요청

2026-11-30 · 대상 저장소 `shift_calendar_server`

Flutter의 공개 게시판 분류와 문의 작성 화면에 **기타**를 추가했다. 두 화면에서 보내는 유형 코드는 `OTHER`다. 현재 서버의 게시글 API와 DB는 `BUG_REPORT`, `USAGE_QUESTION`, `FEATURE_REQUEST`를 허용한다. `OTHER`는 현재 신고 사유에도 쓰이며, 이번 요청은 게시글의 `category`에 값을 추가하는 작업이다. [유형 상수](../../shift_calendar_server/src/services/supportBoardPolicy.ts#L3) · [기존 DB 제약](../../shift_calendar_server/migrations/add_support_board.sql#L8)

## API와 DB 변경

| 대상 | 구현 요청 |
| --- | --- |
| `POST /api/v1/support-board/posts` | `category: "OTHER"`를 검증 통과시키고 `support_posts.category`에 저장한다. 예시 요청은 아래와 같다. `Idempotency-Key`, 약관, 한도, `PRIVATE`·`BOARD` 처리와 기존 201 응답을 적용한다. |
| `GET /api/v1/support-board/posts?scope=board&category=OTHER` | 공개 열람 조건을 충족하고 유형이 `OTHER`인 글에 기존 정렬과 커서를 적용한다. `scope=mine&category=OTHER`는 본인 글에 같은 필터를 적용한다. 유형 없는 목록에 기타 글을 포함한다. |
| 목록·상세 응답 | 게시글의 `category`가 `OTHER`이면 목록·상세 응답에도 같은 값을 반환한다. OpenAPI에 목록 필터, `SupportBoardPost`, `SupportBoardCreatePost`의 enum을 추가한다. |
| PostgreSQL | `support_posts.category`의 CHECK를 네 가지 유형으로 확장하는 증분 SQL을 추가한다. 실제 제약 이름과 정의를 조회하고 잠금 대기 상한을 적용한 트랜잭션으로 제약을 교체한다. 신규 DB에 쓰는 `final_schema.sql`도 같은 정의로 맞춘다. 기존 초기화 SQL과 증분 SQL의 문자열 일치 검사는 마이그레이션 순서에 맞춰 갱신한다. [통합 테스트 초기화](../../shift_calendar_server/test/supportBoardIntegration.test.cjs#L105) |

```json
{
  "category": "OTHER",
  "title": "기타 문의 제목",
  "body": "문의 내용",
  "audience": "PRIVATE"
}
```

- 구현 경로는 유형 상수, 라우터의 본문·쿼리 검증, OpenAPI, 증분 SQL과 최종 DDL이다. 현재 서비스는 유형 값을 저장하고 조회 범위별로 비교하므로 같은 흐름을 사용한다. [라우터](../../shift_calendar_server/src/routes/supportBoardRoutes.ts#L62) · [OpenAPI](../../shift_calendar_server/src/openapi/supportBoardOpenApi.json) · [조회 서비스](../../shift_calendar_server/src/services/supportBoardService.ts#L252)
- `SUPPORT_BOARD_MODE`와 앱 설정·웹 지원·차단 관리 경로는 기존 API 계약을 사용한다. 앱은 구 서버가 `OTHER`에 한해 `VALIDATION_ERROR`의 `category` 오류를 반환하면 이용 제한을 안내하고 작성 내용을 보존한다.

## 검증과 배포

1. 격리 PostgreSQL에서 기존 세 유형 데이터가 있는 DB에 증분 SQL을 적용한다. 신규 DB 초기화도 네 유형을 허용하는지 확인하고 허용 목록에 없는 값은 계속 거절되는지 검증한다.
2. 활성 계정으로 기타 문의를 비공개와 검토 후 공개로 작성한다. 승인 전에는 본인만 열람하고 승인 후에는 다른 사용자에게 공개 기타 필터와 전체 목록에 표시되는지 검증한다. 공개 기타 필터의 페이지 이동과 다른 분류의 커서 분리도 확인한다.
3. 기존 세 유형으로 조회·작성을 다시 확인하고 Stage DB 마이그레이션 → API 배포 → Flutter 조회·작성을 순서대로 인수한다. 롤백할 때는 이미 저장한 `OTHER` 행을 보존하고 읽기 전용 또는 비활성 모드를 사용한다. 이전 API 이미지 전환이 필요한 경우 추가 스키마에서 기존 조회가 동작하는지 확인한다.

이 요청서는 서버 구현과 Stage 인수에 사용한다. Flutter의 검증 항목과 화면 배치는 [프론트엔드 문서](SUPPORT_BOARD_FRONTEND_IMPLEMENTATION_PLAN.md)에 기록한다.

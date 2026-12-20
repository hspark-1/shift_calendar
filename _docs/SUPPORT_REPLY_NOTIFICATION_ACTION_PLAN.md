# 문의 답변 알림에서 답변 바로가기 작업계획

2026-12-20 · 서버·Flutter 구현 및 배포 인수 기준

알림 탭의 문의 답변 카드에서 **답변 보기**를 누르면, 같은 문의에 답변이 여러 개 있어도 해당 알림을 만든 답변이 문의 상세 상단에 표시된다. **전체 대화 보기**를 누르면 그 문의의 일반 상세 화면으로 전환한다. 뒤로가기는 알림 탭으로 돌아간다. 기기 푸시를 누르면 기존 알림 탭이 열린다.

## 변경 전 동작과 선택 이유

- 이전 서버는 `SUPPORT_REPLY`에 `payload: {}`, `actions: []`를 저장했다. 이전 Flutter는 `actions`로 버튼을 그렸지만 `navigate`에서 기존 친구·그룹 목적지를 처리했다. 구버전 앱에서도 동작하는 목록을 제공하기 위해 앱별 지원 표시를 사용한다. [답변 저장](../../shift_calendar_server/src/services/supportBoardOperationsService.ts) · [버튼 처리](../lib/features/friend/presentation/pages/notification_page.dart)
- 문의 상세는 답변을 작성 시각 오름차순으로 20건부터 조회한다. 목표 답변을 서버가 ID로 조회해 주면 대화가 길어도 페이지를 자동으로 순회할 필요가 없다. [문의 상세와 답변 페이지](../../shift_calendar_server/src/services/supportBoardService.ts)

## 서버 작업

### 1. 알림에 문의와 답변 ID를 저장한다

`sendOfficialSupportReply()`에서 실제 새 답변이 생성된 경우에 `notifications.payload`에 `{ "post_id": "<문의 UUID>", "reply_id": "<답변 UUID>" }`를 기록한다. 기존 답변 트랜잭션과 작성자 한정 수신, 자기 문의·추가 설명 제외, 동일 요청 키 재시도 규칙을 적용한다. `notifications.actions`에는 빈 배열을 저장한다. DB 필드와 푸시의 기존 `NOTIFICATIONS` 데이터 계약을 사용한다. [알림 모델](../../shift_calendar_server/src/models/Notification.ts) · [알림 생성과 발송 작업](../../shift_calendar_server/src/services/notificationService.ts)

### 2. 버튼을 지원하는 앱의 목록 응답에 액션을 추가한다

`GET /api/v1/notifications?page=1&limit=20&support_reply_action=1`에서 정확히 `support_reply_action=1`인 요청에만 버튼을 내려준다. `SUPPORT_REPLY`와 유효한 두 UUID가 있는 본인 알림에 대해서 아래 데이터를 구성한다. 목록의 조회 조건, 페이지, 미읽음 처리는 기존 계약을 따른다.

```json
{
  "notification_type": "SUPPORT_REPLY",
  "payload": {
    "post_id": "1ab7268d-2189-4a40-8763-bb078c968eeb",
    "reply_id": "28c7b6a9-1c02-47c7-9e60-e4782d84f29b"
  },
  "actions": [
    { "type": "navigate", "label": "답변 보기", "route": "/support-board/reply" }
  ]
}
```

지원 표시가 없는 요청과 대상 ID가 없는 과거 알림에는 기존 안내 문구와 빈 액션을 반환한다. 과거 답변 알림은 `post_id`와 `reply_id`의 연결 정보가 없어 버튼을 소급 생성하지 않는다. 버튼을 응답에서 구성하면 이전 서버로 복구할 때에도 저장된 알림에는 동작하지 않는 버튼이 남지 않는다. [현재 알림 조회](../../shift_calendar_server/src/services/friendService.ts)

### 3. 문의 상세에서 목표 답변을 바로 조회한다

- `GET /api/v1/support-board/posts/:post_id?focus_reply_id=<답변 UUID>`에 선택 인자를 추가한다. `express-validator`로 UUID 형식을 확인하고, 현재 로그인 계정이 문의 작성자인 경우에만 답변 집중 진입을 제공한다. `OPEN`과 `READ_ONLY`에서 읽을 수 있다.
- 기존 문의 상세 응답에 `focused_reply`를 추가한다. 기존 읽기 트랜잭션 안에서 `post_id`, `reply_id`, `author_kind='DEVELOPER'`, `hidden_at IS NULL`을 확인하고 기존 답변 직렬화를 사용한다. 대상 답변이 없거나 숨김 상태면 `focused_reply: null`과 열람 가능한 문의 상세를 돌려준다. 문의를 삭제했거나 작성자 권한이 없으면 기존 404 응답을 사용한다. 일반 상세 요청은 기존 응답과 답변 커서를 사용한다.
- 공식 답변 등록, 알림 목록의 지원 표시와 응답, 문의 상세의 `focus_reply_id`와 오류 계약을 OpenAPI에 반영한다. 기존 게시판 응답 래퍼, `private, no-store`, 요청 ID와 읽기 제한을 적용한다. [라우트](../../shift_calendar_server/src/routes/supportBoardRoutes.ts) · [OpenAPI](../../shift_calendar_server/src/openapi/supportBoardOpenApi.json)

## Flutter 작업

1. `NotificationService`의 목록 요청에 `support_reply_action=1`을 보낸다. 문의 답변 타입을 명시적으로 해석하고 `SUPPORT_REPLY`·`navigate`·`/support-board/reply`가 모두 일치하며 두 UUID가 유효할 때만 **답변 보기**를 표시한다. `route`는 앱에서 처리하는 고정 식별자로 사용한다. [알림 API](../lib/features/friend/data/services/notification_service.dart) · [알림 모델](../lib/features/friend/data/models/notification_model.dart)
2. `NotificationPage`에서 현재 가입 완료 계정을 확인하고 기존 계정 보호 루트인 `SupportBoardPage`로 `post_id`와 `reply_id`를 전달한다. 이 진입에서는 `SupportDetailPage`를 바로 연다. 화면 상단 뒤로가기와 시스템 뒤로가기 모두 알림 탭으로 복귀하고, 연속 탭은 상세 화면 한 개만 연다. 로그아웃이나 계정 교체 시 게시판 경로를 닫고 이전 요청을 취소한다. [알림 화면](../lib/features/friend/presentation/pages/notification_page.dart) · [게시판 계정 보호](../lib/features/support_board/presentation/support_board_page.dart)
3. `DioSupportBoardRepository`와 계정별 Riverpod 상태에서 `focus_reply_id`와 `focused_reply`를 연결한다. 알림에서 진입한 화면에는 서버에서 받은 답변을 기존 답변 카드로 먼저 표시한다. **전체 대화 보기**를 누르면 같은 문의 상세에서 일반 대화와 기존 페이지네이션을 표시한다. 첫 조회 로딩과 네트워크 재시도는 기존 상세 UI를 재사용한다. 서버가 `focused_reply: null`을 명시하면 `이 답변을 더 이상 볼 수 없어요.`를 표시하고 일반 대화를 보여준다. 이전 API가 필드를 생략하면 일반 대화를 표시한다. 문의 자체가 없으면 기존 상세의 접근 불가 안내를 사용한다. [문의 API](../lib/features/support_board/data/dio_support_board_repository.dart) · [문의 상세](../lib/features/support_board/presentation/support_detail_page.dart)

## 검증과 배포 순서

| 순서 | 완료 조건 |
| --- | --- |
| 1. 서버 | 작성자 전용·공개 답변에 올바른 두 ID가 저장된다. 중복 저장과 자기 알림이 생기지 않고 기기 푸시에 문의·답변 ID가 포함되지 않는다. 지원 표시가 없는 앱과 과거 알림에는 버튼이 없다. 인증 사용자·다른 계정·숨김 답변과 다른 문의의 답변 ID 요청을 HTTP 통합 테스트로 확인한다. |
| 2. Flutter | 알림 카드의 버튼으로 나중 페이지에 있는 답변까지 즉시 열고, 전체 대화 전환과 뒤로가기·광클·계정 교체·네트워크 실패를 검증한다. 구서버의 빈 액션, 유효하지 않은 대상, 기존 친구·그룹 버튼과 푸시 탭 이동을 위젯 테스트로 확인한다. |
| 3. Stage 및 운영 | 서버를 먼저 배포해 구버전 앱의 기존 표시를 확인한 뒤 새 Android·iOS 빌드에서 버튼과 뒤로가기를 확인한다. 전체 푸시 OFF에서도 알림 탭과 바로가기 동작을 확인한다. 앱과 서버의 단계별 배포가 가능하며 기존 API 호환 번호를 사용한다. |

문제가 있으면 서버가 액션을 구성하는 분기를 되돌려 버튼 노출을 중단한다. 이전 API로 복구해도 기존 알림에는 빈 액션이 저장되어 있으므로 목록 조회와 푸시 전달을 계속 사용할 수 있다. Flutter는 이전 빌드로 복구하거나 해당 지원 표시 전송을 되돌린다.

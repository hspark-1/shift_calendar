# 푸시 알림 수신 설정 — Express 서버 구현 계획

- 작성일: 2026-12-06
- 상태: **BE develop 소스 구현 확인 / 배포 전**. 인접 서버 `c9329f7`에서 단일 전체 푸시 계약을 구현했다. 실제 원본 API/DDL/worker 구현 및 로컬 검증은 [서버 가이드](../../shift_calendar_server/_docs/PUSH_NOTIFICATION_GUIDE.md) 및 서버 WORKLOG를 따르며, 본 문서는 계획/FE 인계 계약으로 유지한다. 이번 FE 작업에서 BE 소스·Stage·운영 DB/설정은 변경하지 않았다.
- 근거: FE HEAD `8c6127f`, BE develop HEAD `52c7452`의 로컬 코드 및 migration. 운영 스키마/FCM 발송은 이번에 직접 조회·변경하지 않았다.
- 연계: [FE 구현 계획](PUSH_NOTIFICATION_SETTINGS_FRONTEND_IMPLEMENTATION_PLAN.md), [현행 FE 푸시 가이드](PUSH_NOTIFICATION_GUIDE.md), [현행 BE 푸시 가이드](../../shift_calendar_server/_docs/PUSH_NOTIFICATION_GUIDE.md), BE ADR-0022 / FE ADR-0018.

## 1. 변경 전 구조와 변경 이유

| 확인한 서버 소스 | 실제 동작 |
| --- | --- |
| `src/routes/deviceRoutes.ts`, `src/controllers/deviceController.ts`, `src/services/deviceService.ts` | 인증 `PUT /api/v1/devices/current`로 설치 UUID/환경 단위 upsert. `push_permission_enabled`는 OS 권한 관측값이며, 권한과 target이 모두 유효하면 `is_active=true`. logout은 귀속/target/활성 상태를 지운다. |
| `src/models/UserDevice.ts`, `migrations/add_push_notification_support.sql` | 환경+installation 및 환경+FCM target 유일성. `provider_target IS NULL OR push_permission_enabled=true` 제약. 별도 사용자 수신 설정 없음. |
| `src/services/notificationService.ts` | `Notification.create` 후 enqueue flag와 지원 타입만으로 `PushJob.create`. 같은 도메인 transaction. |
| `src/workers/pushWorker.ts` | `claimJobs` → `prepareDelivery`에서 최신 활성 기기 한 대/재시도 시 고정 기기 확인 → `markSending` → `provider.sendBatch`. 사용자 수신 의사 확인 없음. |
| `src/services/firebasePushProvider.ts` | FCM notification+data payload 전송. background/종료 상태는 OS 표시 경로가 있으므로 Flutter만으로 전체 푸시 차단 불가. |

현행 스키마는 서버 `schema.drawio`의 `user_devices`, `push_jobs`, `push_deliveries`와 `migrations/final_schema.sql` 및 모델로 대조했다. FE의 AGENTS.md·`schema.drawio`·`visibility_flow.drawio`는 초기 구조/공유 정책 설명이며 현재 푸시 스키마를 모두 포함하지 않는다. 특히 FE 다이어그램의 `calendars`/`calendar_shares`는 사용자 단일 캘린더 정책과 불일치하므로 신규 DB 결정에는 BE 실제 DDL을 사용한다. 공유 권한과 푸시 수신 설정은 독립이다.

## 2. 권장 정책과 비교

| 방안 | 평가 |
| --- | --- |
| OS 설정만 변경 | 현재 기기만 표시 차단. 시스템 설정 이동 필요. 다른 활성 기기로 전송될 수 있음. |
| `user_devices.push_permission_enabled` 또는 `is_active`를 앱 토글로 재사용 | 비권장. OS 관측값·target 등록/갱신·로그아웃 의미가 깨지며 `upsertCurrentDevice`가 다시 활성화할 수 있음. 다른 기기 선택도 막지 못함. |
| 별도 기기별 `push_enabled` | 기기별 수신 선호에는 적합하나 전체 푸시 끄기에는 부적합. 최신 활성 기기 정책에서 대체 기기로 전달될 수 있음. |
| **계정 단위 서버 수신 설정 + 기기 OS 권한 분리** | **권장**. 어느 기기 또는 구버전 앱으로 로그인해도 서버가 OFF를 유지하고 전송하지 않는다. OS 승인·유효 target·최신 한 대 정책은 별도 유지. |

확정 범위와 구현 정책:

- 사용자 설정은 **전체 푸시 알림 ON/OFF 하나**만 제공한다. 기기별·유형별 수신 설정 API/DB/필드는 만들지 않는다. 기기 OS 권한은 기존 내부 동기화에만 사용하며 프론트에는 별도 권한 설정 행을 두지 않는다. 기존 공통 `push_enabled` 계약 그대로다.

- 서버 설정은 **계정의 모든 ShiftMate 친구/그룹 FCM 푸시**에 적용하며 현재 6종(`FRIEND_REQUEST`, `FRIEND_ACCEPTED`, `FRIEND_REJECTED`, `GROUP_INVITATION`, `GROUP_INVITATION_ACCEPTED`, `GROUP_INVITATION_REJECTED`)을 포괄한다. 향후 동일 worker에 신규 타입을 추가해도 공통 gate를 사용한다. 별도의 운영자 Firebase 콘솔 직접 발송 등 서버를 우회하는 경로는 본 계약 범위가 아니다.
- OFF여도 `notifications` 생성, 미읽음 count·알림 탭·친구 요청/그룹 초대/처리 결과·예약된 출근 알람(AlarmKit)은 유지한다. Firebase Phone Auth, 인증 및 친구 공개 범위도 영향받지 않는다.
- 기본값 ON은 마케팅 동의가 아닌 **기존 서비스 푸시 동작을 유지하기 위한 기본 선호**다. OS 미허용 기기는 계속 수신 불가. 기기별 OS 상태를 계정 선호로 역추론하지 않는다.
- 로그인/로그아웃/재설치/토큰 갱신은 계정 설정을 변경하지 않는다. 계정 삭제 시 함께 제거. 여러 기기에서 변경하면 서버에서 마지막으로 확정한 상태가 원본이다.
- OFF 동안 생성된 알림 및 OFF 이전에 대기하던 미전송 job은 재활성화하면서 소급 전송하지 않는다. 이미 FCM/APNs에 제출했거나 OS가 표시한 메시지는 회수할 수 없으며 마지막 전송 검사와 외부 호출 사이 경합은 best-effort다.

## 3. DB 및 동시성 설계 (제안)

`users` 전체 응답을 확장하거나 `user_devices`를 수정하지 않고 신규 private table을 둔다. 기존 `User.toJSON()` 직렬화와 타 사용자 프로필 노출에 선호 필드가 섞이지 않는다. 이 단계에서는 계정당 전체 ON/OFF 하나만 관리한다.

| 테이블/필드 | 제약/의미 |
| --- | --- |
| `user_push_preferences.user_id` | UUID PK/FK → `users.user_id` ON DELETE CASCADE. 계정당 최대 1행. Stage/Prod는 기존 별도 DB 사용. |
| `push_enabled` | boolean NOT NULL DEFAULT true. row 미존재는 기존 동작에 맞춰 true로 해석. |
| `disable_revision` | integer NOT NULL DEFAULT 0 CHECK >= 0. 실제 ON→OFF 전환에만 1 증가. OFF→ON에서 유지. |
| `updated_at` | timestamptz NOT NULL DEFAULT now(). 설정 변경 시각. row 미존재인 API 응답은 null. |
| `push_jobs.preference_revision` | integer NOT NULL DEFAULT 0 CHECK >= 0. enqueue 결정 당시 수신자의 `disable_revision` 스냅샷. 기존 job은 0. |

revision은 OFF→ON이 worker 처리보다 빠르더라도 기존 job이 되살아나는 문제를 방지하기 위한 최소 추가 필드다. 현재 상태만 worker에서 확인하면 그 사이 OFF를 거친 job이 다시 전송될 수 있다. revision은 시간 비교/서버 간 시계 차이에 의존하지 않는다.

- 신규 migration 후보: `migrations/add_user_push_preferences.sql`. 기존 `add_push_notification_support.sql` 성공 이후 적용. `BEGIN`, `SET LOCAL lock_timeout`, schema/제약 사전 확인 및 `COMMENT ON` 등 기존 방식으로 확장한다. 기존 사용자/알림 backfill, 설정 강제 변경, DROP/TRUNCATE 없음. PK 및 기존 `push_jobs` claim 인덱스 유지. 기존 지원 보드 migration의 순서 검사도 함께 보존한다.
- `GET`은 읽기 전용으로 row를 생성하지 않는다. `PUT`은 `INSERT ... ON CONFLICT (user_id) DO UPDATE` 또는 동일 원자성을 가진 transaction으로 한 행을 직렬화한다. 최초 true는 rev0, 최초 false는 rev1, 반복 false는 rev 유지, true 이후 다시 false에서 증가. 동일값 반복은 멱등(기존 행이면 `updated_at`도 유지). 인증된 활성 사용자인지 확인하며 탈퇴와 경합 시 새 활성 설정이 남지 않게 FK 및 상태/transaction 검증.
- 같은 transaction에서 선호 snapshot(`push_enabled`, `disable_revision`)을 읽어 enqueue 여부를 결정한다. 이후 OFF가 commit되면 이전 revision을 가진 늦게 commit된 job도 worker에서 취소한다. OFF 상태를 읽은 notification에는 job을 만들지 않는다. 전환 경합의 기준은 enqueue 결정 시 읽은 snapshot이다.
- 설정 쓰기는 FCM 호출을 수행하거나 네트워크 응답을 대기하지 않는다. 대량 job 취소 UPDATE도 필수로 하지 않는다. 기존 pending/retry/processing job은 worker 검사에서 terminal 처리(최대 TTL/다음 retry까지 레코드가 남을 수 있으나 전송되지 않음). 락 순서/동시성은 PostgreSQL 통합 테스트로 검증한다.

## 4. 신규 API 계약 (제안)

기존 `/api/v1/devices/current`와 무관한 계정 설정 endpoint로 고정한다. v1 router에서 기존 profile setup gate 이후, broad calendar/friend/group router 전에 등록. 기존 auth middleware + profile completion gate 사용. 타인 UUID·설치 ID·환경·FCM token을 받지 않는다. URL의 `me`는 JWT 사용자로만 결정한다.

| Method | Path | 요청/응답 |
| --- | --- | --- |
| GET | `/api/v1/users/me/push-preferences` | body 없음, 현재 서버 상태 반환 |
| PUT | `/api/v1/users/me/push-preferences` | `{"push_enabled": false}` 또는 true. 변경 후 확정 상태 반환 |

두 응답 모두 HTTP 200:

```json
{
  "success": true,
  "data": {
    "push_enabled": false,
    "updated_at": "2026-12-06T12:00:00.000Z"
  }
}
```

설정 row가 없는 계정은 `push_enabled: true, updated_at: null`. 두 필드는 필수(시각만 nullable). revision은 내부 상태로 응답에 넣지 않는다. `Cache-Control: no-store` 적용. token, device ID, 타 사용자 선호는 미포함.

| 경우 | 계약 |
| --- | --- |
| 잘못된 body/키/누락/null/문자열/숫자 | 400 `VALIDATION_ERROR` (`typeof ... === 'boolean'` 실제 JSON boolean만 허용, 알 수 없는 필드 거부) |
| JWT 없음/만료/무효 | 401 `UNAUTHORIZED` (기존 인증/refresh) |
| 프로필 미완료 | 400 `PROFILE_SETUP_REQUIRED` (기존 gate) |
| 탈퇴 진행 | 409 `ACCOUNT_DELETION_IN_PROGRESS` (기존 auth 정책) |
| 선호 조회/저장 DB 실패 | 503 `PUSH_PREFERENCES_UNAVAILABLE`. 읽기 실패를 true로 간주하지 않는다. 기존 error wrapper 및 request_id 포함. |
| API 미배포 | 404/405 등 기존 경로 미지원 응답. FE는 성공으로 해석하지 않음. |

OpenAPI는 `/users/me/push-preferences` path 및 request/response/error 스키마로 등록한다. `src/openapi/deviceOpenApi.json`의 기존 기기 계약은 그대로 유지하고 별도 fragment를 합성할 경우 `src/openapi.ts`에 병합한다. 기존 `PUT /devices/current`, logout request/response, 6종 payload schema v1, 강제 업데이트 API 호환 번호는 변경하지 않는다.

## 5. 처리 흐름

```text
설정 GET/PUT → auth/profile gate → controller → preference service → PostgreSQL

친구/그룹 도메인 transaction
  ├─ notifications INSERT (항상)
  └─ enqueue flag + 지원 알림 타입
      → 서버 수신 설정 snapshot 확인
      → ON일 때만 push_jobs INSERT (preference_revision)
  → commit
  → Push Worker claim
      → 계정 ON 및 revision 일치 확인
      → 기존 LATEST_ACTIVE 선정 / delivery 고정 / 최신 token 확인
      → 최종 eligibility 재검사 (provider 호출 직전, 재시도 포함)
      → Firebase Admin sendBatch
```

- `notificationService.createNotificationWithPushJob`: 기존 Notification 생성/지원 타입 처리/원자적 outbox 정책 유지. OFF인 수신자만 생성 생략. 읽기 오류를 ON 또는 OFF로 간주해 조용히 유실/발송하지 않는다. enqueue flag가 켜진 기존 트랜잭션 실패 정책대로 rollback 및 오류 반환(기존 flag OFF이면 설정 쿼리 없이 인앱 생성).
- `pushWorker.prepareDelivery`, 최종 `processPushBatch` 호출 직전: DB 원본(캐시 없음)에서 `push_enabled`와 revision 확인. OFF/revision 불일치면 job `CANCELED`, `cancellation_reason='PUSH_PREFERENCE_DISABLED'` / `last_error_code` 동일, 관련 미전송 delivery `SKIPPED`, `next_retry_at=null`, `completed_at`, lease 해제 포함해 하나의 transaction으로 terminal 처리한다. 이미 `SENT`인 delivery는 수정하지 않는다. 취소/TTL/기기 귀속 등 기존 조건도 유지한다. lease owner 조건과 상태를 확인한 후 업데이트해 다른 worker의 작업을 덮지 않는다.
- 최종 발송 필터는 준비 시점 snapshot에만 의존하지 않는다. `markSending` 및 provider batch 호출 경계에서 최신 계정 설정과 revision을 다시 확인(가능하면 batch 단위 조회), 제외된 항목은 provider에 전달하지 않는다. `markSending` 이후 차단된 작업이 SENT/실발송 실패로 집계되지 않게 측정한다. DB 조회 실패 시 해당 발송을 fail-closed하고 lease/retry 회수 경로로 넘긴다.
- 이미 발송 시작된 FCM 요청을 기다리거나 revoke하지 않는다. DB에 worker가 마지막으로 읽은 설정 이후 외부 요청 경합은 별도 표기. OFF 성공 응답은 서버 설정 저장 성공이며 이미 제출된 메시지 회수를 보장하는 것은 아니다.
- 다음 알림이 ON일 때 현재 최신 활성 기기 한 대를 선택하는 기존 정책을 보존한다. 같은 job의 재시도에 차순위 fallback 없음. 기존 `is_active`, `push_permission_enabled`, `provider_target`의 의미와 logout/OS 거부/재등록 로직 변경 없음.
- 모니터링은 preference read/write 성공·실패, 설정 차단 job 건수(원인별), worker heartbeat/queue age. request_id와 분류만 로깅하며 raw token/알림 본문/사용자 설정 요청 body를 로그에 남기지 않는다.

## 6. 서버 작업 항목 및 예정 파일

| 순서 | 작업 / 신규·변경 후보 | 역할·인수 조건 |
| --- | --- | --- |
| BE-01 | `migrations/add_user_push_preferences.sql`, `migrations/final_schema.sql`, `schema.drawio`, DB 설명 | 신규 설치와 expand migration의 일치. 기존 push schema 이후 적용, revision 기본값/승인된 FK/재실행 검증. 기존 공유/visibility schema untouched. |
| BE-02 | `src/models/UserPushPreference.ts`, `src/models/PushJob.ts`, `src/models/index.ts`, `src/services/pushPreferenceService.ts` | Sequelize model + private 설정 읽기/멱등 저장, gate에서 재사용. 기본 ON/epoch 규칙의 단일 구현. |
| BE-03 | `src/routes/pushPreferenceRoutes.ts`, `src/controllers/pushPreferenceController.ts`, `src/routes/index.ts`, `src/openapi/pushPreferenceOpenApi.json`, `src/openapi.ts` | API 인증/validation/error wrapper, service 결과 반환, OpenAPI 합성. 실제 HTTP 계약 테스트로 확인. |
| BE-04 | `src/services/notificationService.ts`, `src/workers/pushWorker.ts` | enqueue gate + revision 저장, 최초/재시도/최종 발송 gate, terminal/lease 처리. FCM provider payload 및 기기 upsert 변경 없음. |
| BE-05 | `test/pushNotification.test.cjs`, `test/pushIntegration.test.cjs`, `test/fixtures/pushIntegrationBaseSchema.sql` 및 신규 HTTP 테스트, push model 사용 fixture | fixture/migration 적용 경로 전수 확인. `PushJob` 모델을 사용하는 모든 격리 테스트에서 신 컬럼 적용. |
| BE-06 | BE `_docs/{PROJECT_CONTEXT,DECISIONS,WORKLOG,PUSH_NOTIFICATION_GUIDE}.md` | 작업 TODO→DONE/ADR, 신규 파일 역할/의존성/사용 예, 배포와 롤백 기록. FE에 실제 OpenAPI/Stage 인수 결과 전달. |

현재 서버의 도메인 경로는 `createNotificationWithPushJob`에 모여 있지만 변경 시 모든 호출과 직접 FCM 사용 경로를 다시 검사한다. 신규 env는 기본적으로 불필요(기존 `PUSH_JOB_ENQUEUE_ENABLED`, `PUSH_WORKER_ENABLED`, `PUSH_APP_ENVIRONMENT` 계속 사용). Stage/Prod 실제 값, DB 접속/비밀 설정은 별도 운영 절차 및 기존 문서를 따른다.

## 7. 검증 및 배포

- 단위/HTTP: 인증 본인만 GET/PUT; 다른 사용자 설정 불변; 기본 ON; false/true 저장·반복 멱등; 엄격 boolean/허용 키/오류 wrapper; JWT/프로필/탈퇴; DB 장애; OpenAPI·기존 device API 응답/raw token 비노출.
- 격리 PostgreSQL: migration 기존 row 보존·기본 rev0 및 최신 DDL·constraint·계정 purge CASCADE; OFF 상태 6종 notification/미읽음은 생성되나 job 0, ON 정상 enqueue; OFF 동안 과거 job backfill 0; ON→OFF→ON으로 이전 rev job 재전송 0. OFF 직전 enqueue snapshot/commit 지연, claim/prepare/markSending/최종 확인 경합, retry/만료 lease, 동시에 다른 기기에서 PUT, 멀티 worker와 lease owner 검증. mock provider 실제 호출 횟수 0을 확인.
- 회귀: device 권한 거절/복귀, target refresh/reassignment, 다기기 LATEST_ACTIVE와 고정 delivery, logout/logout-all/탈퇴, friend/group 응답, 기존 6종 payload 및 종전 terminal cleanup. 초기 OFF 사용자가 없을 때 현행 전달과 동일해야 한다.
- `npm run build`, `node --test test/pushNotification.test.cjs` 및 신규 HTTP/관련 단위, `npm run test:push-integration`은 **기존 guard를 만족하는 일회성 격리 DB만** 사용(운영 DB에서 테스트 금지). 전체 서버 suite 및 관련 계정/친구/그룹 테스트 실행, 신규 실패 0 및 lint/strict TS 준수. 실기기는 [FE 인수표](PUSH_NOTIFICATION_SETTINGS_FRONTEND_IMPLEMENTATION_PLAN.md#5-테스트와-실기기-인수)를 따른다.
- **BE 우선**: 백업/DDL 사전 검증 → Stage expand migration → API 생산자 전체와 worker 모두 신버전으로 전환(혼합 구버전 worker가 OFF를 무시하지 않도록 전환 중 필요시 Worker 중지) → Stage 계약/실기기 QA → 운영 migration + 생산자/worker 전환 및 readiness 확인 → 앱 UI 활성화/출시. 새 앱은 신 계약 적용 전 기능 노출하지 않는다. 강제 업데이트 필요 없음. 기존 앱도 서버 OFF 정책 적용 대상이다.
- **롤백**: 우선 새 FE 설정 UI만 비노출하고 서버 gate 및 저장값은 보존. 장애로 구 worker/API가 불가피하면 enqueue/worker를 중지하고 사용자 OFF가 무시되는 구버전 worker를 실행하지 않는다. 신규 DB 테이블/컬럼·선호와 revision은 삭제하지 않음. 신버전으로 복구 후 canceled/revision 불일치 job이 소급 발송되지 않음을 확인하고 재가동. 전역 푸시 정지 시에도 인앱 알림 유지.

### BE 전달 완료 기준

실제 migration 파일/커밋·API/worker 배포 버전·공개 OpenAPI·Stage GET/PUT 응답 예시·격리 통합 tests 및 구버전 기기 등록 호환 결과를 FE에 회신한다. 계정 OFF에서 provider 호출 0 및 다시 ON에서도 이전 작업 미발송이 확인된 후 FE 활성화한다.

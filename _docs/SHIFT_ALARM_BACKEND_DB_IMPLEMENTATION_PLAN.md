# 자동 출근 알람 백엔드·DB 구현 계획

작성일 2026-11-23 · 구현 전 검토 및 협의안

이 문서는 `shift_calendar_server`에서 근무 타입별 알람 설정을 저장하고 본인 근무표와 함께 제공하는 작업의 기준이다. Express·Sequelize·PostgreSQL 16 개발 환경과 실제 캘린더 API를 기준으로 작성했다. 서버 담당자는 아래 API 예시를 Flutter 담당자와 맞추고, 격리 DB에서 마이그레이션과 구버전 앱 호환을 검증한 뒤 Stage를 인계한다. 실제 기기 예약과 인수는 [프론트엔드 계획](SHIFT_ALARM_FRONTEND_IMPLEMENTATION_PLAN.md)을 따른다.

## 원안 검토와 적용 범위

| 원안 항목 | 확인한 코드와 반영할 범위 |
| --- | --- |
| 알람 설정 테이블 | `migrations/final_schema.sql`과 `src/models/ShiftType.ts`에서 `shift_types.template_id`를 확인했다. 타입의 ID는 버전 공통이고 시간은 `shift_type_schedules`의 `(template_version_id, shift_type_id)`에 속한다. 설정 4개는 `shift_types`에 둔다. |
| 버전 생성·복제 | `src/services/shiftTemplateService.ts`에서 기본 템플릿 버전 1 생성, 최신 버전 조회, 현재 시간표 편집을 확인했다. `PUT /shift-templates/current`는 템플릿 이름 변경이다. 알람 설정 편집은 새 버전을 만들지 않으며 같은 타입 ID를 참조하는 버전은 설정을 공유한다. 이번 구현에는 별도 복제 API 작업이 없다. |
| 수정 API | 현재는 `PUT /api/v1/shift-types/:shift_type_id`가 부분 수정 의미를 지원한다. 응답과 입력은 `snake_case`, 기존 `{success,data}`와 `{success:false,error}`를 쓴다. |
| 예약에 필요한 근무 조회 | `WorkShiftApiModel`에 `work_shift_id`와 근무의 `start_time`은 있지만 `shift_type_id`가 없다. DB는 동일 코드의 타입을 허용한다. 최신 템플릿 타입 목록은 기존 근무가 참조한 버전의 시간과 다를 수 있다. 본인 근무표에 한해 해당 근무와 실제로 이어진 타입 설정을 전달한다. |
| 범위와 운영 | DB에 저장할 값은 사용자 설정이다. 예약 상태·알람 ID는 기기에서 관리한다. 설정 적용에 필요한 서버 작업은 DB 증분 SQL, 기존 Express API 확장, OpenAPI와 검증이다. |

`shift_calendar_server`의 `final_schema.sql`, Sequelize 모델과 조회 코드를 구현 기준으로 삼는다. Flutter의 [schema.drawio](../schema.drawio)와 [visibility_flow.drawio](../visibility_flow.drawio)는 근무 시간표 참조를 파악하는 보조 자료다. 두 도면에 남은 `calendars`와 `calendar_shares`는 현행 서버의 `owner_user_id` 구조와 다르다. 실제 Stage·운영 DB의 버전, 컬럼과 제약은 마이그레이션 전 대상별로 확인한다.

## 프론트엔드 인계 계약

| 키 | JSON / PostgreSQL | 신규 기본값 | 제안 범위 |
| --- | --- | --- | --- |
| `alarm_enabled` | boolean / boolean | `false` | JSON boolean |
| `alarm_minutes_before` | integer / integer | 30 | 1~1,440분 |
| `alarm_repeat_interval_minutes` | integer / integer | 5 | 1~1,440분 |
| `alarm_repeat_count` | integer / integer | 1 | 1~5회, 최초 포함 |

- 원안은 양의 정수만 정했다. 예약 조회 범위를 제한하려면 선행 시간 상한이 필요하므로 MVP에서는 두 분 단위 필드에 최대 1,440분을 제안한다. Flutter·서버·DB가 같은 상한을 사용한다. 구현 전 확정 항목이며 상한이 달라지면 아래 조회 일수도 다시 계산한다.
- OFF 상태까지 네 필드에 `(alarm_repeat_count - 1) × alarm_repeat_interval_minutes < alarm_minutes_before`를 적용한다. 1회일 때도 간격은 유효한 양의 정수로 저장한다. 숫자·불리언 문자열, 소수와 명시적 `null`은 400으로 거절한다.
- POST는 누락 값에 기본값을 적용한다. PUT은 요청에 포함된 값만 기존 설정에 합쳐 검증하고 저장한다. `{"alarm_enabled":false}`는 숫자 3개를 보존한다. 알람 필드가 없는 구버전 요청은 기존 설정을 보존한다. 사용자가 신규 폼에서 명시적으로 켜서 저장하면 POST에서도 ON을 허용한다.
- 근무 타입의 설정과 각 근무일의 시간표를 독립적으로 저장한다. 기존 시간 해제 요청으로 시작 시각이 없어진 근무는 기기 예약 대상에서 제외하고 설정값은 보존한다. 다른 버전의 근무에 시작 시각이 있으면 해당 근무의 시간과 공통 타입 설정을 적용한다.

| 경로 | 요청과 응답 |
| --- | --- |
| `GET /api/v1/shift-types` | `data.shift_types[]`에 알람 4개 필드를 평면으로 추가한다. |
| `POST /api/v1/shift-types` | 모든 알람 필드는 선택 입력이다. 성공 201의 `data`에 저장한 알람 4개 필드를 반환한다. |
| `PUT /api/v1/shift-types/:shift_type_id` | 모든 알람 필드는 선택 입력이다. 성공 200의 `data`에 병합 후 저장된 알람 4개 필드를 반환한다. 기존 권한·오류 계약을 사용한다. |
| `GET /api/v1/work-shifts?start_date=YYYY-MM-DD&end_date=YYYY-MM-DD&include_alarm_settings=true` | 날짜 양끝을 포함한다. 이 옵션은 정규 달력 날짜이고 최대 33일인 범위에만 허용할 것을 제안한다. 성공 200에 `data.alarm_settings_version: 1`, 각 행에 `shift_type_id`와 `alarm_settings` 4개 필드를 추가한다. 빈 목록도 버전을 반환한다. |

근무표 추가 응답 예시다. 아래 행에서는 추가 필드와 예약에 사용하는 필드만 발췌했다. 기존 근무표 응답 필드는 그대로 제공한다.

```json
{
  "success": true,
  "data": {
    "alarm_settings_version": 1,
    "work_shifts": [{
      "work_shift_id": "80dd1a94-af08-4536-aeec-ac7fa2132f81",
      "work_date": "2026-11-25",
      "shift_type_id": "d136ac86-38ee-43dd-96a7-9cc246ba998e",
      "shift_type_code": "D",
      "shift_type_name": "데이",
      "start_time": "08:30:00",
      "alarm_settings": {
        "alarm_enabled": true,
        "alarm_minutes_before": 30,
        "alarm_repeat_interval_minutes": 5,
        "alarm_repeat_count": 3
      }
    }]
  }
}
```

- 알람 설정 오류는 400 `INVALID_SHIFT_ALARM_SETTINGS`로 매핑할 것을 제안한다. 알람 포함 조회의 잘못된 옵션 값은 400 `VALIDATION_ERROR`, 날짜 역전·실제 존재하지 않는 날짜·33일 초과는 400 `INVALID_DATE_RANGE`로 문서화한다. 옵션은 생략 시 기존 응답이며, `false`도 기존 응답으로 처리한다.
- 인증과 가입 완료를 기존 미들웨어에서 확인한다. 타입 편집은 기존 `shift_type_id` → 템플릿 소유권 확인, 조회는 인증된 본인의 `owner_user_id`를 적용한다. 공유 캘린더와 그룹 응답은 기존 공개 필드만 전달한다.

## 구현 순서와 담당

| 순서 | 대상 | 작업 |
| --- | --- | --- |
| DB 1 | 신규 `migrations/add_shift_type_alarm_settings.sql` 제안 | 대상 DB·기존 컬럼·락 대기·백업을 확인한다. 짧은 트랜잭션에서 4개 컬럼을 `NOT NULL DEFAULT`로 추가한다. 제약 `ck_shift_types_alarm_settings`에 범위와 반복 공식을 넣고 곱셈 전에 `bigint`로 변환한다. 재적용은 타입·DEFAULT·NOT NULL·CHECK가 일치할 때만 성공하도록 검증한다. 큰 테이블에서 긴 스캔이 예상되면 `NOT VALID`로 추가하고 별도 트랜잭션에서 `VALIDATE CONSTRAINT`를 실행한다. [PostgreSQL 16 ALTER TABLE](https://www.postgresql.org/docs/16/sql-altertable.html) |
| DB 2 | `migrations/final_schema.sql`, 테스트 fixture | 로컬 초기화 DDL에도 같은 컬럼·제약·COMMENT를 추가한다. `ShiftType`을 읽거나 생성하는 기존 격리 DB fixture에 마이그레이션 적용을 연결한다. 마이그레이션 검증용 fixture는 적용 전 행을 준비할 수 있게 유지한다. 배포 전후 총 행·기존 ID·근무 연결, 첫 적용 직후 전체 OFF와 신규 기본값을 확인한다. |
| BE 1 | `src/models/ShiftType.ts`, 신규 `src/types/shiftAlarmSettings.ts` 제안, `shiftTemplateService.ts` | Sequelize 속성·기본값, 입력과 응답 DTO, 기본값·범위·병합 검증을 공통으로 정의한다. `createDefaultShiftTemplate`과 직접 생성에 기본값 적용을 검증한다. 수정은 기존 transaction에서 타입 행을 잠그고 소유권 확인 후 현재값과 병합·검증한다. 동시에 들어온 일부 필드 수정도 최신 행 기준으로 검증한다. DB CHECK 오류 중 해당 제약만 400으로 매핑한다. |
| BE 2 | `src/routes/calendarRoutes.ts`, `src/controllers/calendarController.ts`, `src/services/calendarService.ts` | Route의 `express-validator`로 선택 필드의 JSON 타입을 검사한다. Controller에서 기존 응답 형식으로 검증 오류를 매핑하고 Service에서 병합 검증을 수행한다. 기존 타입 목록·생성·수정 응답에 설정을 넣는다. |
| BE 3 | `src/services/calendarService.ts`, `src/types/workShift.ts` | 기존 `work_shifts → schedule → shift_type` 조건을 재사용해 최대 33일 본인 데이터를 한 번의 DB 조회로 읽는다. 예약 옵션은 전용 응답 타입과 `Cache-Control: private, no-store`를 사용하며 조건부 요청에도 200 JSON 스냅샷을 전달한다. Express의 자동 ETag·304 처리도 이 응답에 적용되지 않도록 확인한다. 기존 옵션 없는 응답은 Redis 월별 스냅샷·ETag/304를 사용한다. 친구 조회도 같은 Redis 데이터를 사용하므로 알람 필드는 그 공통 모델·캐시에 넣지 않는다. 알람만 수정한 PUT은 기존 근무표 캐시의 무효화 대상에 추가할 필요가 없다. |
| BE 4 | `src/openapi/calendarOpenApi.json`, 서버 `_docs/` | `/shift-types` 생성·조회·수정과 `/work-shifts` 조회의 계약·예시·오류를 OpenAPI에 추가한다. Swagger `/api-docs`의 표시와 `/api-docs/openapi.json`의 합성 문서를 확인한다. 제품 적용 시 서버 컨텍스트·일지·ADR에 범위, 배포/복구, 파일별 역할·의존성과 사용 예를 기록한다. |

현행 코드에서는 단건 근무 생성·수정이 최신 버전을, 배치 작성이 근무일 기준 유효 버전을 우선 사용한다. 기존 근무의 `schedule_id` 재배정이나 버전 선택 통일은 이번 범위 밖이다. 타입 설정만 수정한 PUT은 시간표를 건드리지 않는다. 시간 변경을 함께 요청한 경우 현재의 시간표 갱신과 Redis 무효화 경로를 사용한다.

## 검증과 배포 기준

- [ ] 마이그레이션 적용 전·후 기존 행 수·ID·FK 비교, 전체 OFF 및 신규 기본값 검증, 기준과 일치하는 재적용, 정의 불일치 시 실패, DB 직접 쓰기의 범위·공식 위반 거절을 확인한다.
- [ ] `npm test`와 격리 PostgreSQL 통합 시험에서 GET/POST/PUT, 권한·가입 완료, 색상·시간 기존 계약, 사라진 타입, OFF 값 보존, 구버전 필드 생략, 부분 수정 병합·동시 요청 경계를 확인한다. 반복 횟수 1/5/6, 선행/간격 0/1,440/1,441, 공식이 같은 경우와 바로 작은 경우를 포함한다.
- [ ] 동일 코드·다른 타입 ID 두 개, 같은 타입·다른 버전 시간 두 개, 시작 시간 없음, 근무 soft delete, 전후 월/연도 경계, 범위 33/34일, 빈 결과의 버전을 확인한다. 옵션 조회의 쿼리 수·지연을 Stage에서 측정하고 기존 경로의 동작과 지연을 비교한다. 기존 ETag/304와 Redis 회귀는 `test/cacheIntegration.test.cjs`, 공유 응답 비노출은 친구·그룹 통합 시험으로 확인한다.
- [ ] Stage DB를 백업하고 개발자가 증분 SQL을 적용한 뒤 API 이미지를 올린다. 정본 스키마 확인과 구버전 앱/신규 앱 응답 인수를 통과하면 같은 순서로 운영 서버를 배포한 뒤 앱을 활성화한다. API 프로세스는 자동 마이그레이션을 실행하지 않는다. 이번 추가 필드에 새 서버 환경변수, seed 또는 API 호환 번호 인상이 필요하지 않다.
- [ ] 앱 예약은 기기에 남으므로 배포 중단 시 기기 정리 절차를 프론트엔드 담당자와 맞춘다. 서버 우선 복구는 알람 컬럼을 유지한 채 이전 이미지로 돌린다. 실제 설정값을 받기 시작한 뒤 하향 SQL을 실행하면 설정이 소실되므로, 컬럼 제거가 필요한 별도 상황에 한해 앱 쓰기 중지·백업·명시적 승인 후 진행한다. 하향 절차 자체는 격리 DB에서만 검증한다.

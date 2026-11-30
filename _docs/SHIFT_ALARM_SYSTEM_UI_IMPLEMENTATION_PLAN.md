# ShiftMate iOS 시스템 출근 알람 화면 개선 계획

2026-11-30 · Flutter / Swift / AlarmKit / App Intents · 구현 및 실기기 인수

출근 알람이 울릴 때 근무명과 출근 시각을 바로 읽고, 현재 알람만 중지하거나 같은 근무의 남은 알람까지 끌 수 있게 한다. 기존 iOS 26 이상 기기의 AlarmKit 예약과 본인 근무표 API를 사용한다. 변경 대상은 Flutter와 iOS Runner다. 앱의 최소 배포 대상은 iOS 15다. 기기의 실제 예약 시각 기준 30일, 근무당 첫 알람 포함 최대 5개의 독립적인 일회성 예약을 적용한다. [기존 출근 알람 계획](SHIFT_ALARM_FRONTEND_IMPLEMENTATION_PLAN.md)

## 구현 결과

- `ShiftAlarmBridge`가 근무명·출근 시각·색상을 전달한다. `ShiftAlarmIntents.swift`는 Runner의 Alert를 구성하고 중지와 직접 취소를 처리한다. `ShiftAlarmStore.swift`의 `actions.json`은 앱 전용 Application Support에 원자적으로 쓰며 백업에서 제외한다. 배포 전 `reservations.json`은 기존 앱 형식으로 읽는다. [Swift 액션](../ios/Runner/ShiftAlarmIntents.swift) · [Swift 저장소](../ios/Runner/ShiftAlarmStore.swift)
- Debug·Profile·Release의 기본값 `direct`는 시스템 화면의 한 번 탭을 `LiveActivityIntent` 백그라운드 실행에 연결한다. 이 동작은 현재 알람과 같은 근무의 후속 회차를 처리한다. 기존 `open` 예약은 앱 실행·복귀 시 새 표시로 전환한다. `off`는 보조 버튼을 숨기고 이미 수락한 취소는 계속 적용한다. [Flutter 동기화와 모드](../lib/features/shift_alarm/application/shift_alarm_coordinator.dart) · [ADR-0121](DECISIONS.md#adr-0121-시스템-알람의-남은-회차는-버튼에서-바로-취소한다)
- 테스트 알람은 시스템 제목을 빈 문자열로 전달하고, 폼에서 누른 시점부터 약 15초와 45초 후에 울린다. 실제 근무와 구별되는 UUID를 사용하며 다음 테스트를 시작하면 이전 테스트의 미래 예약을 정리한다. 예약 모달은 실제 예약, 중지, 취소, 예약 제외와 확인 필요를 보여 준다. [Swift 테스트 알람](../ios/Runner/ShiftAlarmIntents.swift#L429) · [폼](../lib/features/shift_alarm/presentation/shift_alarm_form_section.dart) · [모달](../lib/features/shift_alarm/presentation/upcoming_shift_alarms_sheet.dart)
- 같은 시각의 기존 알람을 새 표시 구성으로 교체할 때 울림까지 5초 이하라면 이미 예약된 알람을 우선한다. 교체를 시작했으나 새 예약이 실패하면 기존 시각·구성의 복구를 시도하고 다음 동기화에서 대조한다. [Swift 교체](../ios/Runner/ShiftAlarmIntents.swift)

## 1. 구현 전 상태와 변경 항목

| 영역 | 현재 코드에서 확인한 동작 | 추가 구현 또는 검증 |
| --- | --- | --- |
| 시스템 알람 제목·레이아웃 | iOS 번들 표시 이름은 `ShiftMate`다. Flutter가 `근무명 근무 출근 알람 · HH:mm 출근`을 만들고 Swift가 시스템 Alert 제목에 전달한다. | 제목을 `DAY 근무 · 08:00 출근`처럼 다듬고 실제 기기의 줄바꿈을 확인한다. 예시의 DAY 자리에는 기존 `shift_type_name`을 사용한다. [앱 이름](../ios/Runner/Info.plist#L9) · [제목 생성](../lib/features/shift_alarm/domain/shift_alarm_schedule.dart#L85) |
| 강조 색상·사운드 | `tintColor`는 iOS `systemBlue` 고정이다. `sound` 인수를 생략해 시스템 기본음이 재생된다. | 기존 API의 `shift_type_color`를 AlarmKit에 전달한다. 색상이 없거나 해석할 수 없으면 `AppTheme.primary_color`에 대응하는 값을 쓴다. Swift에서 사운드 구성 지점을 두고 이번 릴리스에는 `.default`를 사용한다. [Swift 예약](../ios/Runner/ShiftAlarmBridge.swift#L128) · [공용 테마](../lib/core/theme/app_theme.dart#L10) |
| 중지·Snooze | iOS 26.0은 `중지` 버튼을 직접 구성하고, 26.1 이상은 시스템 중지 버튼을 쓴다. `.fixed` 일회성 `.alarm`만 등록하며 `postAlert`, `.countdown`, 보조 버튼이 없다. | `StopShiftAlarmIntent`를 `stopIntent`에 연결해 확인 가능한 중지 이력을 기록한다. 중지 동작과 Snooze 미표시는 실기기에서 확인한다. [Alert 분기](../ios/Runner/ShiftAlarmBridge.swift#L208) · [Apple Alert](https://developer.apple.com/documentation/alarmkit/alarmpresentation/alert-swift.struct) |
| 남은 알람 끄기 | Swift `cancel`은 전달받은 ID 한 건을 취소한다. 현재 App Intent, 같은 근무 조회, 사용자 취소 상태는 없다. | `.custom` 보조 버튼에서 `CancelRemainingShiftAlarmsIntent`를 실행한다. 현재 울림을 종료하고 동일 환경·계정·근무·예약 구성에서 뒤에 울릴 회차만 취소한다. [단건 취소](../ios/Runner/ShiftAlarmBridge.swift#L136) |
| 30일 동기화 | 계정·환경·근무 ID·회차로 결정적 UUID를 만든다. 계획과 AlarmKit 목록을 대조하고 변경 후 목록을 다시 읽는다. 서버 응답이나 목록을 확인하지 못하면 일반 예약 갱신을 보류한다. | 같은 예약 구성의 사용자 취소를 보존하고, 30일 보충 이후에도 취소 대상을 계획에서 제외한다. 처리 실패는 다음 실행에서 실제 목록을 읽어 재시도한다. [ID와 시각 계산](../lib/features/shift_alarm/domain/shift_alarm_schedule.dart#L15) · [예약 대조](../lib/features/shift_alarm/application/shift_alarm_coordinator.dart#L308) |
| 단말 저장소 | `reservations.json` 버전 1은 `scope`, `cleanup`, 예약 UUID별 시각·제목 서명·작업 상태를 저장한다. UUID에서 근무 ID와 회차를 역으로 가져올 수 없다. 파일은 Runner의 Application Support에 있고 첫 잠금 해제 이후 접근 가능한 보호 수준을 쓴다. | 시스템 액션이 읽을 예약 매핑과 취소 상태를 네이티브에서 관리한다. 기존 예약은 업데이트 시 검증 후 순차 전환한다. [저널 모델](../lib/features/shift_alarm/data/shift_alarm_journal.dart#L18) · [파일 저장](../ios/Runner/ShiftAlarmBridge.swift#L153) |
| 앱에서 확인 | `설정 → 근무 관리 → 예약된 알람` 모달은 현재 계정의 미래 시스템 예약 시각만 읽는다. 근무 타입 폼에는 알람 설정과 미리보기가 있다. 기존 테스트 ID를 정리하는 로직이 남아 있다. | 폼에 시스템 버튼 동작 안내와 테스트 알람 진입을 추가한다. 기존 모달에 근무별 예약과 확인된 취소 결과, 일부 실패·재시도를 표시한다. [설정 진입](../lib/features/auth/presentation/pages/settings_page.dart#L235) · [예약 조회](../lib/features/shift_alarm/application/shift_alarm_coordinator.dart#L601) · [알람 폼](../lib/features/shift_alarm/presentation/shift_alarm_form_section.dart#L31) |

본인 근무표의 `GET /api/v1/work-shifts`에 `include_alarm_settings=true`를 보내면 버전 1 응답에 `work_shift_id`, `work_date`, `shift_type_id`, `shift_type_name`, `shift_type_color`, `start_time`, `alarm_settings`가 들어온다. 서버는 근무의 `schedule_id`가 참조한 시작 시각과 연결된 근무 타입의 색상을 제공한다. 일반 근무표 모델은 이미 `parseApiColorValue`를 쓰고 있어 알람 전용 모델에도 같은 파서를 적용할 수 있다. 이 응답으로 제목, 색상, 예약 그룹을 계산할 수 있으므로 서버 API·PostgreSQL 변경은 0건이다. [Flutter 조회](../lib/features/calendar/data/services/work_shift_service.dart#L62) · [서버 응답](../../shift_calendar_server/src/services/calendarService.ts#L323) · [색상 직렬화](../../shift_calendar_server/src/services/calendarService.ts#L75) · [Flutter 색상 파서](../lib/core/utils/color_parser.dart#L5)

## 2. 시스템 화면과 버튼 동작

| 사용자 동작 | 계획 |
| --- | --- |
| `중지` | 시스템 중지 버튼이 현재 울림을 종료한다. 나머지 회차는 계속 예약된다. `StopShiftAlarmIntent`는 실행을 확인할 수 있을 때 현재 회차의 중지 이력만 남긴다. |
| `남은 알람 모두 끄기` | 현재 회차의 울림을 종료하고, 같은 근무에서 아직 울릴 차례가 오지 않은 뒤 회차의 예약을 취소한다. 이 근무의 동일 예약 구성에 사용자 취소 상태를 기록한다. |
| 마지막 회차 또는 한 번만 울리는 근무 | 시스템 중지 버튼을 제공한다. 등록 시점에 같은 구성의 후속 회차가 있는 알람에만 보조 버튼을 구성한다. 탭 시점에는 실제 예약을 다시 읽는다. |

08:00 출근 근무의 알람이 07:00·07:05·07:10·07:15에 있다면, 07:00에 `중지`를 눌렀을 때 뒤 세 회차는 울린다. 같은 시각에 `남은 알람 모두 끄기`를 누르면 뒤 세 회차가 취소된다. 다음 날 같은 DAY 근무와 다른 근무는 기존 예약대로 울린다.

- Swift에서 `AlarmPresentation.Alert`의 iOS 26.0 `stopButton` 생성자와 iOS 26.1 이상 시스템 중지 생성자를 분기한다. 보조 버튼은 `secondaryButtonBehavior: .custom`에 연결하고 `AlarmConfiguration.alarm`에 `LiveActivityIntent`를 전달한다. 제목·강조색·보조 버튼은 AlarmKit에 전달하고 시스템이 배치와 표시를 결정한다. `.fixed` 일회성 예약과 Alert 구성을 사용한다. [Apple Alert](https://developer.apple.com/documentation/alarmkit/alarmpresentation/alert-swift.struct) · [Apple 알람 구성 API](https://developer.apple.com/documentation/alarmkit/alarmmanager/alarmconfiguration/alarm%28schedule%3Aattributes%3Astopintent%3Asecondaryintent%3Asound%3A%29) · [WWDC AlarmKit 발표](https://developer.apple.com/videos/play/wwdc2025/230/)
- 보조 Intent는 재시동 후 첫 잠금 해제가 필요하다. 실기기 검증에서는 앱 UI를 띄우지 않는 보조 동작의 표시 문구, 잠금화면 실행, 프로세스 종료 후 실행, 알람 종료 시점을 확인한다. 설정의 `예약된 알람`에서는 사용자가 직접 예약·취소 결과를 확인할 수 있다. [Apple 알람 구성과 첫 잠금 해제](https://developer.apple.com/documentation/alarmkit/alarmmanager/alarmconfiguration) · [Apple App Intent 실행 모드](https://developer.apple.com/documentation/appintents/appintent/supportedmodes)

## 3. 예약 매핑과 취소 처리안

### 기기 저장과 동기화 흐름

```text
본인 근무표 API → Dart 예약 계산 → Riverpod 동기화 → Swift 예약 서비스 → AlarmKit
                                                     ↕
시스템 보조 버튼 → Runner의 LiveActivityIntent  → 예약 매핑·취소 상태
                                                     ↕
설정의 예약 모달 ← Riverpod 조회  ←────────── 실제 예약과 확인된 처리 결과
```

| 데이터 | 필요한 값과 사용처 |
| --- | --- |
| 예약 매핑 | `alarm_id`, `scope`(환경·계정), `work_shift_id`, `work_date`, `repeat_index`, `scheduled_at`, `schedule_revision`, 등록 세대 식별자. Intent는 UUID와 등록 세대로 실행 대상을 검증한다. 모달에는 근무명·출근 시각 등 표시에 필요한 값만 전달한다. |
| 취소 요청과 결과 | `scope`, `work_shift_id`, `schedule_revision`, `requested_at`, `source_alarm_id`, 기준 회차, 대상별 처리 결과. 현재 회차의 중지 결과와 미래 회차의 취소 결과는 각각 기록한다. 같은 요청을 다시 받아도 하나의 요청으로 처리한다. |
| 예약 구성 식별자 | 동일 근무의 실제 시작 시각, 타입 ID, 첫 알람과 반복 시각 전체를 기준으로 계산한다. 오늘부터 30일 안에 들어오는 일부 회차만으로 계산하면 예약 보충 때 값이 달라지므로, 시간 범위 필터를 적용하기 전에 계산한다. 제목·색상·사운드와 버튼 버전은 화면 설정 서명에 분리한다. |

- `ShiftAlarmBridge`와 Intent가 같은 Runner 네이티브 서비스를 호출하도록 구성한다. Apple은 `LiveActivityIntent`의 앱 프로세스 실행을 문서화하고 있으므로, 우선 앱 전용 Application Support에 예약 매핑과 취소 상태를 두고 실기기에서 접근을 확인한다. 위젯과 Runner에 같은 App Group이 이미 설정돼 있다. 별도 프로세스 공유가 필요하다고 확인되면 기존 그룹 컨테이너와 조정된 파일 쓰기 또는 트랜잭션을 검토한다. 현재 파일 보호와 백업 제외를 유지한다. [Runner 권한](../ios/Runner/Runner.entitlements) · [Apple LiveActivityIntent](https://developer.apple.com/documentation/appintents/liveactivityintent) · [Apple 데이터 보호](https://developer.apple.com/documentation/uikit/encrypting-your-app-s-files) · [Apple 공유 파일 조정](https://developer.apple.com/documentation/technologyoverviews/shared-data)
- 취소 요청을 원자적으로 먼저 기록한다. 유효한 원본 매핑을 확인한 뒤 현재 ID에 `stop(id:)`를 적용하고, 같은 범위·근무·예약 구성에서 더 뒤의 회차이며 각 처리 시점에 아직 미래이고 `scheduled` 상태인 ID만 `cancel(id:)`에 전달한다. 같은 근무의 다음 회차가 처리 중 이미 울리기 시작한 경우 그 회차의 상태를 다시 확인하고 별도 결과로 기록한다. 요청 기록에 실패했거나 원본 매핑을 확인할 수 없으면 후속 일괄 취소 대신 사용자에게 앱에서 확인할 경로를 제공한다. [Apple AlarmManager](https://developer.apple.com/documentation/alarmkit/alarmmanager)
- 같은 근무의 다른 회차가 이미 사라져 있어도 요청을 재실행할 수 있다. 취소 호출과 목록 재조회 결과를 회차별로 저장한다. 해당 회차가 아직 미래일 때 성공적으로 재조회한 목록에서 사라졌음을 확인하면 취소를 확정한다. 호출 실패·목록 실패는 `확인 필요`로 보존하고, 권한과 기기 목록이 돌아오면 다시 대조한다. 과거 시각의 목록 누락만으로 중지·취소 이력을 추정하지 않는다. [Apple 실제 알람 조회](https://developer.apple.com/documentation/alarmkit/alarmmanager/alarms)
- Dart는 계획을 대조하기 전에 기기의 취소 상태를 읽고 해당하는 미래 회차를 제외한다. 네이티브는 최종 등록 직전에 최신 취소 상태와 활성 계정 세대를 다시 확인하고 매핑을 먼저 저장한다. Intent·등록·계정 정리의 상태 변경을 직렬화하고, `schedule`이 진행되는 동안 들어온 취소도 등록 완료 후 다시 대조한다. 일반 예약 갱신은 유효한 서버 응답을 계속 요구한다. 이미 기록된 기기 취소 요청의 재시도는 확인된 로컬 매핑과 AlarmKit 목록만으로 처리한다.

### 유지·복구 기준

- 동일 구성의 취소는 앱 재실행, 근무표 새로고침, 30일 범위 갱신, 이름·색상 수정 후에도 유지한다. 근무 시작 시각이나 실제 회차 구성이 변경되면 유효한 최신 응답으로 새 구성을 판정한다. 기존의 경과 회차 재등록 방지 기준도 적용한다. 모달의 `이 근무 알람 다시 예약`은 해당 근무의 남은 회차에 대해 명시적으로 취소를 해제한다. 새로운 예약이 확인된 뒤 표시를 갱신한다.
- 삭제 확인은 요청한 날짜를 포함하는 유효한 본인 근무표 응답이나 삭제 성공으로 판단한다. 이미 적용된 요청은 근무 출근 시각을 지나고 미처리 예약이 없음을 확인한 뒤 정리한다. 확정된 로그아웃·계정 전환에서는 기존 계정의 알람부터 정리하고, 정리에 실패하면 재시도할 매핑을 보존한다. 사용자 취소는 만료 전까지 해당 계정으로 격리해 같은 계정으로 다시 로그인할 때 적용한다. 탈퇴가 확인되면 예약 정리 후 해당 계정 기록을 삭제한다.
- 초기 전환은 버전 1 저널 형식을 유지하고 네이티브 매핑·취소 파일을 추가하는 안을 우선 검증한다. 과거 저널과 실제 예약을 같은 계정의 유효한 근무표에서 계산한 ID·시각과 대조해 매핑을 재구성한다. 기능이 붙은 구성으로 바꿀 때는 확인된 미래 예약부터 순차 교체하고, 설치 후 서버·권한·소유 확인이 끝나기 전에는 기존 예약을 보존한다. 울리는 중과 지나간 회차는 교체 대상에서 제외한다. 교체 실패 시 이전 구성 복구를 시도하고 실제 예약을 확인해 사용자에게 결과를 표시한다. 매핑만 잃었을 때는 남아 있는 취소 상태를 우선 적용한다. 취소 데이터까지 유실한 환경에서는 과거 취소를 복원할 근거가 없으므로 복구 경로를 인수 시험에서 다룬다.

## 4. 구현 순서와 인수 조건

| 순서 | 구현 대상과 사용 예 | 단계 완료 조건 |
| --- | --- | --- |
| 1. iPhone 검증 | 개발용 일회성 알람 두세 건으로 iOS 26.0과 출시 대상 최신 지원 iOS에서 제목, 강조색, 중지, `.custom` 보조 버튼을 확인한다. 잠금 상태 및 첫 잠금 해제 전후, 백그라운드, OS에 의한 프로세스 종료와 사용자의 강제 종료를 구분한다. | iPhone 모델·OS·실제 표시 문구와 백그라운드 Intent 실행 여부를 기록한다. 잠금 해제 전에는 시스템 중지 동작을 별도로 확인한다. |
| 2. 표시 데이터와 Swift 예약 | `shift_alarm_schedule.dart`와 `shift_alarm_platform.dart`에 표시·매핑 데이터를 연결하고 `ShiftAlarmBridge.swift`에서 Alert와 기본 사운드를 구성한다. 예를 들어 `#FF0061A4`를 32비트 ARGB로 넘긴다. | 이전 응답의 색상 누락·잘못된 색상에서 기본 강조색을 적용한다. 동일 예약의 시각은 유지하고, 화면 서명이 바뀐 미래 예약만 교체한다. |
| 3. Intent와 로컬 처리 | 새 파일 후보 `ios/Runner/ShiftAlarmIntents.swift`에 AppIntents·AlarmKit과 네이티브 예약 서비스를 사용하는 두 Intent를 둔다. 예를 들어 `CancelRemainingShiftAlarmsIntent`가 현재 알람 ID·등록 세대로 취소를 요청한다. 새 파일 후보 `ios/Runner/ShiftAlarmStore.swift`는 Foundation·앱 컨테이너를 사용해 매핑과 취소를 기록한다. 예를 들어 Intent와 브리지가 같은 저장소에서 대상과 결과를 읽는다. | 첫 잠금 해제 이후 화면이 잠긴 상태에서도 채택한 경로로 같은 근무의 남은 예약만 취소한다. 중복 실행·중간 종료·부분 실패 후에도 기록과 실제 목록이 일치한다. |
| 4. Flutter 동기화 | `ShiftAlarmCoordinator`의 대조에 취소 상태를 연결한다. 계정 생명주기·근무표 변경·복귀 경로를 재사용한다. 서버 통신은 기존 인증 Dio, 오류는 기존 API 및 플랫폼 오류 경로를 사용한다. | 취소와 동시에 실행한 동기화·30일 갱신·앱 재실행에서도 취소한 회차가 살아나지 않는다. 실제 예약·누락·사용자 취소의 집계가 각각 맞는다. |
| 5. 앱 내 확인과 테스트 알람 | `ShiftAlarmFormSection`에 버튼 안내와 테스트 진입을 두고 `upcoming_shift_alarms_sheet.dart`에 근무별 상태를 추가한다. 기존 `PickerSheetFrame`, `AppTheme`, Cupertino와 로그인·가입 완료 진입 조건을 사용한다. | `예약됨`, `중지됨`, `취소됨`, `확인 필요`를 확인 가능한 근거에 따라 표시한다. 진행 중에는 로딩, 일부 실패에는 재시도를 제공한다. 테스트 알람은 같은 시스템 UI를 사용하며 실제 근무와 구분된 ID·만료 정책으로 예약한다. 현재 동기화의 테스트 ID 즉시 정리가 새 테스트를 조기에 없애지 않는지 확인한다. |
| 6. 통합 인수 | 기존 Flutter 모의 플랫폼과 Runner 테스트를 확장하고, Stage/TestFlight 기기의 시스템 목록과 실제 울림을 대조한다. | 아래 인수 체크리스트를 통과하고, 채택한 예약 구성·취소 유지·롤백 정책을 ADR에 기록한다. |

### 인수 체크리스트

- [ ] **iPhone 화면과 시간** — iOS 26.0 및 최신 지원 iOS에서 제목·색상·기본음·Snooze 미표시를 확인한다. 잠금화면, 앱 전면·백그라운드·종료, 무음·집중 모드, 재시동 후 첫 잠금 해제 전후에서 예상 시각과 실제 울림을 기록한다. 긴 근무명·버튼 문구·VoiceOver와 큰 글자도 확인한다.
- [ ] **버튼과 범위** — 중지 후 같은 근무의 나머지 알람은 울린다. 일괄 취소 후에는 현재 울림이 멈추고 해당 근무의 미래 대상이 AlarmKit 목록에서 사라진다. 다음 날 같은 타입, 다른 근무, 테스트 알람, 다른 계정의 기록이 영향을 받는지 각기 검사한다. 자정을 넘는 예약과 같은 시각에 여러 알람이 있는 상황을 포함한다.
- [ ] **재등록 방지와 복구** — 중복 탭, 개별 취소·목록 조회 실패, 예약 등록과 동시 취소, 앱 재실행·재동기화·30일 보충, 오프라인과 권한 철회·복구, 시간·반복 구성 변경, 색상만 변경, 명시적 재예약, 근무 삭제, 계정 전환·재로그인, 저장소 유실을 확인한다.
- [ ] **기존 기능과 마이그레이션** — 기존 앱에서 실제 미래 예약이 있는 채 업데이트한다. 부분 교체 실패와 연속 재시도, 이미 울린 회차, AlarmKit 예약 한도, iOS 26 미만·Android 기동, 기존 서버 설정 저장과 30일·최대 5회 계산을 회귀 검증한다.
- [ ] **별도 시각 재현** — 첨부에 언급된 정오 또는 예상 대비 5시간 지연은 원인 미확인이다. 재현 시 입력 `work_date`·`start_time`, 적용된 IANA 시간대, 계획 UTC 시각, AlarmKit이 반환한 고정 시각과 실제 울림 시각을 같은 사례에서 대조한다. 재현 여부와 원인 분석은 화면 개선 인수 결과와 별도로 기록한다.

## 5. 배포 범위와 롤백

1차 릴리스의 사운드는 시스템 기본음이다. 추후 번들 사운드, 미리 듣기·타입별 선택 UI, 사용자 아이콘, 장기 실행 이력을 별도 검토한다. 이 릴리스의 로컬 이력은 중지·취소 결과 표시와 재시도에 필요한 범위로 사용한다. 사용자와 날짜가 연결된 원본 값은 운영 로그 대신 기기 저장소에 둔다. [WWDC 사운드 구성](https://developer.apple.com/videos/play/wwdc2025/230/)

배포 전에 보조 버튼 생성만 중단할 수 있는 롤백 빌드를 검증한다. 이미 수락한 취소 상태를 계속 적용하면서 앱 실행·복귀 시 확인된 미래 예약을 기존 시스템 중지 구성으로 전환한다. 계정별 결정을 읽지 못하는 구버전 바이너리로 되돌리면 취소한 회차가 다시 계산될 수 있다. 기존 `SHIFT_ALARMS_ENABLED=false`는 전체 출근 알람 기능을 내리는 별도 비상 경로이며, 기기가 실행된 뒤 확인 가능한 예약을 정리한다. 롤백 시에도 이전 취소가 재등록되지 않는지 실제 목록으로 확인한다. [기존 복구 정책](SHIFT_ALARM_FRONTEND_IMPLEMENTATION_PLAN.md#인수와-복구)

초기 분석은 앱 `0f97079`의 당시 작업 트리, 인접 서버 `78b01f8`의 조회 코드와 iOS 27.1 SDK를 기준으로 했다. 구현 후 자동 검증 결과와 실기기 인수 상태는 [작업 기록](WORKLOG.md#2026-11-30-ios-시스템-출근-알람-화면-구현)에 기록한다.

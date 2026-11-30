# 자동 출근 알람 프론트엔드 구현 계획

시스템 화면의 근무 타입 색상, 남은 알람 끄기와 기기 내 취소 상태는 [시스템 출근 알람 화면 구현과 인수](SHIFT_ALARM_SYSTEM_UI_IMPLEMENTATION_PLAN.md)를 따른다.

작성일 2026-11-23 · 프론트엔드 구현 2026-11-24

이 문서는 Flutter 근무 타입 폼, Riverpod 예약 동기화, Swift AlarmKit 브리지와 실기기 인수를 다룬다. 근무 설정은 서버에 저장하고 각 iPhone은 실제 시스템 알람의 예약·취소와 검증을 담당한다. iOS 26 이상에서 사용하며 Runner의 최소 배포 대상 iOS 15를 유지한다. 설정 필드, 오류, 조회 응답 예시는 [백엔드·DB 계획](SHIFT_ALARM_BACKEND_DB_IMPLEMENTATION_PLAN.md)을 기준으로 맞춘다.

Flutter·Swift 구현과 모의 검증을 완료했다. 본인 조회 옵션과 1,440분/33일 경계는 서버 커밋 `af6d9a7`과 일치한다. iOS 27.0 시뮬레이터의 분리된 AlarmKit 앱은 권한 거부를 반환했다. 실제 예약·울림·한도·재설치 동작은 지원 iPhone과 Stage가 준비된 뒤 인수한다. [ADR-0114](DECISIONS.md#adr-0114-출근-알람은-본인-근무표의-실제-시작-시각으로-기기에서-관리한다)

2026-11-24 폼·권한 화면 후속 변경을 반영했다. 화면의 반복 횟수는 첫 알람 이후의 횟수로 표시하고, API에는 첫 알람을 포함한 개수를 전달한다. [ADR-0116](DECISIONS.md#adr-0116-출근-알람-옵션은-첫-알람-이후의-반복을-표시한다)

## 현재 앱에서 연결할 경로

| 영역 | 기존 경로와 변경점 |
| --- | --- |
| 내비게이션 | `CalendarPage` 상단 톱니 → root Navigator의 `SettingsPage` → 근무 관리 → ‘출근 알람 권한’ 토글 → iOS의 앱 설정. 앱의 설정 화면은 로그인·가입 완료 진입 조건을 재사용한다. |
| 기기 예약 목록 | `SettingsPage` → 근무 관리 → ‘예약된 알람’ → Cupertino 하단 모달. 모달에서 AlarmKit의 실제 예약을 조회한다. |
| 근무 타입 | `ShiftTemplateSettingsPage` → 공용 `ShiftTypeFormModal` → `ShiftTemplateSettingsNotifier` → `ShiftTypeService` → 기존 Dio API. 설정 UI를 공용 폼에 넣어 생성·편집에서 함께 사용한다. |
| 근무표 | `WorkShiftService`의 단건 저장, 수정, 삭제, 배치 저장 후 콜백이 저장 확정 지점이다. 기존 위젯 갱신과 알람 갱신을 병행 연결하고, 타입 서비스는 생성 성공 콜백을 추가한다. 향후 별도 템플릿 적용 진입점이 생기면 동일한 저장 성공 이벤트를 사용한다. |
| 인증·앱 생명주기 | `lib/main.dart`의 `ShiftMateApp` 첫 활성 프레임에서 앱 업데이트 확인과 로그인에 앞서 권한을 요청한다. `AuthWrapper`에서 로그인·프로필 완료·복귀·사용자 시간대 변경을 관찰한다. `auth_provider.dart`의 로그아웃·탈퇴 완료/세션 종료 경로에서 이전 계정 알람을 정리한다. |
| 네이티브 | `ios/Runner/AppDelegate.swift`의 `didInitializeImplicitFlutterEngine`에서 브리지를 등록한다. Runner의 `FlutterSceneDelegate` 구성에 맞춰 현재 엔진의 messenger를 사용한다. `Runner/Info.plist`와 Runner 대상의 Swift 소스 등록을 수정한다. |

데이터 흐름은 폼 입력 → 타입 API 저장 → 본인 근무표 조회 → 예약 계산 → AlarmKit 반영 → 실제 목록 검증이다. 폼 초안·선택 팝업·스크롤은 위젯이 소유하고, 계정별 동기화 결과·권한·서버 응답 상태는 Riverpod에서 소유한다. 동일한 인증 Dio와 기존 `DioException → ApiException` 매핑을 사용한다. 예약 오류는 브리지의 결과로 받아 API 저장 오류와 별도로 표시한다.

## 1. API 모델과 근무 타입 설정

- `shift_type_api_model.dart`의 조회·생성·수정 모델에 4개 `snake_case` 필드를 연결한다. 기본값은 OFF, 30분 전, 5분 간격, 첫 알람 1개다. 모두 빠진 기존 응답은 화면 모델에서 기본값으로 해석하고 서버 지원 여부를 별도로 확인한다. 일부만 오거나 타입·조합이 잘못된 응답은 확인 실패로 처리한다.
- `WorkShiftService`에 `include_alarm_settings=true`를 쓰는 본인 조회를 추가한다. 예약 전용 응답 모델에서 `alarm_settings_version=1`, `work_shift_id`, `shift_type_id`, `work_date`, `start_time`, 알람 설정의 완전성을 검사한다. 구 서버처럼 버전이 빠진 응답은 확인 실패로 처리한다. 이 기기에서 신규 알람 필드를 쓸 수 있는지 호환을 확인하고, 확인할 수 없으면 알람 편집을 잠그고 기존 근무 타입 필드는 계속 편집할 수 있게 한다.
- 공용 폼의 시간 섹션 아래에 출근 알람 토글, 첫 알람, 반복 횟수, 반복 간격, 예상 시각을 순서대로 배치한다. 시간과 알람의 입력 외형을 공유하고 첫 알람은 기존 시간 선택 시트를 시간·분 휠로 사용한다. 알람을 끄면 상세를 숨기고 설정값을 보존한다. ‘반복 횟수’ 필드는 `없음`, `1회`~`4회` 중 선택된 값을 표시한다. 반복을 선택한 경우에만 ‘반복 간격’을 표시하고 1~10분 중에서 선택한다. 예상 시각은 순서와 시각을 카드에 표시하며 근무일보다 앞서면 ‘전날’을 붙인다.
- 선행 시간은 1분~24시간이다. 저장 계약의 `alarm_repeat_count`는 첫 알람을 포함한 1~5개이며, 이전에 저장된 간격 1~1,440분을 읽고 보존할 수 있다. 마지막 알람이 출근 시각과 같거나 늦으면 오류를 표시하고 저장을 막는다. 시간 지정을 끄면 알람 섹션을 숨기고 알람 필드를 저장 요청에서 생략한다. 기존 버전에 속한 근무는 그 근무가 참조한 시작 시각을 적용한다.
- Android와 iOS 26 미만에서는 편집을 잠그고 근무 타입 폼에서 지원 OS를 안내한다. 지원 기기의 미결정 권한은 앱의 첫 활성 프레임에서 요청한다. 권한을 조정하려면 설정의 ‘출근 알람 권한’ 토글로 시스템 설정을 연다. 서버 설정은 권한과 독립적으로 저장한다. 변경하지 않은 알람 필드와 지원이 확인되지 않은 기기의 알람 필드는 요청에서 생략한다. 알람만 수정하면 시간 필드도 생략하고, 사용자가 시간을 해제할 때는 기존 두 시간의 명시적 `null` 계약을 적용한다. 색상 직렬화는 유지한다.
- API 저장 성공 후 기존 목록·달력 상태를 갱신하고 동기화를 요청한다. 알람 필드를 보낸 경우 응답이 변경을 확인해 줘야 알람 설정 저장을 완료로 표시한다. 예를 들어 서버 롤백 중 응답에서 알람 필드가 빠지면 근무 타입 변경 결과와 알람 설정 미확인을 구분한다. API 오류는 폼 안에 표시하며 초안을 보존한다. 저장 이후 권한·조회·예약 확인이 실패하면 설정 저장과 기기 예약 결과를 따로 표시한다. `AppTheme`의 Cupertino 폼, 안전영역, 가변 폭·큰 글자, 첫 오류 스크롤과 단일 저장 버튼을 재사용한다.

## 2. Swift 브리지와 기기 저장소

- MethodChannel로 지원 여부, 권한 조회·요청, 예약, 취소, 실제 목록, 앱 설정 열기를 연결한다. EventChannel로 `alarmUpdates`와 `authorizationUpdates`를 관찰하고 구독을 해제한다. 권한 변경은 동기화에, 목록 이벤트는 화면 갱신에 사용한다. 동기화에서 발생시킨 이벤트가 재예약 루프를 만들지 않게 한다. 브리지는 `#available(iOS 26.0, *)`로 분기하고, 지원하지 않는 플랫폼은 Dart에서 채널 호출 전에 판정한다. [Apple AlarmManager](https://developer.apple.com/documentation/alarmkit/alarmmanager)
- Runner에 `NSAlarmKitUsageDescription`을 추가한다. 권한 문구는 “근무 시작 시간에 맞춰 출근 알람을 자동으로 설정하기 위해 사용합니다.”다. Swift는 UTC epoch 밀리초를 `Date`로 받아 `Alarm.Schedule.fixed(Date)`로 일회성 예약한다. 제목에 근무 타입과 계산에 사용한 출근 시간을 넣고 시스템 중지 동작을 사용한다. iOS 26.0과 26.1 이상에서 사용할 Alert 생성자가 다르므로 availability에 맞춰 분기한다. 이번에는 기본 Alert만 사용한다. [Apple 권한 안내](https://developer.apple.com/documentation/bundleresources/information-property-list/nsalarmkitusagedescription), [WWDC AlarmKit 소개](https://developer.apple.com/videos/play/wwdc2025/230/), [Apple Alert API](https://developer.apple.com/documentation/alarmkit/alarmpresentation/alert-swift.struct)
- 논리 키는 API 환경, 사용자 ID, 영속적 `work_shift_id`, 반복 인덱스다. 기존 `uuid` 패키지의 고정 네임스페이스로 안정적인 UUID를 생성하는 방안을 적용한다. 로컬 저널은 계정, 키, UUID, 예약 시각, 구성 식별값, 작업 중/확인/취소 재시도 상태를 버전 있는 형태로 저장한다. 앱 전용 파일을 원자적으로 교체하고 예약·취소 전에 작업을 기록한다. 로그와 저널에는 근무 메모·토큰을 쓰지 않는다.
- `AlarmManager.alarms`에서 ID·고정 시각·상태를 받아 대조한다. SDK의 `Alarm`은 예약 때 보낸 구성 메타데이터를 공개하지 않는다. 근무 예약은 결정적 UUID의 고정 접두사로 식별한다. 이전 빌드의 테스트 예약은 전용 UUID로 식별해 취소를 시도한다. 매핑 유실 시 유효한 서버 스냅샷에서 기대 UUID를 다시 계산하고, 관리 ID의 구성이나 연결을 확인할 수 없으면 해당 미래 예약을 취소한 뒤 다시 만든다. 권한·목록을 확인하지 못하면 예약 변경을 보류하고 ‘확인 필요’를 표시한다. [Apple 실제 알람 조회](https://developer.apple.com/documentation/alarmkit/alarmmanager/alarms)

## 3. 30일 예약 계산과 동기화

### 시간 계산

1. 위젯의 기존 정책을 참고해 유효한 사용자 IANA 시간대를 우선하고 없거나 잘못된 경우 기기 IANA 시간대를 사용한다. 둘 다 해석할 수 없으면 ‘확인 필요’로 처리한다. `work_date`는 달력 날짜로 보존하고 해당 근무가 참조하는 `start_time`을 합쳐 절대 시각으로 바꾼다. 야간 근무의 다음 날 종료는 시작일을 옮기지 않는다.
2. 서머타임 중복 시각의 첫 번째 발생을 사용하고 존재하지 않는 시각은 누락으로 표시한다. 달력 날짜·시간을 역변환해 검증한다. 유효한 프로필 시간대가 있으면 기기 시간대만 바뀔 때도 동일한 근무 시작 기준을 적용한다. 시스템 고정 예약은 절대 시각으로 유지된다. [WWDC 고정 예약 설명](https://developer.apple.com/videos/play/wwdc2025/230/)
3. 출근 절대 시각에서 선행 분을 빼고, 반복 인덱스 0부터 `횟수 - 1`까지 간격을 더한다. 실제 알람 시각에 `now < alarm_at ≤ now + 30 × 24시간`을 적용한다. OFF와 시작 시간 없는 근무는 제외한다. 사용자 정의 타입도 같은 규칙을 사용한다.
4. 본인 근무표 조회 시작일은 소유자 시간대의 오늘, 종료일은 `now + 30 × 24시간 + 최대 선행 시간`을 같은 시간대의 날짜로 변환한 날이다. 양끝을 포함한다. 반복은 첫 시각 이후에 오므로 선행 여유는 최대 선행 시간으로 계산한다. 제안 상한 1,440분과 API 최대 33일을 기준으로 DST·월·연도 경계를 검증한다. 11월 25일 00:30 근무의 60분 전은 11월 24일 23:30이며, 종료 경계 다음 날 근무도 알람이 범위 안이면 포함한다.

### 예약 반영

- 부팅 시 인증·가입 완료 후, 앱 복귀, 근무표 쓰기 성공, 근무 타입 생성·편집·삭제 성공, 시간대·권한 변경 때 실행한다. 요청을 직렬화하고 겹치는 요청은 합친다. 진행 중 변경은 한 번 더 최신 데이터로 실행한다. 계정·요청 세대가 바뀐 서버 응답은 버리고 네이티브 작업 뒤에도 계정을 재확인한다. 조회는 인증 Dio만 공유하고 변경 콜백 없이 구성해 provider 순환을 피한다.
- 정상 서버 응답과 정상 AlarmKit 목록을 확보하면 기존 ID·시각·구성을 대조한다. 동일 예약은 유지하고 삭제·OFF·시간/표시 변경 대상의 미래 예약을 취소한다. 변경 알람은 취소 확인 후 다시 예약한다. 취소에 실패하면 저널에 남기고 해당 슬롯의 새 예약을 보류한다. 새 알람은 가까운 시각부터 예약한다. 실행 중이거나 지난 알람은 재예약하지 않으며, 기존 예약이 확인된 뒤 시각이 지난 슬롯을 보존해 근무 변경 후 같은 반복 회차를 다시 등록하지 않도록 검증한다.
- `maximumLimitReached` 발생 시 추가 예약을 멈추고 확인된 유효 예약을 유지한다. 남은 미예약 항목과 첫 누락 시각을 기록하고 다음 동기화에서 재시도한다. OS 예약 한도는 실기기 검증 항목으로 둔다. 변경 뒤 실제 목록을 다시 읽어 확인된 건수와 범위를 계산한다. [Apple 예약 한도 오류](https://developer.apple.com/documentation/alarmkit/alarmmanager/alarmerror/maximumlimitreached)
- 네트워크·파싱·목록 실패 시 기존 예약을 유지하고 확인 실패를 표시한다. 로그아웃, 계정 변경, 탈퇴 완료 또는 이전 세션 종료가 확정되면 해당 계정의 미래 알람·테스트 알람을 정리한다. 정리에 실패하면 저널을 보존하고 다음 실행/복귀에서 재시도한다. 로그인은 계속 진행하고 새 계정의 자동 예약은 이전 계정 분리가 확인된 뒤 시작한다.

## 4. 출근 알람 권한

- 첫 활성 프레임에서 `requestInitialAuthorization`을 호출한다. 지원 iOS의 `notDetermined`만 네이티브 권한을 요청하고 실행 중 요청을 합친다. 로그인·서버 조회 없이 요청할 수 있다. [Apple 권한 요청](https://developer.apple.com/documentation/alarmkit/alarmmanager/requestauthorization%28%29)
- 설정 항목은 ‘출근 알람 권한’ 라벨과 토글을 표시한다. 두 방향 모두 iOS 앱 설정으로 이동하며 권한의 실제 결과는 앱 복귀 때 읽는다. 미지원 기기는 토글을 잠근다. [UIKit 앱 설정 열기](https://developer.apple.com/documentation/uikit/uiapplication/opensettingsurlstring)
- 근무 타입을 저장하면 예약 확인, 예약 없음, 일부 예약, 권한·확인 필요 등 해당 기기의 결과를 안내한다. 기존 테스트 예약은 동기화 또는 계정 정리에서 취소를 시도한다.

## 5. 예약된 출근 알람 조회

- `readUpcomingAlarms`는 AlarmKit `list`를 사용해 조회 시점에 아직 울리지 않은 예약을 읽는다. `scheduled` 상태의 미래 출근 알람이며 테스트 예약은 제외한다. 활성 계정 저널에 기록된 ID와 시각을 대조한 뒤 오래된 계정이나 소유를 확인할 수 없는 기록의 표시를 보류한다. [Apple 실제 알람 조회](https://developer.apple.com/documentation/alarmkit/alarmmanager/alarms)
- 모달은 예약 개수와 날짜·시간을 기기 현지 시각으로 보여 준다. 정상 빈 목록, 권한 필요, 지원 여부와 조회 실패를 구분한다. 실패 시 같은 기기 조회를 다시 실행한다. 모달의 진입과 재조회는 읽기 요청만 보낸다.

## 구현 경로와 신규 파일

| 순서 | 파일·범위 | 역할과 사용 예 |
| --- | --- | --- |
| FE 0 | 격리 AlarmKit 검증 | SDK 타입 검사와 시뮬레이터 권한 거부를 확인했다. iOS 26.0·최신 지원 실기기의 예약, 강제 종료·잠금·무음·집중 모드·재시동, 한도·중첩·재설치를 인수한다. |
| FE 1 | `domain/shift_alarm_settings.dart`, `domain/shift_alarm_schedule.dart` | 설정·부분 변경은 기존 CRUD DTO와 폼이 공유한다. 예약 계산은 `timezone`과 `uuid`를 사용한다. 예를 들어 `planShiftAlarms`에 시계 기준과 소유자 IANA 시간대를 전달한다. |
| FE 2 | `ios/Runner/ShiftAlarmBridge.swift` | Runner 엔진의 Flutter 채널과 AlarmKit을 연결한다. `list`로 시스템 예약을 읽고 iOS 백업 대상에서 제외된 앱 전용 파일에 저널을 원자적으로 기록한다. |
| FE 2 | `data/shift_alarm_platform.dart`, `data/shift_alarm_journal.dart` | 플랫폼 채널과 테스트 어댑터의 호출 계약을 정의한다. 저널은 JSON 버전·계정·UUID·시각·구성 식별자·작업 상태를 복원한다. 앱이 다시 시작하면 저널과 시스템 목록을 비교한다. |
| FE 3 | `application/shift_alarm_coordinator.dart` | Riverpod 상태, 인증 Dio 본인 조회, 권한과 계정 수명, 예약 대조를 연결한다. 근무 변경 콜백의 `onDataChanged`는 진행 중 조회를 무효화하고 다시 읽는다. |
| FE 4 | `presentation/shift_alarm_form_section.dart`, `calendar/presentation/widgets/shift_type_setting_field.dart`, `SettingsPage` | AppTheme의 Cupertino 입력 필드를 시간·알람 설정에서 공유한다. 반복 횟수 필드는 `value`로 선택값을 표시한다. 설정은 coordinator에서 권한을 읽고 기존 네이티브 앱 설정 열기를 호출한다. |
| FE 4 | `presentation/upcoming_shift_alarms_sheet.dart` | 공용 `PickerSheetFrame`과 Riverpod coordinator를 사용해 기기 예약을 표시한다. 예를 들어 설정의 ‘예약된 알람’ 행에서 `showUpcomingShiftAlarms(context)`를 호출한다. |
| FE 5 | `test/features/shift_alarm/shift_alarm_test.dart` | Flutter test, 모의 Dio·플랫폼 채널과 주입 시계로 서버 계약, 계산, 기기 동기화, 좁은 화면·가로·큰 글자를 검증한다. `flutter test --no-pub test/features/shift_alarm`로 재현한다. |

## 인수와 복구

실기기 검증의 한도·재설치 결과를 확인한 뒤 복구 정책을 재평가한다.

- [x] Flutter에서 공통 기본값·필드 생략, 반복 조합, 자정 전날, 현재 시각 제외와 30일 끝 포함, DST 경계와 본인 근무 응답의 시작 시각을 검증했다.
- [x] 모의 Dio·AlarmKit으로 서버 장애와 구버전, 시스템 목록·취소 실패, 한도, 동시 요청, 매핑 유실·계정 전환·오프라인 로그아웃과 테스트 알람 격리를 검증했다. 기존 타입 폼·설정·인증 및 전체 Flutter 회귀 결과는 WORKLOG를 따른다.
- [x] 모의 플랫폼으로 앱 업데이트 확인·로그인 전 첫 활성 프레임의 권한 요청, 기존 결정 존중, 시스템 설정에서 돌아올 때 토글 갱신을 검증했다. Flutter 위젯 테스트로 시간 지정에 따른 알람 표시, 시간·분 휠, 반복 `없음`~`4회`, 1~10분 간격과 전날 미리보기를 검증했다.
- [ ] Stage와 TestFlight에서 iOS 26.0·최신 지원 iOS의 최초 권한창·설정 복귀, 실제 울림과 중지, 다중 알람 중첩, 권한 철회 및 재허용, 재시동, 재설치·저장소 유실, 계정 전환, 30일 보충·한도 시 안내를 인수한다. iOS 26 미만과 Android의 폼·설정·기동도 확인한다.
- [x] 기능 중지용 앱은 `--dart-define=SHIFT_ALARMS_ENABLED=false`로 빌드한다. 다음 실행·복귀에 확인 가능한 출근·테스트 예약을 취소하고 새 예약을 보류한다. 시뮬레이션으로 정리 범위와 신규 요청 차단을 확인했다. 앱을 열지 않은 기기에는 기존 예약이 남을 수 있다.

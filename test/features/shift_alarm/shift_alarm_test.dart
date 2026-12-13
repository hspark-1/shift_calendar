// ignore_for_file: non_constant_identifier_names

import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_mate/core/network/api_client.dart';
import 'package:shift_mate/core/push/push_providers.dart';
import 'package:shift_mate/core/theme/app_theme.dart';
import 'package:shift_mate/features/app_update/application/app_update_controller.dart';
import 'package:shift_mate/features/calendar/data/models/shift_type_api_model.dart';
import 'package:shift_mate/features/calendar/data/services/work_shift_service.dart';
import 'package:shift_mate/features/calendar/presentation/widgets/shift_type_form_modal.dart';
import 'package:shift_mate/features/home_widget/application/widget_sync_coordinator.dart';
import 'package:shift_mate/features/shift_alarm/application/shift_alarm_coordinator.dart';
import 'package:shift_mate/features/shift_alarm/data/shift_alarm_journal.dart';
import 'package:shift_mate/features/shift_alarm/data/shift_alarm_platform.dart';
import 'package:shift_mate/features/shift_alarm/domain/shift_alarm_schedule.dart';
import 'package:shift_mate/features/shift_alarm/domain/shift_alarm_settings.dart';
import 'package:shift_mate/features/shift_alarm/presentation/upcoming_shift_alarms_sheet.dart';
import 'package:shift_mate/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:shift_mate/features/auth/domain/entities/user.dart';
import 'package:shift_mate/features/auth/presentation/pages/settings_page.dart';
import 'package:shift_mate/features/auth/presentation/providers/auth_provider.dart';
import 'package:shift_mate/main.dart' show AuthWrapper, ShiftMateApp;
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

void _testIosWidgets(String description, WidgetTesterCallback callback) =>
    testWidgets(
      description,
      callback,
      variant: const TargetPlatformVariant({TargetPlatform.iOS}),
    );

const _three = ShiftAlarmSettings(enabled: true, repeat_count: 3);

ShiftAlarmWork _work({
  String id = 'shift-1',
  String type = 'type-1',
  DateTime? date,
  Duration? start = const Duration(hours: 8, minutes: 30),
  ShiftAlarmSettings settings = _three,
  int? color,
  String name = '데이',
}) => ShiftAlarmWork(
  id: id,
  date: date ?? DateTime.utc(2026, 11, 25),
  shift_type_id: type,
  name: name,
  start: start,
  settings: settings,
  color: color,
);

class _AlarmPlatform implements ShiftAlarmPlatform {
  @override
  bool is_ios = true;

  bool supported = true;
  bool listing_fails = false;
  bool cancel_fails = false;
  bool omit_scheduled = false;
  bool replacement_fails = false;
  int maximum = 100;
  int authorization_requests = 0;
  int settings_opened = 0;
  ShiftAlarmAuthorization permission = ShiftAlarmAuthorization.authorized;
  String? journal;
  final registered = <String, SystemShiftAlarm>{};
  final schedules = <String>[];
  final targets = <String, ShiftAlarmTarget>{};
  final cancels = <String>[];
  final actions =
      <({String scope, ShiftAlarmGroupKey group, ShiftAlarmAction action})>[];
  ShiftAlarmDeviceState device = const ShiftAlarmDeviceState();

  @override
  Stream<Object?> get changes => const Stream.empty();

  @override
  Future<bool> isSupported() async => supported;

  @override
  Future<ShiftAlarmAuthorization> authorization() async => permission;

  @override
  Future<ShiftAlarmAuthorization> requestAuthorization() async {
    authorization_requests++;
    return permission = ShiftAlarmAuthorization.authorized;
  }

  @override
  Future<List<SystemShiftAlarm>> alarms() async {
    if (listing_fails) throw PlatformException(code: 'unavailable');
    return registered.values.toList();
  }

  @override
  Future<void> schedule(
    ShiftAlarmTarget target, {
    required String secondary,
    String? legacy_title,
  }) async {
    final id = target.id;
    final at = target.at;
    if (replacement_fails && registered.containsKey(id)) {
      throw PlatformException(code: 'replacement_failed');
    }
    if (registered.length >= maximum && !registered.containsKey(id)) {
      throw PlatformException(code: 'maximum_limit_reached');
    }
    schedules.add(id);
    targets[id] = target;
    if (!omit_scheduled) registered[id] = (id: id, at: at, scheduled: true);
  }

  @override
  Future<void> cancel(String id) async {
    if (cancel_fails) throw PlatformException(code: 'unavailable');
    cancels.add(id);
    registered.remove(id);
  }

  @override
  Future<void> setScope(String? scope, {String? forget}) async {}

  @override
  Future<ShiftAlarmDeviceState> deviceState(
    String scope, {
    bool retry = false,
  }) async => device;

  @override
  Future<void> prune(
    String scope,
    DateTime start,
    DateTime end,
    Set<String> work_ids,
  ) async {}

  @override
  Future<void> action(
    String scope,
    ShiftAlarmGroupKey group,
    ShiftAlarmAction action,
  ) async {
    actions.add((scope: scope, group: group, action: action));
  }

  @override
  Future<void> testAlarm(
    String scope,
    String name,
    int color,
    String secondary,
  ) async {}

  @override
  Future<bool> openSettings() async {
    settings_opened++;
    return true;
  }

  @override
  Future<String?> readJournal() async => journal;

  @override
  Future<void> writeJournal(String payload) async => journal = payload;
}

class _TestAuthRepository implements AuthRepository {
  _TestAuthRepository(this.signed_in);

  final bool signed_in;

  @override
  Future<bool> isLoggedIn() async => signed_in;

  @override
  Future<User> getProfile() async => const User(
    id: 'owner',
    email: 'owner@example.test',
    name: '근무자',
    requires_profile_setup: false,
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _PendingAppUpdate extends AppUpdateController {
  _PendingAppUpdate() : super(repository: null);

  final pending = Completer<void>();

  @override
  Future<void> check() => pending.future;
}

class _Harness {
  _Harness({
    bool enabled = true,
    bool signed_in = true,
    AppUpdateController? app_update,
  }) {
    app = ProviderContainer(
      overrides: [
        // Alarm tests do not exercise the account push preference API.
        pushPreferencesEnabledProvider.overrideWithValue(false),
        if (app_update != null)
          appUpdateControllerProvider.overrideWith((_) => app_update),
        authRepositoryProvider.overrideWithValue(
          _TestAuthRepository(signed_in),
        ),
        shiftAlarmProvider.overrideWith(
          (_) => ShiftAlarmCoordinator(
            platform: platform,
            environment: 'stage',
            enabled: enabled,
            load:
                ({required start_date, required end_date, cancel_token}) async {
                  reads++;
                  if (fetch != null) return fetch!(cancel_token);
                  if (failure != null) throw failure!;
                  return work;
                },
            device_timezone: () async => 'Asia/Seoul',
            now: () => now,
          ),
        ),
      ],
    );
    controller = app.read(shiftAlarmProvider.notifier);
    addTearDown(app.dispose);
  }

  final platform = _AlarmPlatform();
  late final ProviderContainer app;
  late final ShiftAlarmCoordinator controller;
  DateTime now = DateTime.utc(2026, 11, 23, 5);
  List<ShiftAlarmWork> work = [_work()];
  Future<List<ShiftAlarmWork>> Function(CancelToken?)? fetch;
  Object? failure;
  int reads = 0;

  ShiftAlarmState get state => app.read(shiftAlarmProvider);

  Future<void> start([String owner = 'owner']) async {
    controller.setSession(owner, 'Asia/Seoul');
    await controller.sync();
  }
}

void main() {
  setUpAll(tz_data.initializeTimeZones);

  test('시스템 보조 버튼은 숨김을 설정한 경우를 제외하면 직접 취소로 등록한다', () {
    const action = String.fromEnvironment('SHIFT_ALARM_SECONDARY_ACTION');
    final container = ProviderContainer(
      overrides: [dioProvider.overrideWithValue(Dio())],
    );
    addTearDown(container.dispose);

    expect(
      container.read(shiftAlarmProvider.notifier).secondary,
      action == 'off' ? 'off' : 'direct',
    );
  });

  test('기본값, OFF 부분 수정, 기존 응답, 반복 조합', () {
    const defaults = ShiftAlarmSettings();
    expect(defaults.toJson(), {
      'alarm_enabled': false,
      'alarm_minutes_before': 30,
      'alarm_repeat_interval_minutes': 5,
      'alarm_repeat_count': 1,
    });
    expect(_three.copyWith(enabled: false).changesFrom(_three), {
      'alarm_enabled': false,
    });
    expect(ShiftAlarmSettings.readOptional({}), isNull);
    expect(ShiftAlarmSettings.readOptional({'alarm_enabled': true}), isNull);
    expect(
      () => ShiftAlarmSettings.fromJson({
        ...defaults.toJson(),
        'alarm_repeat_count': '3',
      }),
      throwsFormatException,
    );
    expect(_three.copyWith(minutes_before: 10).is_valid, isFalse);
    expect(_three.copyWith(minutes_before: 11).is_valid, isTrue);
    expect(_three.copyWith(repeat_count: 5).is_valid, isTrue);
    expect(_three.copyWith(repeat_count: 6).is_valid, isFalse);
    expect(_three.copyWith(minutes_before: 1440).is_valid, isTrue);
    expect(_three.copyWith(minutes_before: 1441).is_valid, isFalse);
    final update = UpdateShiftTypeRequest(
      alarm_changes: {'alarm_enabled': false},
      include_times: false,
    );
    expect(update.toJson(), {'alarm_enabled': false});
    expect(UpdateShiftTypeRequest().toJson(), {
      'start_time': null,
      'end_time': null,
    });
  });

  test('달력 경계, 전날, 현재 제외와 30일 종료 포함', () {
    final now = DateTime.utc(2026, 11, 23, 14, 30);
    final seoul = tz.getLocation('Asia/Seoul');
    final scope = shiftAlarmScope('stage', 'owner');
    final plan = planShiftAlarms(
      scope: scope,
      now: now,
      location: seoul,
      work: [
        _work(
          id: 'elapsed',
          date: DateTime.utc(2026, 11, 24),
          start: const Duration(minutes: 30),
          settings: const ShiftAlarmSettings(enabled: true, minutes_before: 60),
        ),
        _work(
          id: 'tomorrow',
          start: const Duration(minutes: 30),
          settings: const ShiftAlarmSettings(enabled: true, minutes_before: 60),
        ),
        _work(
          id: 'edge',
          date: DateTime.utc(2026, 12, 24),
          start: const Duration(minutes: 30),
          settings: const ShiftAlarmSettings(enabled: true, minutes_before: 60),
        ),
        _work(id: 'off', settings: const ShiftAlarmSettings()),
        _work(id: 'time-null', start: null),
      ],
    );
    expect(plan.targets.map((alarm) => alarm.at), [
      DateTime.utc(2026, 11, 24, 14, 30),
      DateTime.utc(2026, 12, 23, 14, 30),
    ]);
    expect(shiftAlarmRange(now, seoul).end, DateTime.utc(2026, 12, 24));
    expect(
      shiftAlarmId(scope, 'edge', 0),
      isNot(shiftAlarmId('other', 'edge', 0)),
    );
  });

  test('서머타임 중복 시 첫 시각, 누락 시각은 별도 집계', () {
    final ny = tz.getLocation('America/New_York');
    final fold = planShiftAlarms(
      scope: 'owner',
      work: [
        _work(
          date: DateTime.utc(2026, 11, 1),
          start: const Duration(hours: 1, minutes: 30),
          settings: const ShiftAlarmSettings(enabled: true),
        ),
      ],
      now: DateTime.utc(2026, 10, 31),
      location: ny,
    );
    expect(fold.targets.single.at, DateTime.utc(2026, 11, 1, 5));
    final gap = planShiftAlarms(
      scope: 'owner',
      work: [
        _work(
          date: DateTime.utc(2027, 3, 14),
          start: const Duration(hours: 2, minutes: 30),
        ),
      ],
      now: DateTime.utc(2027, 3, 13),
      location: ny,
    );
    expect(gap.targets, isEmpty);
    expect(gap.unresolved, 1);
    expect(
      shiftAlarmRange(DateTime.utc(2027, 3, 13, 4, 59), ny).end,
      DateTime.utc(2027, 4, 13),
    );
  });

  test('본인 조회의 버전·옵션·기간, 빈 목록과 구버전 응답 구분', () async {
    Object payload = {
      'success': true,
      'data': {'alarm_settings_version': 1, 'work_shifts': []},
    };
    final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid'))
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) {
            expect(request.queryParameters, {
              'start_date': '2026-11-23',
              'end_date': '2026-12-24',
              'include_alarm_settings': true,
            });
            handler.resolve(
              Response(requestOptions: request, statusCode: 200, data: payload),
            );
          },
        ),
      );
    addTearDown(dio.close);
    final service = WorkShiftService(dio);
    Future<List<ShiftAlarmWork>> read() => service.getWorkShiftsForAlarms(
      start_date: DateTime.utc(2026, 11, 23),
      end_date: DateTime.utc(2026, 12, 24),
    );
    expect(await read(), isEmpty);
    payload = {
      'success': true,
      'data': {'work_shifts': []},
    };
    await expectLater(read(), throwsFormatException);
    final row = {
      'work_shift_id': 'id',
      'work_date': '2026-11-25',
      'shift_type_id': 'type',
      'shift_type_name': '이름',
      'start_time': '08:30:00',
      'alarm_settings': _three.toJson(),
    };
    payload = {
      'success': true,
      'data': {
        'alarm_settings_version': 1,
        'work_shifts': [row],
      },
    };
    expect((await read()).single.start, const Duration(hours: 8, minutes: 30));
    payload = {
      'success': true,
      'data': {
        'alarm_settings_version': 1,
        'work_shifts': [row, row],
      },
    };
    await expectLater(read(), throwsFormatException);
  });

  test('실제 목록 재확인, 중복 방지, 시간 변경·삭제와 OFF', () async {
    final h = _Harness();
    await h.start();
    expect(h.state.status, ShiftAlarmStatus.verified);
    expect(h.state.reservations.length, 3);
    await h.controller.sync();
    expect(h.platform.schedules, hasLength(3));
    expect(h.platform.cancels, isEmpty);
    h.work = [_work(start: const Duration(hours: 9))];
    await h.controller.sync();
    expect(h.platform.cancels, hasLength(3));
    expect(h.state.reservations.first.at, DateTime.utc(2026, 11, 24, 23, 30));
    h.work = [_work(settings: const ShiftAlarmSettings())];
    await h.controller.sync();
    expect(h.state.status, ShiftAlarmStatus.empty);
    expect(h.platform.registered, isEmpty);
  });

  test('같은 근무의 취소는 동기화와 표시 변경에 유지되고 시간 변경에는 새로 계산된다', () async {
    final h = _Harness()
      ..work = [_work(), _work(id: 'next', date: DateTime.utc(2026, 11, 26))];
    await h.start();
    final first = h.state.reservations.first;
    final group = (
      work_id: first.group.work_id,
      revision: first.group.revision,
    );
    h.now = first.at.add(const Duration(seconds: 1));
    for (final slot in first.group.slots) {
      h.platform.registered.remove(slot.id);
    }
    h.platform.device = ShiftAlarmDeviceState(excluded: {group: 0});
    h.work = [_work(name: '주간', color: 0xFF112233), h.work.last];
    await h.controller.sync();
    await h.controller.sync();
    expect(h.platform.schedules, hasLength(6));
    expect(h.state.status, ShiftAlarmStatus.verified);
    expect(
      h.state.reservations.map((item) => item.group.work_id),
      everyElement('next'),
    );

    h.work = [_work(start: const Duration(hours: 9)), h.work.last];
    await h.controller.sync();
    expect(
      h.state.reservations
          .where((item) => item.group.work_id == group.work_id)
          .map((item) => item.index),
      [1, 2],
    );
    expect(h.state.reservations, hasLength(5));
  });

  test('30일 경계가 이동해도 전체 회차와 취소 구성 식별자는 보존된다', () {
    final now = DateTime.utc(2026, 11, 23, 23, 2);
    final date = DateTime.utc(2026, 12, 24);
    final original = _work(date: date, color: 0xFF112233);
    final location = tz.getLocation('Asia/Seoul');
    final first = planShiftAlarms(
      scope: 'scope',
      work: [original],
      now: now,
      location: location,
    ).targets.single;
    final after = planShiftAlarms(
      scope: 'scope',
      work: [_work(date: date, name: '주간')],
      now: now.add(const Duration(hours: 1)),
      location: location,
    ).targets;
    expect(first.group.slots, hasLength(3));
    expect(after, hasLength(3));
    expect(
      after.map((item) => item.group.revision),
      everyElement(first.group.revision),
    );
    expect(after.first.id, first.id);
    expect(first.title, '데이 근무 · 08:30 출근');
  });

  test('표시 교체 실패 시 이전 예약을 유지하고 다음 동기화에서 다시 교체한다', () async {
    final h = _Harness();
    await h.start();
    final original = Map.of(h.platform.registered);
    h.platform.replacement_fails = true;
    h.work = [_work(color: 0xFF112233)];
    await h.controller.sync();
    expect(h.platform.registered, original);
    expect(h.state.status, ShiftAlarmStatus.partial);
    expect(h.platform.cancels, isEmpty);
    h.platform.replacement_fails = false;
    await h.controller.sync();
    expect(h.platform.registered, original);
    expect(h.state.status, ShiftAlarmStatus.verified);
    expect(
      h.platform.targets.values.map((item) => item.color),
      everyElement(0xFF112233),
    );
  });

  test('삭제 실패는 확인 필요이며 복구 후 다시 확인', () async {
    final h = _Harness();
    await h.start();
    h.work = [];
    h.platform.cancel_fails = true;
    await h.controller.sync();
    expect(h.state.status, ShiftAlarmStatus.needsCheck);
    expect(h.platform.registered, hasLength(3));
    h.platform.cancel_fails = false;
    await h.controller.sync();
    expect(h.state.status, ShiftAlarmStatus.empty);
  });

  test('오프라인, 구 서버와 시스템 조회 실패에서 기존 예약 유지', () async {
    final h = _Harness();
    await h.start();
    final last = h.state.checked_at;
    h.work = [];
    h.failure = const FormatException('old contract');
    await h.controller.sync();
    expect(h.state.status, ShiftAlarmStatus.needsCheck);
    expect(h.state.checked_at, last);
    expect(h.state.can_edit, isFalse);
    h.failure = null;
    h.platform.listing_fails = true;
    await h.controller.sync();
    expect(h.state.status, ShiftAlarmStatus.needsCheck);
    expect(h.state.can_edit, isTrue);
    expect(h.platform.cancels, isEmpty);
    expect(h.platform.registered, hasLength(3));
  });

  test('한도에서는 가까운 예약 보존, 누락 표시 및 재시도', () async {
    final h = _Harness()..platform.maximum = 2;
    await h.start();
    expect(h.state.status, ShiftAlarmStatus.partial);
    expect(h.state.limit_reached, isTrue);
    expect(h.state.first_missing_at, DateTime.utc(2026, 11, 24, 23, 10));
    expect(h.platform.schedules, hasLength(2));
    h.platform.maximum = 10;
    await h.controller.sync();
    expect(h.state.status, ShiftAlarmStatus.verified);
    expect(h.platform.schedules, hasLength(3));
  });

  test('호출이 성공해도 실제 목록에 없으면 예약 성공을 표시하지 않는다', () async {
    final h = _Harness()..platform.omit_scheduled = true;
    await h.start();
    expect(h.state.status, ShiftAlarmStatus.partial);
    expect(h.state.reservations, isEmpty);
  });

  test('이미 울린 슬롯의 시간을 바꿔도 같은 회차를 다시 만들지 않는다', () async {
    final h = _Harness();
    await h.start();
    final elapsed = h.state.reservations.first;
    h.now = elapsed.at.add(const Duration(minutes: 1));
    h.platform.registered.remove(elapsed.id);
    h.work = [_work(start: const Duration(hours: 10))];
    await h.controller.sync();
    expect(h.state.reservations, hasLength(2));
    expect(h.platform.schedules.where((id) => id == elapsed.id), hasLength(1));
  });

  test('매핑 유실 후 관리 알람을 대조하고 다른 식별자는 건드리지 않는다', () async {
    final h = _Harness();
    await h.start();
    final ids = h.platform.registered.keys.toSet();
    h.platform.journal = '{"interrupted":true}';
    h.platform.registered['unrelated'] = (
      id: 'unrelated',
      at: h.now.add(const Duration(days: 1)),
      scheduled: true,
    );
    await h.controller.sync();
    expect(h.platform.cancels.toSet(), ids);
    expect(h.state.reservations, hasLength(3));
    expect(h.platform.registered.keys.toSet(), {...ids, 'unrelated'});
  });

  test('앱 초기화는 로그인과 조회 전에 미결정 권한을 한 번만 요청한다', () async {
    final h = _Harness()
      ..platform.permission = ShiftAlarmAuthorization.notDetermined;
    await Future.wait([
      h.controller.requestInitialAuthorization(),
      h.controller.requestInitialAuthorization(),
    ]);
    expect(h.platform.authorization_requests, 1);
    expect(h.reads, 0);
    expect(h.state.authorization, ShiftAlarmAuthorization.authorized);
    await h.start();
    expect(h.state.reservations, hasLength(3));
    await h.controller.requestInitialAuthorization();
    expect(h.platform.authorization_requests, 1);
  });

  for (final permission in [
    ShiftAlarmAuthorization.denied,
    ShiftAlarmAuthorization.authorized,
  ]) {
    test('기존 권한 결정이 있으면 다시 요청하지 않는다 $permission', () async {
      final h = _Harness()..platform.permission = permission;
      await h.controller.requestInitialAuthorization();
      expect(h.platform.authorization_requests, 0);
      expect(h.state.authorization, permission);
    });
  }

  test('기존 테스트 알람을 정리하고 출근 예약은 유지한다', () async {
    final h = _Harness();
    h.platform.registered[shift_alarm_test_id] = (
      id: shift_alarm_test_id,
      at: h.now.add(const Duration(minutes: 1)),
      scheduled: true,
    );
    await h.start();
    expect(h.platform.cancels, [shift_alarm_test_id]);
    expect(h.state.reservations, hasLength(3));
    await h.controller.endSession();
    expect(h.platform.registered, isEmpty);
  });

  test('오프라인 로그아웃의 정리 실패를 저장하고 다른 계정 예약보다 먼저 재시도', () async {
    final h = _Harness();
    await h.start();
    final first = h.platform.registered.keys.toSet();
    h.platform.cancel_fails = true;
    await h.controller.endSession();
    expect(ShiftAlarmJournal.decode(h.platform.journal).cleanup, isTrue);
    await h.start('owner-2');
    expect(h.state.status, ShiftAlarmStatus.needsCheck);
    expect(h.platform.registered.keys.toSet(), first);
    h.platform.cancel_fails = false;
    await h.controller.sync();
    expect(h.platform.registered, hasLength(3));
    expect(h.platform.registered.keys.toSet().intersection(first), isEmpty);
    expect(ShiftAlarmJournal.decode(h.platform.journal).cleanup, isFalse);
  });

  test('동기화 중 변경은 취소된 조회를 버리고 다음 조회만 예약', () async {
    final h = _Harness();
    final first = Completer<List<ShiftAlarmWork>>();
    final started = Completer<void>();
    CancelToken? previous;
    h.fetch = (token) {
      previous = token;
      started.complete();
      return first.future;
    };
    h.controller.setSession('owner', 'Asia/Seoul');
    await started.future;
    h.fetch = null;
    h.work = [_work(id: 'new')];
    h.controller.onDataChanged();
    expect(previous?.isCancelled, isTrue);
    first.complete([_work(id: 'obsolete')]);
    await h.controller.sync();
    expect(h.reads, 2);
    final scope = shiftAlarmScope('stage', 'owner');
    expect(h.platform.schedules, [
      for (var i = 0; i < 3; i++) shiftAlarmId(scope, 'new', i),
    ]);
  });

  test('중지 빌드는 기존 예약을 정리하고 조회·권한 요청을 생략한다', () async {
    final h = _Harness(enabled: false);
    final scope = shiftAlarmScope('stage', 'owner');
    final id = shiftAlarmId(scope, 'shift', 0);
    final at = h.now.add(const Duration(hours: 1));
    h.platform.registered[id] = (id: id, at: at, scheduled: true);
    h.platform.registered['unrelated'] = (
      id: 'unrelated',
      at: at,
      scheduled: true,
    );

    await h.start();
    expect(h.state.status, ShiftAlarmStatus.disabled);
    expect(h.platform.registered.keys, ['unrelated']);
    expect(h.reads, 0);
    h.platform.permission = ShiftAlarmAuthorization.notDetermined;
    await h.controller.requestInitialAuthorization();
    expect(h.platform.authorization_requests, 0);
  });

  test('iOS 26 미만에서는 네트워크와 알람 사용 없음', () async {
    final h = _Harness()..platform.supported = false;
    await h.start();
    expect(h.state.status, ShiftAlarmStatus.unsupported);
    expect(h.reads, 0);
    expect(h.platform.schedules, isEmpty);
  });

  testWidgets('첫 프레임에서 앱 업데이트 확인과 로그인 전에 권한을 요청하고 복귀에서 중복하지 않는다', (
    tester,
  ) async {
    final app_update = _PendingAppUpdate();
    final h = _Harness(signed_in: false, app_update: app_update)
      ..platform.permission = ShiftAlarmAuthorization.notDetermined;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: h.app, child: const ShiftMateApp()),
    );
    await tester.pump();
    expect(find.byType(AuthWrapper), findsNothing);
    expect(h.platform.authorization_requests, 1);
    expect(h.reads, 0);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(h.platform.authorization_requests, 1);
    app_update.pending.complete();
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('iOS 채널에서 예약 시각·ID·상태를 왕복한다', (tester) async {
    const channel = MethodChannel('shiftmate/shift_alarm');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls = <MethodCall>[];
    final target = planShiftAlarms(
      scope: 'scope',
      work: [_work(color: 0xFF112233)],
      now: DateTime.utc(2026, 11, 24),
      location: tz.getLocation('Asia/Seoul'),
    ).targets.first;
    final alarm_id = target.id;
    final at = target.at;
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return switch (call.method) {
        'isSupported' => true,
        'authorization' => 'authorized',
        'list' => [
          {'id': alarm_id, 'at': at.millisecondsSinceEpoch, 'scheduled': true},
        ],
        _ => null,
      };
    });
    try {
      const bridge = IosShiftAlarmPlatform();
      expect(await bridge.isSupported(), isTrue);
      expect(await bridge.authorization(), ShiftAlarmAuthorization.authorized);
      await bridge.schedule(target, secondary: 'direct');
      expect(calls.last.arguments, {
        'id': alarm_id,
        'at': at.millisecondsSinceEpoch,
        'title': '데이 근무 · 08:30 출근',
        'group': target.group.toPlatform(),
        'index': 0,
        'color': 0xFF112233,
        'secondary': 'direct',
        'legacy_title': null,
      });
      expect((await bridge.alarms()).single, (
        id: alarm_id,
        at: at,
        scheduled: true,
      ));
      await bridge.cancel(alarm_id);
      expect(calls.last.arguments, {'id': alarm_id});
    } finally {
      debugDefaultTargetPlatformOverride = null;
      messenger.setMockMethodCallHandler(channel, null);
    }
  });

  testWidgets('설정의 예약 목록에서 직접 취소하고 근무별 이력을 확인한다', (tester) async {
    final h = _Harness();
    await h.start();
    final group = h.state.reservations.first.group;
    final key = (work_id: group.work_id, revision: group.revision);
    ShiftAlarmDetail detail(
      int index,
      ShiftAlarmPhase phase, {
      bool restore = false,
    }) => (
      group: key,
      date: group.date,
      name: group.name,
      start: group.start,
      id: group.slots[index].id,
      at: DateTime.fromMillisecondsSinceEpoch(
        group.slots[index].at,
        isUtc: true,
      ),
      phase: phase,
      can_restore: restore,
    );
    h.platform.device = ShiftAlarmDeviceState(
      details: [detail(0, ShiftAlarmPhase.scheduled)],
    );
    await tester.binding.setSurfaceSize(const Size(667, 375));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: h.app,
        child: CupertinoApp(
          theme: AppTheme.lightTheme,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(1.7),
              disableAnimations: true,
            ),
            child: child!,
          ),
          home: Builder(
            builder: (context) => CupertinoButton(
              onPressed: () => showUpcomingShiftAlarms(context),
              child: const Text('열기'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('열기'));
    await tester.pumpAndSettle();
    expect(find.text('11월 25일 · 데이 · 08:30 출근'), findsOneWidget);
    final cancel = find.text('남은 알람 모두 끄기');
    await tester.ensureVisible(cancel);
    await tester.tap(cancel);
    await tester.pumpAndSettle();
    expect(h.platform.actions, isEmpty);
    h.platform.registered.clear();
    h.platform.device = ShiftAlarmDeviceState(
      details: [
        detail(0, ShiftAlarmPhase.stopped),
        detail(1, ShiftAlarmPhase.cancelled, restore: true),
        detail(2, ShiftAlarmPhase.needsCheck, restore: true),
      ],
      excluded: {key: 0},
    );
    await tester.tap(find.text('끄기'));
    await tester.pumpAndSettle();
    expect(h.platform.actions.single.action, ShiftAlarmAction.cancel);
    expect(find.textContaining('취소됨'), findsOneWidget);
    expect(find.textContaining('중지됨'), findsOneWidget);
    expect(find.textContaining('확인 필요'), findsOneWidget);
    expect(find.text('취소 다시 확인'), findsOneWidget);
    expect(find.text('이 근무 알람 다시 예약'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  _testIosWidgets('알람만 끄고 저장하면 상세와 근무 시간을 생략한다', (tester) async {
    final shift = ShiftTypeApiModel(
      shiftTypeId: 'type',
      code: 'D',
      name: '데이',
      startTime: '08:30:00',
      endTime: '16:30:00',
      crossesMidnight: false,
      durationMinutes: 480,
      alarm_settings: _three,
    );
    UpdateShiftTypeRequest? submitted;
    await tester.pumpWidget(
      CupertinoApp(
        theme: AppTheme.lightTheme,
        home: ShiftTypeFormModal(
          shiftType: shift,
          existingTypes: [shift],
          alarm_state: const ShiftAlarmState(
            supported: true,
            server_ready: true,
          ),
          onUpdate: (request) async {
            submitted = request;
            return '테스트 응답';
          },
        ),
      ),
    );
    final toggle = find.byKey(const Key('shift_alarm_enabled'));
    await tester.ensureVisible(toggle);
    await tester.pumpAndSettle();
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(tester.widget<CupertinoSwitch>(toggle).value, isFalse);
    await tester.tap(find.byKey(const Key('shift_type_complete_button')));
    await tester.pumpAndSettle();
    expect(submitted?.toJson(), {
      'code': 'D',
      'name': '데이',
      'alarm_enabled': false,
    });
  });

  _testIosWidgets('설정의 알람 토글은 실제 권한을 보이고 시스템 설정으로 이동한다', (tester) async {
    final h = _Harness()..platform.permission = ShiftAlarmAuthorization.denied;
    final text_scale = ValueNotifier(1.0);
    addTearDown(text_scale.dispose);
    await h.app.read(authProvider.notifier).checkAuthStatus();
    await h.start();
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: h.app,
        child: CupertinoApp(
          theme: AppTheme.lightTheme,
          builder: (context, child) => ValueListenableBuilder<double>(
            valueListenable: text_scale,
            builder: (context, scale, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(scale),
                disableAnimations: true,
              ),
              child: child!,
            ),
            child: child,
          ),
          home: const SettingsPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('출근 알람 권한'), findsOneWidget);
    expect(find.text('내 출근 알람'), findsNothing);
    expect(find.text('시스템 설정'), findsNothing);
    final toggle = find.byKey(const ValueKey('shift-alarm-permission-switch'));
    Finder rowFor(String title) =>
        find.ancestor(of: find.text(title), matching: find.byType(Row)).first;
    final permissions = rowFor('출근 알람 권한');
    expect(tester.getSize(permissions).height, 56);
    expect(
      tester.getSize(permissions).height,
      tester.getSize(rowFor('근무 패턴 설정')).height,
    );
    expect(
      tester.getSize(permissions).height,
      tester.getSize(rowFor('예약된 알람')).height,
    );
    expect(tester.getSize(toggle).height, greaterThanOrEqualTo(44));

    text_scale.value = 1.8;
    await tester.pumpAndSettle();
    await tester.ensureVisible(toggle);
    await tester.pumpAndSettle();
    expect(tester.widget<CupertinoSwitch>(toggle).value, isFalse);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(h.platform.settings_opened, 1);
    expect(tester.widget<CupertinoSwitch>(toggle).value, isFalse);
    h.platform.permission = ShiftAlarmAuthorization.authorized;
    await h.controller.sync();
    await tester.pumpAndSettle();
    expect(tester.widget<CupertinoSwitch>(toggle).value, isTrue);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(h.platform.settings_opened, 2);
    expect(tester.widget<CupertinoSwitch>(toggle).value, isTrue);
    expect(find.text('알람 테스트'), findsNothing);
    expect(find.text('상태 다시 확인'), findsNothing);
    h.platform.supported = false;
    await h.controller.sync();
    await tester.pumpAndSettle();
    expect(tester.widget<CupertinoSwitch>(toggle).onChanged, isNull);
    expect(find.text('iOS 26 이상 지원'), findsNothing);
    await tester.binding.setSurfaceSize(const Size(667, 375));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('현재 예약 조회는 오프라인에서도 실제 기기의 다음 알람만 시간순으로 읽는다', () async {
    final h = _Harness()
      ..work = [
        _work(),
        _work(id: 'shift-2', date: DateTime.utc(2026, 11, 26)),
      ];
    await h.start();
    final scheduled = h.platform.registered.values.toList();
    expect(scheduled, hasLength(6));
    h.now = scheduled[0].at;
    final inactive = scheduled[1];
    final removed = scheduled[2];
    final actual = h.platform.registered;
    actual
      ..clear()
      ..addEntries(scheduled.reversed.map((alarm) => MapEntry(alarm.id, alarm)))
      ..[inactive.id] = (id: inactive.id, at: inactive.at, scheduled: false)
      ..remove(removed.id)
      ..[shift_alarm_test_id] = (
        id: shift_alarm_test_id,
        at: scheduled.last.at,
        scheduled: true,
      )
      ..['unrelated'] = (
        id: 'unrelated',
        at: scheduled.last.at,
        scheduled: true,
      );
    h.failure = StateError('오프라인');
    await h.controller.sync();
    final reads = h.reads;
    final journal = h.platform.journal;

    expect(await h.controller.readUpcomingAlarms(), [
      for (final alarm in scheduled.skip(3)) alarm.at,
    ]);
    expect(h.reads, reads);
    expect(h.platform.schedules, hasLength(6));
    expect(h.platform.cancels, isEmpty);
    expect(h.platform.journal, journal);
  });

  test('예약 조회는 계정이 다르거나 예약 소유자를 확인할 수 없으면 시간 표시를 보류한다', () async {
    final h = _Harness();
    await h.start('first-account');
    final original_journal = h.platform.journal;
    h.platform.journal = null;
    await expectLater(
      h.controller.readUpcomingAlarms(),
      throwsA(ShiftAlarmReadError.unavailable),
    );
    h.platform.journal = original_journal;
    h.platform.cancel_fails = true;
    await h.start('other-account');
    await expectLater(
      h.controller.readUpcomingAlarms(),
      throwsA(ShiftAlarmReadError.unavailable),
    );
  });

  _testIosWidgets('설정에서 실제 기기 알람 목록을 열고 오류 후 재조회한다', (tester) async {
    final h = _Harness()
      ..work = [
        for (var day = 25; day <= 29; day++)
          _work(id: 'shift-$day', date: DateTime.utc(2026, 11, day)),
      ];
    await h.app.read(authProvider.notifier).checkAuthStatus();
    await h.start();
    final scheduled = h.platform.registered.values.toList();
    h.platform.listing_fails = true;
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: h.app,
        child: CupertinoApp(
          theme: AppTheme.lightTheme,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(1.8),
              disableAnimations: true,
            ),
            child: child!,
          ),
          home: const SettingsPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final entry = find.text('예약된 알람');
    final sheet = find.byKey(const ValueKey('upcoming-shift-alarms-sheet'));
    Finder inSheet(String text) =>
        find.descendant(of: sheet, matching: find.text(text));
    Future<void> press(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    await press(entry);
    expect(inSheet('예약된 알람을 확인하지 못했어요.'), findsOneWidget);
    h.platform.listing_fails = false;
    h.platform.registered.remove(scheduled.last.id);
    await press(inSheet('다시 확인'));
    expect(inSheet('총 14개'), findsOneWidget);
    String labelFor(DateTime time) {
      final local = time.toLocal();
      return '${local.month}월 ${local.day}일 ${alarmClockText(local)}';
    }

    final first = inSheet(labelFor(scheduled.first.at));
    final last = inSheet(labelFor(scheduled[13].at));
    expect(first.hitTestable(), findsOneWidget);
    expect(inSheet(labelFor(scheduled.last.at)), findsNothing);
    final scroll = find.byKey(const ValueKey('upcoming-shift-alarms-scroll'));
    await tester.ensureVisible(last);
    await tester.pumpAndSettle();
    expect(last.hitTestable(), findsOneWidget);
    expect(
      tester.getRect(scroll).bottom,
      lessThan(tester.getTopLeft(inSheet('닫기')).dy),
    );
    await press(inSheet('닫기'));
    expect(sheet, findsNothing);

    h.platform.registered.clear();
    await press(entry);
    expect(inSheet('울릴 알람이 없어요.'), findsOneWidget);
    await press(inSheet('닫기'));
    h.platform.permission = ShiftAlarmAuthorization.denied;
    await press(entry);
    expect(inSheet('알람 권한을 허용한 뒤 확인해 주세요.'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  _testIosWidgets('시간 지정을 끄면 알람을 숨기고 저장에서 알람 설정을 생략한다', (tester) async {
    final shift = ShiftTypeApiModel(
      shiftTypeId: 'type',
      code: 'D',
      name: '데이',
      startTime: '08:30:00',
      endTime: '16:30:00',
      crossesMidnight: false,
      durationMinutes: 480,
      alarm_settings: _three,
    );
    UpdateShiftTypeRequest? submitted;
    await tester.pumpWidget(
      CupertinoApp(
        home: ShiftTypeFormModal(
          shiftType: shift,
          existingTypes: [shift],
          alarm_state: const ShiftAlarmState(
            supported: true,
            server_ready: true,
          ),
          onUpdate: (request) async {
            submitted = request;
            return '테스트 응답';
          },
        ),
      ),
    );
    final time = find.byKey(const Key('shift_type_has_time_switch'));
    final alarm = find.byKey(const Key('shift_alarm_enabled'));
    await tester.ensureVisible(time);
    expect(alarm, findsOneWidget);
    await tester.tap(time);
    await tester.pumpAndSettle();
    expect(alarm, findsNothing);
    expect(find.byKey(const ValueKey('shift-alarm-preview')), findsNothing);
    await tester.tap(time);
    await tester.pumpAndSettle();
    expect(tester.widget<CupertinoSwitch>(alarm).value, isTrue);
    await tester.tap(time);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('shift_type_complete_button')));
    await tester.pumpAndSettle();
    expect(submitted?.toJson(), {
      'code': 'D',
      'name': '데이',
      'start_time': null,
      'end_time': null,
    });
  });

  _testIosWidgets('지원 iOS의 근무 폼에서 테스트 알람과 울림 안내를 숨긴다', (tester) async {
    final shift = ShiftTypeApiModel(
      shiftTypeId: 'type',
      code: 'D',
      name: '데이',
      startTime: '08:30:00',
      endTime: '16:30:00',
      crossesMidnight: false,
      durationMinutes: 480,
      alarm_settings: _three,
    );
    await tester.pumpWidget(
      CupertinoApp(
        home: ShiftTypeFormModal(
          shiftType: shift,
          existingTypes: [shift],
          alarm_state: const ShiftAlarmState(
            supported: true,
            server_ready: true,
          ),
          on_alarm_test: (_, _) async {},
        ),
      ),
    );
    expect(find.byKey(const Key('shift-alarm-preview')), findsOneWidget);
    expect(find.text('테스트 알람'), findsNothing);
    expect(find.textContaining('중지는 지금 울리는 알람만 꺼요.'), findsNothing);
  });

  _testIosWidgets('선행 시간 휠, 반복 없음~4회, 1~10분 간격과 전날 미리보기', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final shift = ShiftTypeApiModel(
      shiftTypeId: 'type',
      code: 'N',
      name: '야간',
      startTime: '00:30:00',
      endTime: '08:00:00',
      crossesMidnight: false,
      durationMinutes: 450,
      alarm_settings: const ShiftAlarmSettings(enabled: true),
    );
    UpdateShiftTypeRequest? submitted;
    await tester.pumpWidget(
      CupertinoApp(
        theme: AppTheme.lightTheme,
        home: ShiftTypeFormModal(
          shiftType: shift,
          existingTypes: [shift],
          alarm_state: const ShiftAlarmState(
            supported: true,
            server_ready: true,
          ),
          onUpdate: (request) async {
            submitted = request;
            return '테스트 응답';
          },
        ),
      ),
    );
    final lead = find.byKey(const Key('shift-alarm-lead-time'));
    final count = find.byKey(const Key('shift-alarm-total-count'));
    final interval = find.byKey(const Key('shift-alarm-repeat-interval'));
    final preview = find.byKey(const Key('shift-alarm-preview'));
    Finder repeatValue(String value) =>
        find.descendant(of: count, matching: find.text(value));
    expect(repeatValue('없음'), findsOneWidget);
    expect(repeatValue('첫 알람만 울려요.'), findsNothing);
    expect(interval, findsNothing);

    Future<void> press(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    await press(lead);
    expect(
      find.byKey(const ValueKey('elapsed-time-picker-sheet')),
      findsOneWidget,
    );
    final hours = tester
        .widget<CupertinoPicker>(
          find.byKey(const ValueKey('elapsed-hours-wheel')),
        )
        .scrollController!;
    final minutes = tester
        .widget<CupertinoPicker>(
          find.byKey(const ValueKey('elapsed-minutes-wheel')),
        )
        .scrollController!;
    final apply = find.byKey(const ValueKey('time-picker-apply'));
    minutes.jumpToItem(0);
    await tester.pumpAndSettle();
    expect(tester.widget<CupertinoButton>(apply).onPressed, isNull);
    hours.jumpToItem(1);
    await tester.pumpAndSettle();
    minutes.jumpToItem(35);
    await tester.pumpAndSettle();
    expect(find.text('1시간 35분'), findsOneWidget);
    hours.jumpToItem(24);
    await tester.pumpAndSettle();
    expect(find.text('24시간 0분'), findsOneWidget);
    hours.jumpToItem(1);
    await tester.pumpAndSettle();
    minutes.jumpToItem(35);
    await tester.pumpAndSettle();
    await press(apply);
    expect(find.text('1시간 35분 전'), findsOneWidget);
    expect(
      find.descendant(of: preview, matching: find.text('전날 22:55')),
      findsOneWidget,
    );

    await press(count);
    final sheet = find.byType(CupertinoActionSheet);
    Finder choice(String text) =>
        find.descendant(of: sheet, matching: find.text(text));
    for (final label in ['없음', '1회', '2회', '3회', '4회']) {
      expect(choice(label), findsOneWidget);
    }
    expect(choice('5회'), findsNothing);
    await press(choice('4회'));
    expect(repeatValue('4회'), findsOneWidget);
    expect(repeatValue('첫 알람 포함 총 5번'), findsNothing);
    expect(interval, findsOneWidget);

    await press(interval);
    for (var minute = 1; minute <= 10; minute++) {
      expect(choice('$minute분'), findsOneWidget);
    }
    expect(choice('11분'), findsNothing);
    await press(choice('10분'));
    var preceding_bottom = tester
        .getBottomLeft(
          find.descendant(of: preview, matching: find.text('예상 알람 시간')),
        )
        .dy;
    for (final (index, clock) in [
      '전날 22:55',
      '전날 23:05',
      '전날 23:15',
      '전날 23:25',
      '전날 23:35',
    ].indexed) {
      final row = find.descendant(
        of: preview,
        matching: find.byKey(ValueKey('shift-alarm-preview-time-$index')),
      );
      final label = find.descendant(
        of: row,
        matching: find.text(index == 0 ? '첫 알람' : '${index + 1}번째'),
      );
      final time = find.descendant(of: row, matching: find.text(clock));
      expect(tester.getRect(row).top, greaterThan(preceding_bottom));
      expect(tester.getRect(label).right, lessThan(tester.getRect(time).left));
      expect(tester.getCenter(label).dy, closeTo(tester.getCenter(time).dy, 1));
      expect(tester.widget<Text>(time).textAlign, TextAlign.end);
      preceding_bottom = tester.getRect(row).bottom;
    }
    await press(find.byKey(const Key('shift_type_complete_button')));
    expect(submitted?.toJson(), {
      'code': 'N',
      'name': '야간',
      'alarm_minutes_before': 95,
      'alarm_repeat_count': 5,
      'alarm_repeat_interval_minutes': 10,
    });

    await press(count);
    await press(choice('없음'));
    expect(interval, findsNothing);
    expect(
      find.byKey(const ValueKey('shift-alarm-preview-time-1')),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Android에서 실제 알람·위젯 provider는 동기화와 채널을 호출하지 않는다',
    (tester) async {
      final dio = Dio();
      var requests = 0;
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            requests++;
            handler.reject(DioException(requestOptions: options));
          },
        ),
      );
      final container = ProviderContainer(
        overrides: [dioProvider.overrideWithValue(dio)],
      );
      addTearDown(container.dispose);
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      var native_calls = 0;
      for (final name in [
        'home_widget',
        'shiftmate/shift_alarm',
        'shiftmate/shift_alarm_events',
      ]) {
        final channel = MethodChannel(name);
        messenger.setMockMethodCallHandler(channel, (_) async {
          native_calls++;
          return true;
        });
        addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      }

      final alarms = container.read(shiftAlarmProvider.notifier);
      final widgets = container.read(widgetSyncCoordinatorProvider);
      expect(container.read(shiftAlarmProvider).supported, isFalse);
      expect(widgets.enabled, isFalse);
      await alarms.requestInitialAuthorization();
      alarms.setSession('owner', 'Asia/Seoul');
      await alarms.sync();
      alarms.onDataChanged();
      await alarms.endSession();
      await widgets.setSession(owner_id: 'owner', timezone: 'Asia/Seoul');
      await widgets.sync(force: true);
      await widgets.setSession();

      expect(requests, 0);
      expect(native_calls, 0);
      expect(tester.takeException(), isNull);
    },
    variant: const TargetPlatformVariant({TargetPlatform.android}),
  );

  testWidgets(
    'Android에서는 기존 서버 알람 설정이 있어도 편집·테스트를 노출하거나 전송하지 않는다',
    (tester) async {
      final shift = ShiftTypeApiModel(
        shiftTypeId: 'type',
        code: 'D',
        name: '데이',
        startTime: '08:30:00',
        endTime: '16:30:00',
        crossesMidnight: false,
        durationMinutes: 480,
        alarm_settings: _three,
      );
      UpdateShiftTypeRequest? submitted;
      var test_calls = 0;
      await tester.pumpWidget(
        CupertinoApp(
          theme: AppTheme.lightTheme,
          home: ShiftTypeFormModal(
            shiftType: shift,
            existingTypes: [shift],
            // 플랫폼 차단은 서버/기기 상태가 잘못 지원 가능으로 표시되어도 적용한다.
            alarm_state: const ShiftAlarmState(
              supported: true,
              server_ready: true,
            ),
            on_alarm_test: (_, _) async {
              test_calls++;
            },
            onUpdate: (request) async {
              submitted = request;
              return '테스트 응답';
            },
          ),
        ),
      );
      expect(find.text('출근 알람'), findsNothing);
      expect(find.byKey(const Key('shift_alarm_enabled')), findsNothing);
      expect(find.text('테스트 알람'), findsNothing);
      await tester.tap(find.byKey(const Key('shift_type_complete_button')));
      await tester.pumpAndSettle();
      expect(submitted?.alarm_changes, isEmpty);
      expect(submitted?.toJson(), {
        'code': 'D',
        'name': '데이',
        'start_time': '08:30:00',
        'end_time': '16:30:00',
      });
      expect(test_calls, 0);
      expect(tester.takeException(), isNull);
    },
    variant: const TargetPlatformVariant({TargetPlatform.android}),
  );

  testWidgets(
    'Android 설정에서는 근무 패턴만 유지하고 알람 메뉴를 숨긴다',
    (tester) async {
      final h = _Harness();
      await h.app.read(authProvider.notifier).checkAuthStatus();
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: h.app,
          child: const CupertinoApp(home: SettingsPage()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('근무 패턴 설정'), findsOneWidget);
      expect(find.text('출근 알람 권한'), findsNothing);
      expect(find.text('예약된 알람'), findsNothing);
      expect(
        find.byKey(const ValueKey('shift-alarm-permission-switch')),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
    variant: const TargetPlatformVariant({TargetPlatform.android}),
  );

  _testIosWidgets('폼 미리보기와 지원되지 않은 토글', (tester) async {
    final shift = ShiftTypeApiModel(
      shiftTypeId: 'type',
      code: 'D',
      name: '데이',
      startTime: '08:30:00',
      endTime: '16:30:00',
      crossesMidnight: false,
      durationMinutes: 480,
      alarm_settings: _three,
    );
    await tester.binding.setSurfaceSize(const Size(375, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    Widget app(ShiftAlarmState state, {bool dark = false}) => CupertinoApp(
      theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
      builder: dark
          ? (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(3.2),
                disableAnimations: true,
              ),
              child: child!,
            )
          : null,
      home: ShiftTypeFormModal(
        shiftType: shift,
        existingTypes: [shift],
        alarm_state: state,
      ),
    );
    await tester.pumpWidget(
      app(const ShiftAlarmState(supported: true, server_ready: true)),
    );
    final preview = find.byKey(const ValueKey('shift-alarm-preview'));
    await tester.ensureVisible(preview);
    expect(
      find.descendant(of: preview, matching: find.text('08:00')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: preview, matching: find.text('08:05')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: preview, matching: find.text('08:10')),
      findsOneWidget,
    );
    await tester.binding.setSurfaceSize(const Size(700, 375));
    await tester.pumpWidget(
      app(
        const ShiftAlarmState(supported: true, server_ready: true),
        dark: true,
      ),
    );
    final last_row = find.byKey(const ValueKey('shift-alarm-preview-time-2'));
    await tester.ensureVisible(last_row);
    await tester.pumpAndSettle();
    final time = find.descendant(of: last_row, matching: find.text('08:10'));
    expect(time.hitTestable(), findsOneWidget);
    final decoration = tester.widget<Container>(preview).decoration!;
    final background = (decoration as BoxDecoration).color!;
    for (final text in ['3번째', '08:10']) {
      final cell = find.descendant(of: last_row, matching: find.text(text));
      expect(
        AppTheme.contrastRatio(
          tester.widget<Text>(cell).style!.color!,
          background,
        ),
        greaterThanOrEqualTo(4.5),
      );
    }
    expect(tester.takeException(), isNull);
    await tester.binding.setSurfaceSize(const Size(375, 700));
    await tester.pumpWidget(app(const ShiftAlarmState(supported: false)));
    final toggle = tester.widget<CupertinoSwitch>(
      find.byKey(const Key('shift_alarm_enabled')),
    );
    expect(toggle.onChanged, isNull);
    expect(tester.takeException(), isNull);
  });
}

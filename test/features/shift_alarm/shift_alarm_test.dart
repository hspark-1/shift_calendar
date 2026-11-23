// ignore_for_file: non_constant_identifier_names

import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_mate/core/theme/app_theme.dart';
import 'package:shift_mate/features/calendar/data/models/shift_type_api_model.dart';
import 'package:shift_mate/features/calendar/data/services/work_shift_service.dart';
import 'package:shift_mate/features/calendar/presentation/widgets/shift_type_form_modal.dart';
import 'package:shift_mate/features/shift_alarm/application/shift_alarm_coordinator.dart';
import 'package:shift_mate/features/shift_alarm/data/shift_alarm_journal.dart';
import 'package:shift_mate/features/shift_alarm/data/shift_alarm_platform.dart';
import 'package:shift_mate/features/shift_alarm/domain/shift_alarm_schedule.dart';
import 'package:shift_mate/features/shift_alarm/domain/shift_alarm_settings.dart';
import 'package:shift_mate/features/shift_alarm/presentation/shift_alarm_page.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

const _three = ShiftAlarmSettings(enabled: true, repeat_count: 3);

ShiftAlarmWork _work({
  String id = 'shift-1',
  String type = 'type-1',
  DateTime? date,
  Duration? start = const Duration(hours: 8, minutes: 30),
  ShiftAlarmSettings settings = _three,
}) => ShiftAlarmWork(
  id: id,
  date: date ?? DateTime.utc(2026, 11, 25),
  shift_type_id: type,
  name: '데이',
  start: start,
  settings: settings,
);

class _AlarmPlatform implements ShiftAlarmPlatform {
  @override
  bool is_ios = true;

  bool supported = true;
  bool listing_fails = false;
  bool cancel_fails = false;
  bool omit_scheduled = false;
  int maximum = 100;
  int authorization_requests = 0;
  ShiftAlarmAuthorization permission = ShiftAlarmAuthorization.authorized;
  String? journal;
  final registered = <String, SystemShiftAlarm>{};
  final schedules = <String>[];
  final cancels = <String>[];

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
  Future<void> schedule(String id, DateTime at, String title) async {
    if (registered.length >= maximum) {
      throw PlatformException(code: 'maximum_limit_reached');
    }
    schedules.add(id);
    if (!omit_scheduled) registered[id] = (id: id, at: at, scheduled: true);
  }

  @override
  Future<void> cancel(String id) async {
    if (cancel_fails) throw PlatformException(code: 'unavailable');
    cancels.add(id);
    registered.remove(id);
  }

  @override
  Future<bool> openSettings() async => true;

  @override
  Future<String?> readJournal() async => journal;

  @override
  Future<void> writeJournal(String payload) async => journal = payload;
}

class _Harness {
  _Harness({bool enabled = true}) {
    app = ProviderContainer(
      overrides: [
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

  test('권한 요청은 수동, 테스트 예약은 독립적으로 검증·정리', () async {
    final h = _Harness()
      ..platform.permission = ShiftAlarmAuthorization.notDetermined;
    await h.start();
    expect(h.state.status, ShiftAlarmStatus.permission);
    expect(h.platform.authorization_requests, 0);
    expect(await h.controller.testAlarm(), ShiftAlarmTestResult.scheduled);
    expect(h.platform.authorization_requests, 1);
    await h.controller.sync();
    expect(h.state.reservations, hasLength(3));
    expect(
      h.platform.registered[shift_alarm_test_id]!.at,
      h.now.add(const Duration(minutes: 1)),
    );
    expect(await h.controller.testAlarm(), ShiftAlarmTestResult.scheduled);
    expect(
      h.platform.schedules.where((id) => id == shift_alarm_test_id),
      hasLength(1),
    );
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

  test('중지 빌드는 예약을 정리하고 서버 조회 및 새 테스트 예약을 막는다', () async {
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
    expect(await h.controller.testAlarm(), ShiftAlarmTestResult.unavailable);
  });

  test('iOS 26 미만에서는 네트워크와 알람 사용 없음', () async {
    final h = _Harness()..platform.supported = false;
    await h.start();
    expect(h.state.status, ShiftAlarmStatus.unsupported);
    expect(h.reads, 0);
    expect(h.platform.schedules, isEmpty);
  });

  testWidgets('iOS 채널에서 예약 시각·ID·상태를 왕복한다', (tester) async {
    const channel = MethodChannel('shiftmate/shift_alarm');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls = <MethodCall>[];
    final alarm_id = shift_alarm_test_id;
    final at = DateTime.utc(2026, 11, 24, 12, 34, 56, 123);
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
      await bridge.schedule(alarm_id, at, '출근 알람');
      expect(calls.last.arguments, {
        'id': alarm_id,
        'at': at.millisecondsSinceEpoch,
        'title': '출근 알람',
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

  testWidgets('알람만 끄고 저장하면 상세와 근무 시간을 생략한다', (tester) async {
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

  testWidgets('작은 화면과 가로에서 큰 글자의 상태와 예약을 표시한다', (tester) async {
    final h = _Harness();
    await h.start();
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
          home: const ShiftAlarmPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('예약 완료'), findsOneWidget);
    expect(find.text('3개'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.binding.setSurfaceSize(const Size(667, 375));
    await tester.pumpAndSettle();
    expect(find.text('예약 완료'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('폼 미리보기와 지원되지 않은 토글', (tester) async {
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
    Widget app(ShiftAlarmState state) => CupertinoApp(
      theme: AppTheme.lightTheme,
      home: ShiftTypeFormModal(
        shiftType: shift,
        existingTypes: [shift],
        alarm_state: state,
      ),
    );
    await tester.pumpWidget(
      app(const ShiftAlarmState(supported: true, server_ready: true)),
    );
    await tester.ensureVisible(find.text('08:00 / 08:05 / 08:10'));
    expect(find.text('08:00 / 08:05 / 08:10'), findsOneWidget);
    await tester.pumpWidget(app(const ShiftAlarmState(supported: false)));
    final toggle = tester.widget<CupertinoSwitch>(
      find.byKey(const Key('shift_alarm_enabled')),
    );
    expect(toggle.onChanged, isNull);
    expect(tester.takeException(), isNull);
  });
}

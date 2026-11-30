// ignore_for_file: non_constant_identifier_names

import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:uuid/uuid.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../calendar/data/services/work_shift_service.dart';
import '../data/shift_alarm_journal.dart';
import '../data/shift_alarm_platform.dart';
import '../domain/shift_alarm_schedule.dart';

// ignore: constant_identifier_names
const _configured_secondary = String.fromEnvironment(
  'SHIFT_ALARM_SECONDARY_ACTION',
  defaultValue: 'direct',
);

final shiftAlarmProvider =
    StateNotifierProvider<ShiftAlarmCoordinator, ShiftAlarmState>((ref) {
      final service = WorkShiftService(ref.watch(dioProvider));
      return ShiftAlarmCoordinator(
        platform: const IosShiftAlarmPlatform(),
        environment: ApiConstants.base_url,
        enabled: const bool.fromEnvironment(
          'SHIFT_ALARMS_ENABLED',
          defaultValue: true,
        ),
        secondary: _configured_secondary == 'off' ? 'off' : 'direct',
        load: service.getWorkShiftsForAlarms,
        device_timezone: () async =>
            (await FlutterTimezone.getLocalTimezone()).identifier,
      );
    });

typedef ShiftAlarmLoader =
    Future<List<ShiftAlarmWork>> Function({
      required DateTime start_date,
      required DateTime end_date,
      CancelToken? cancel_token,
    });

enum ShiftAlarmStatus {
  checking,
  unsupported,
  disabled,
  needsCheck,
  permission,
  empty,
  partial,
  verified,
}

enum ShiftAlarmReadError implements Exception {
  unsupported,
  disabled,
  permission,
  unavailable,
}

class ShiftAlarmState {
  const ShiftAlarmState({
    this.supported,
    this.server_ready = false,
    this.authorization = ShiftAlarmAuthorization.unknown,
    this.status = ShiftAlarmStatus.checking,
    this.busy = false,
    this.checked_at,
    this.window_end,
    this.first_missing_at,
    this.reservations = const [],
    this.limit_reached = false,
    this.unresolved_time = false,
  });

  final bool? supported;
  final bool server_ready;
  final ShiftAlarmAuthorization authorization;
  final ShiftAlarmStatus status;
  final bool busy;
  final DateTime? checked_at;
  final DateTime? window_end;
  final DateTime? first_missing_at;
  final List<ShiftAlarmTarget> reservations;
  final bool limit_reached;
  final bool unresolved_time;

  bool get can_edit => supported == true && server_ready;

  ShiftAlarmState copyWith({
    bool? supported,
    bool? server_ready,
    ShiftAlarmAuthorization? authorization,
    ShiftAlarmStatus? status,
    bool? busy,
  }) => ShiftAlarmState(
    supported: supported ?? this.supported,
    server_ready: server_ready ?? this.server_ready,
    authorization: authorization ?? this.authorization,
    status: status ?? this.status,
    busy: busy ?? this.busy,
    checked_at: checked_at,
    window_end: window_end,
    first_missing_at: first_missing_at,
    reservations: reservations,
    limit_reached: limit_reached,
    unresolved_time: unresolved_time,
  );
}

class ShiftAlarmCoordinator extends StateNotifier<ShiftAlarmState> {
  ShiftAlarmCoordinator({
    required this.platform,
    required this.environment,
    this.enabled = true,
    this.secondary = 'direct',
    required this.load,
    required this.device_timezone,
    DateTime Function()? now,
  }) : now = now ?? DateTime.now,
       super(
         platform.is_ios
             ? const ShiftAlarmState()
             : const ShiftAlarmState(
                 supported: false,
                 status: ShiftAlarmStatus.unsupported,
               ),
       );

  final ShiftAlarmPlatform platform;
  final String environment;
  final bool enabled;
  final String secondary;
  final ShiftAlarmLoader load;
  final Future<String> Function() device_timezone;
  final DateTime Function() now;

  String? _scope;
  String? _timezone;
  int _revision = 0;
  bool _cleanup_pending = false;
  bool _sync_again = false;
  Future<void>? _sync;
  Future<void>? _initial_authorization;
  CancelToken? _loading;
  Future<void> _tail = Future.value();
  StreamSubscription<Object?>? _subscription;
  Timer? _refresh_timer;
  List<ShiftAlarmTarget> _expected = const [];
  ShiftAlarmJournal? _snapshot_journal;

  bool _current(int revision) => mounted && revision == _revision;

  Future<T> _serialize<T>(Future<T> Function() operation) {
    final task = _tail.then((_) => operation());
    _tail = task.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return task;
  }

  void setSession(String owner_id, String? timezone) {
    final scope = shiftAlarmScope(environment, owner_id);
    if (_scope == scope && _timezone == timezone) return;
    final account_changed = _scope != scope;
    _scope = scope;
    _timezone = timezone;
    _invalidateLoad();
    if (account_changed) _resetView();
    unawaited(sync());
  }

  // An ambiguous auth failure may be a network outage on cold start.
  void pauseSession() {
    if (_scope == null) return;
    _scope = null;
    _invalidateLoad();
    _resetView();
  }

  Future<void> endSession({String? deleted_owner}) {
    _scope = null;
    _invalidateLoad();
    _resetView();
    if (!platform.is_ios) return Future.value();
    _cleanup_pending = true;
    return _serialize(() async {
      try {
        if (await platform.isSupported()) {
          final journal = await _readJournal();
          if (deleted_owner != null) {
            journal.forgotten_scopes.add(
              shiftAlarmScope(environment, deleted_owner),
            );
          }
          await _cleanup(journal);
        }
      } catch (_) {
        _recordFailure('cleanup');
      }
    });
  }

  void onDataChanged() {
    if (_scope == null) return;
    _invalidateLoad();
    unawaited(sync());
  }

  void _invalidateLoad() {
    _revision++;
    _loading?.cancel();
  }

  void _resetView() {
    _expected = const [];
    _snapshot_journal = null;
    if (mounted) {
      state = platform.is_ios
          ? const ShiftAlarmState()
          : const ShiftAlarmState(
              supported: false,
              status: ShiftAlarmStatus.unsupported,
            );
    }
  }

  Future<void> sync() {
    if (!mounted || !platform.is_ios) return Future.value();
    _sync_again = true;
    final pending = _sync;
    if (pending != null) return pending;
    final task = _serialize(() async {
      try {
        while (mounted && _sync_again) {
          _sync_again = false;
          await _synchronize(_revision);
        }
      } finally {
        _sync = null;
      }
    });
    return _sync = task;
  }

  Future<void> _synchronize(int revision) async {
    final scope = _scope;
    CancelToken? token;
    var server_verified = false;
    if (scope != null) {
      state = state.copyWith(busy: true);
    }
    try {
      final supported = await platform.isSupported();
      if (!_current(revision)) return;
      if (!supported) {
        state = const ShiftAlarmState(
          supported: false,
          status: ShiftAlarmStatus.unsupported,
        );
        return;
      }

      _observePlatform();
      var authorization = ShiftAlarmAuthorization.unknown;
      if (scope != null) {
        state = state.copyWith(supported: true);
        authorization = await platform.authorization();
        if (!_current(revision)) return;
        state = state.copyWith(authorization: authorization);
      }
      final journal = await _readJournal();
      if (!_current(revision)) return;
      if (!enabled) {
        await _cleanup(journal);
        if (!_current(revision)) return;
        state = ShiftAlarmState(
          supported: true,
          authorization: authorization,
          status: ShiftAlarmStatus.disabled,
        );
        return;
      }
      if (_cleanup_pending ||
          journal.cleanup ||
          (scope != null && journal.scope != null && journal.scope != scope)) {
        await _cleanup(journal);
      }
      if (!_current(revision) || scope == null) return;

      if (authorization == ShiftAlarmAuthorization.authorized) {
        try {
          await platform.setScope(scope);
          if (!_current(revision)) return;
          await platform.deviceState(scope, retry: true);
        } catch (_) {
          _recordFailure('deviceActions');
        }
        if (!_current(revision)) return;
      }

      final location = await _location();
      if (!_current(revision)) return;
      final range = shiftAlarmRange(now(), location);
      token = _loading = CancelToken();
      final work = await load(
        start_date: range.start,
        end_date: range.end,
        cancel_token: token,
      );
      if (!_current(revision)) return;
      server_verified = true;
      state = state.copyWith(server_ready: true);
      if (authorization != ShiftAlarmAuthorization.authorized) {
        _expected = const [];
        _snapshot_journal = null;
        state = ShiftAlarmState(
          supported: true,
          server_ready: true,
          authorization: authorization,
          status: authorization == ShiftAlarmAuthorization.unknown
              ? ShiftAlarmStatus.needsCheck
              : ShiftAlarmStatus.permission,
        );
        return;
      }

      final current = now();
      // A range fetched before a local date change cannot be used as a complete snapshot.
      if (shiftAlarmRange(current, location) != range) {
        _sync_again = true;
        return;
      }
      final plan = planShiftAlarms(
        scope: scope,
        work: work,
        now: current,
        location: location,
      );
      await platform.setScope(scope);
      if (!_current(revision)) return;
      final device = await platform.deviceState(scope);
      if (!_current(revision)) return;
      final actual = await _listed();
      if (!_current(revision)) return;
      journal.scope = scope;
      final expired_before = current
          .subtract(const Duration(days: 33))
          .millisecondsSinceEpoch;
      journal.entries.removeWhere((_, value) => value.at < expired_before);
      await _writeJournal(journal);
      if (!_current(revision)) return;

      final targets = [
        for (final target in plan.targets)
          if (!_wasRequestedAndElapsed(journal.entries[target.id], current))
            target,
      ];
      final limit = await _reconcile(
        revision,
        journal,
        actual,
        targets.where((target) => !device.excludes(target)).toList(),
      );
      if (!_current(revision)) return;
      final latest = await platform.deviceState(scope, retry: true);
      if (!_current(revision)) return;
      final verified = await _listed();
      if (!_current(revision)) return;

      for (final target in targets) {
        final alarm = verified[target.id];
        final entry = journal.entries[target.id];
        if (alarm != null && _matches(alarm, target, entry)) {
          journal.entries[target.id] = entry!.withPhase(
            AlarmJournalPhase.confirmed,
          );
        }
      }
      await _writeJournal(journal);
      if (!_current(revision)) return;
      await platform.prune(
        scope,
        range.start,
        range.end,
        work.map((shift) => shift.id).toSet(),
      );
      if (!_current(revision)) return;
      _expected = targets;
      _snapshot_journal = journal;
      _publish(
        verified,
        latest,
        checked_at: now(),
        window_end: current.add(shift_alarm_window),
        unresolved_time: plan.unresolved > 0,
        limit_reached: limit,
      );
    } catch (error) {
      if (!_current(revision)) return;
      if (scope != null &&
          error is ApiException &&
          const {
            'ACCOUNT_DELETION_IN_PROGRESS',
            'PROFILE_SETUP_REQUIRED',
            'USER_NOT_FOUND',
          }.contains(error.code)) {
        pauseSession();
        _cleanup_pending = true;
        try {
          final journal = await _readJournal();
          if (error.code == 'ACCOUNT_DELETION_IN_PROGRESS' ||
              error.code == 'USER_NOT_FOUND') {
            journal.forgotten_scopes.add(scope);
          }
          await _cleanup(journal);
        } catch (_) {
          _recordFailure('cleanup');
        }
      } else {
        _recordFailure('sync');
        _snapshot_journal = null;
        state = state.copyWith(
          status: ShiftAlarmStatus.needsCheck,
          server_ready: server_verified,
        );
      }
    } finally {
      if (identical(_loading, token)) _loading = null;
      if (_current(revision)) state = state.copyWith(busy: false);
    }
  }

  Future<bool> _reconcile(
    int revision,
    ShiftAlarmJournal journal,
    Map<String, SystemShiftAlarm> actual,
    List<ShiftAlarmTarget> targets,
  ) async {
    final desired = {for (final target in targets) target.id: target};
    final retained = <String>{};
    final blocked = <String>{};
    final replacing = <String, AlarmJournalEntry>{};
    for (final alarm in actual.values) {
      if (!_current(revision)) return false;
      if (alarm.id == shift_alarm_test_id) {
        try {
          await platform.cancel(alarm.id);
        } on PlatformException {
          _recordFailure('cancel');
        }
        continue;
      }
      if (alarm.id.startsWith(shift_alarm_live_test_prefix)) continue;
      if (!alarm.scheduled || !alarm.at.isAfter(now())) {
        // The current alert is handled by the system. Keep its slot from being reused.
        blocked.add(alarm.id);
        continue;
      }
      final target = desired[alarm.id];
      final entry = journal.entries[alarm.id];
      if (target != null && _matches(alarm, target, entry)) {
        retained.add(alarm.id);
        journal.entries[alarm.id] = entry!.withPhase(
          AlarmJournalPhase.confirmed,
        );
        continue;
      }
      if (target != null &&
          entry != null &&
          entry.phase != AlarmJournalPhase.cancelling &&
          entry.signature.isNotEmpty &&
          alarm.at == target.at &&
          entry.at == target.at.millisecondsSinceEpoch) {
        replacing[alarm.id] = entry;
        continue;
      }
      journal.entries[alarm.id] = AlarmJournalEntry(
        alarm.at.millisecondsSinceEpoch,
        entry?.signature ?? '',
        AlarmJournalPhase.cancelling,
      );
      await _writeJournal(journal);
      if (!_current(revision)) return false;
      try {
        await platform.cancel(alarm.id);
        journal.entries.remove(alarm.id);
      } on PlatformException {
        blocked.add(alarm.id);
      }
    }
    await _writeJournal(journal);

    for (final target in targets) {
      if (!_current(revision)) return false;
      if (retained.contains(target.id) ||
          blocked.contains(target.id) ||
          !target.at.isAfter(now())) {
        continue;
      }
      final pending = AlarmJournalEntry(
        target.at.millisecondsSinceEpoch,
        _signature(target),
        AlarmJournalPhase.pending,
      );
      journal.entries[target.id] = pending;
      await _writeJournal(journal);
      if (!_current(revision)) return false;
      try {
        final previous = replacing[target.id];
        await platform.schedule(
          target,
          secondary: secondary,
          legacy_title: previous == null ? null : target.legacy_title,
        );
      } on PlatformException catch (error) {
        final previous = replacing[target.id];
        if (previous != null) {
          journal.entries[target.id] = previous;
          await _writeJournal(journal);
        }
        if (const {
          'maximum_limit_reached',
          'permission',
          'elapsed',
          'suppressed',
          'scope_changed',
        }.contains(error.code)) {
          if (previous == null) {
            journal.entries.remove(target.id);
            await _writeJournal(journal);
          }
          if (error.code == 'maximum_limit_reached') return true;
          if (error.code == 'permission') return false;
        } else {
          _recordFailure('schedule');
        }
      }
    }
    return false;
  }

  void _publish(
    Map<String, SystemShiftAlarm> listed,
    ShiftAlarmDeviceState device, {
    required DateTime checked_at,
    required DateTime window_end,
    required bool unresolved_time,
    required bool limit_reached,
  }) {
    final journal = _snapshot_journal!;
    final current = now();
    final reservations = <ShiftAlarmTarget>[];
    final expected_ids = <String>{};
    DateTime? first_missing;
    for (final target in _expected) {
      if (!target.at.isAfter(current) || device.excludes(target)) continue;
      expected_ids.add(target.id);
      final actual = listed[target.id];
      final entry = journal.entries[target.id];
      if (actual != null && _matches(actual, target, entry)) {
        reservations.add(target);
      } else {
        first_missing ??= target.at;
      }
    }
    final stale = listed.values.any(
      (alarm) =>
          alarm.id != shift_alarm_test_id &&
          !alarm.id.startsWith(shift_alarm_live_test_prefix) &&
          alarm.at.isAfter(current) &&
          !expected_ids.contains(alarm.id),
    );
    state = ShiftAlarmState(
      supported: true,
      server_ready: true,
      authorization: ShiftAlarmAuthorization.authorized,
      status: stale
          ? ShiftAlarmStatus.needsCheck
          : first_missing != null || unresolved_time
          ? ShiftAlarmStatus.partial
          : reservations.isEmpty
          ? ShiftAlarmStatus.empty
          : ShiftAlarmStatus.verified,
      checked_at: checked_at,
      window_end: window_end,
      first_missing_at: first_missing,
      reservations: List.unmodifiable(reservations),
      limit_reached: limit_reached && first_missing != null,
      unresolved_time: unresolved_time,
    );
  }

  void _observePlatform() {
    _subscription ??= platform.changes.listen((event) {
      if (!mounted) return;
      if (event == 'alarms' || event == 'alarm_action') {
        _refresh_timer?.cancel();
        _refresh_timer = Timer(const Duration(milliseconds: 180), () {
          unawaited(_serialize(_refreshActual));
        });
      } else if (event == 'timezone') {
        onDataChanged();
      } else if (event is String && event.startsWith('authorization:')) {
        final authorization = ShiftAlarmAuthorization.fromPlatform(
          event.substring('authorization:'.length),
        );
        if (authorization != state.authorization || _cleanup_pending) {
          unawaited(sync());
        }
      }
    }, onError: (Object _) => _recordFailure('observe'));
  }

  Future<void> _refreshActual() async {
    if (!mounted) return;
    final revision = _revision;
    final end = state.window_end;
    final scope = _scope;
    if (scope == null || _cleanup_pending) return;
    try {
      final device = await platform.deviceState(scope, retry: true);
      if (!_current(revision)) return;
      if (_snapshot_journal == null || end == null) return;
      final actual = await _listed();
      if (!_current(revision)) return;
      _publish(
        actual,
        device,
        checked_at: now(),
        window_end: end,
        unresolved_time: state.unresolved_time,
        limit_reached: state.limit_reached,
      );
    } catch (_) {
      if (_current(revision)) {
        state = state.copyWith(status: ShiftAlarmStatus.needsCheck);
      }
    }
  }

  Future<void>? get initial_authorization => _initial_authorization;

  /// 로그인과 예약 동기화에 앞서 시스템 권한을 한 번 확인한다.
  Future<void> requestInitialAuthorization() {
    if (!mounted || !enabled || !platform.is_ios) return Future.value();
    return _initial_authorization ??= _requestInitialAuthorization();
  }

  Future<void> _requestInitialAuthorization() async {
    try {
      if (!await platform.isSupported() || !mounted) return;
      var authorization = await platform.authorization();
      if (!mounted) return;
      if (authorization == ShiftAlarmAuthorization.notDetermined) {
        authorization = await platform.requestAuthorization();
      }
      if (!mounted) return;
      final changed = state.authorization != authorization;
      state = state.copyWith(supported: true, authorization: authorization);
      if (changed) onDataChanged();
    } catch (_) {
      _recordFailure('authorization');
    }
  }

  Future<bool> openSettings() async {
    try {
      return await platform.openSettings();
    } catch (_) {
      return false;
    }
  }

  /// 현재 계정의 기기 예약 목록을 읽는다. 서버 조회나 예약 갱신을 시작하지 않는다.
  Future<List<DateTime>> readUpcomingAlarms() async => [
    for (final entry in await readAlarmDetails())
      if (entry.phase == ShiftAlarmPhase.scheduled) entry.at,
  ];

  Future<List<ShiftAlarmDetail>> readAlarmDetails() async {
    final revision = _revision;
    final scope = _scope;
    if (!platform.is_ios || !await platform.isSupported()) {
      throw ShiftAlarmReadError.unsupported;
    }
    if (!enabled) throw ShiftAlarmReadError.disabled;
    if (scope == null || !_current(revision) || _cleanup_pending) {
      throw ShiftAlarmReadError.unavailable;
    }

    final authorization = await platform.authorization();
    if (authorization == ShiftAlarmAuthorization.unknown) {
      throw ShiftAlarmReadError.unavailable;
    }
    if (authorization != ShiftAlarmAuthorization.authorized) {
      throw ShiftAlarmReadError.permission;
    }

    final journal = await _readJournal();
    if (journal.cleanup || (journal.scope != null && journal.scope != scope)) {
      throw ShiftAlarmReadError.unavailable;
    }
    final actual = await _listed();
    final device = await platform.deviceState(scope);
    final current = now();
    if (!_current(revision) || _cleanup_pending) {
      throw ShiftAlarmReadError.unavailable;
    }
    final upcoming = actual.values.where(
      (alarm) =>
          alarm.id != shift_alarm_test_id &&
          !alarm.id.startsWith(shift_alarm_live_test_prefix) &&
          alarm.scheduled &&
          alarm.at.isAfter(current),
    );
    if (upcoming.any((alarm) {
      final entry = journal.entries[alarm.id];
      return journal.scope != scope ||
          entry == null ||
          entry.signature.isEmpty ||
          entry.at != alarm.at.millisecondsSinceEpoch;
    })) {
      throw ShiftAlarmReadError.unavailable;
    }
    final details = [
      for (final detail in device.details)
        if (detail.phase != ShiftAlarmPhase.scheduled) detail,
    ];
    final scheduled_details = {
      for (final detail in device.details)
        if (detail.phase == ShiftAlarmPhase.scheduled) detail.id: detail,
    };
    for (final alarm in upcoming) {
      final detail = scheduled_details[alarm.id];
      if (detail != null && detail.at == alarm.at) {
        details.add(detail);
      } else if (!details.any(
        (row) => row.id == alarm.id && row.at == alarm.at,
      )) {
        details.add((
          group: null,
          date: null,
          name: null,
          start: null,
          id: alarm.id,
          at: alarm.at,
          phase: ShiftAlarmPhase.scheduled,
          can_restore: false,
        ));
      }
    }
    return details..sort((left, right) => left.at.compareTo(right.at));
  }

  Future<void> applyAction(
    ShiftAlarmGroupKey group,
    ShiftAlarmAction action,
  ) async {
    final scope = _scope;
    final revision = _revision;
    if (!enabled || scope == null || _cleanup_pending) {
      throw ShiftAlarmReadError.unavailable;
    }
    await _serialize(() async {
      if (!_current(revision)) throw ShiftAlarmReadError.unavailable;
      await platform.action(scope, group, action);
      if (!_current(revision)) throw ShiftAlarmReadError.unavailable;
      await _refreshActual();
    });
    if (action == ShiftAlarmAction.restore) {
      await sync();
      if (!_current(revision) ||
          (state.status != ShiftAlarmStatus.verified &&
              state.status != ShiftAlarmStatus.empty)) {
        throw ShiftAlarmReadError.unavailable;
      }
    }
  }

  Future<void> scheduleTestAlarm(String name, int color) {
    final scope = _scope;
    final revision = _revision;
    if (!enabled || scope == null || _cleanup_pending) {
      return Future.error(ShiftAlarmReadError.unavailable);
    }
    return _serialize(() async {
      if (!_current(revision)) throw ShiftAlarmReadError.unavailable;
      if (!await platform.isSupported()) throw ShiftAlarmReadError.unsupported;
      if (await platform.authorization() !=
          ShiftAlarmAuthorization.authorized) {
        throw ShiftAlarmReadError.permission;
      }
      if (!_current(revision)) throw ShiftAlarmReadError.unavailable;
      await platform.testAlarm(scope, name, color, secondary);
    });
  }

  Future<void> _cleanup(ShiftAlarmJournal journal) async {
    journal.cleanup = true;
    await _writeJournal(journal);
    await platform.setScope(null);
    for (final forgotten in journal.forgotten_scopes) {
      await platform.setScope(null, forget: forgotten);
    }
    final alarms = await _listed();
    for (final alarm in alarms.values) {
      if (alarm.id == shift_alarm_test_id ||
          alarm.id.startsWith(shift_alarm_live_test_prefix) ||
          alarm.at.isAfter(now())) {
        try {
          await platform.cancel(alarm.id);
        } on PlatformException {
          _recordFailure('cancel');
        }
      }
    }
    final remaining = await _listed();
    if (remaining.values.any(
      (alarm) =>
          alarm.id == shift_alarm_test_id ||
          alarm.id.startsWith(shift_alarm_live_test_prefix) ||
          alarm.at.isAfter(now()),
    )) {
      throw const FormatException('계정 알람 정리 미확인');
    }
    journal
      ..cleanup = false
      ..scope = null
      ..forgotten_scopes.clear()
      ..entries.clear();
    await _writeJournal(journal);
    _cleanup_pending = false;
  }

  Future<tz.Location> _location() async {
    try {
      return tz.getLocation(_timezone ?? '');
    } on tz.LocationNotFoundException {
      return tz.getLocation(await device_timezone());
    }
  }

  Future<Map<String, SystemShiftAlarm>> _listed() async => {
    for (final alarm in await platform.alarms())
      if (alarm.id.startsWith(shift_alarm_id_prefix) ||
          alarm.id == shift_alarm_test_id ||
          alarm.id.startsWith(shift_alarm_live_test_prefix))
        alarm.id: alarm,
  };

  Future<ShiftAlarmJournal> _readJournal() async =>
      ShiftAlarmJournal.decode(await platform.readJournal());

  Future<void> _writeJournal(ShiftAlarmJournal journal) =>
      platform.writeJournal(journal.encode());

  bool _matches(
    SystemShiftAlarm actual,
    ShiftAlarmTarget target,
    AlarmJournalEntry? entry,
  ) =>
      actual.scheduled &&
      actual.at.millisecondsSinceEpoch == target.at.millisecondsSinceEpoch &&
      entry != null &&
      entry.phase != AlarmJournalPhase.cancelling &&
      entry.at == target.at.millisecondsSinceEpoch &&
      entry.signature == _signature(target);

  String _signature(ShiftAlarmTarget target) => const Uuid().v5(
    Namespace.url.value,
    [
      target.title,
      target.color ?? AppTheme.primary_color.toARGB32(),
      target.group.revision,
      target.index + 1 < target.group.slots.length ? secondary : 'off',
    ].join('\n'),
  );

  bool _wasRequestedAndElapsed(AlarmJournalEntry? entry, DateTime current) =>
      entry != null &&
      entry.phase != AlarmJournalPhase.cancelling &&
      entry.at <= current.millisecondsSinceEpoch;

  void _recordFailure(String action) {
    debugPrint('출근 알람 작업 실패 ($action)');
  }

  @override
  void dispose() {
    _invalidateLoad();
    _refresh_timer?.cancel();
    unawaited(_subscription?.cancel());
    super.dispose();
  }
}

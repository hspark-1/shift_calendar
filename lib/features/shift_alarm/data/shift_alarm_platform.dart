// ignore_for_file: constant_identifier_names, non_constant_identifier_names

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';
import '../domain/shift_alarm_schedule.dart';

enum ShiftAlarmAuthorization {
  unknown,
  notDetermined,
  denied,
  authorized;

  static ShiftAlarmAuthorization fromPlatform(Object? value) => switch (value) {
    'authorized' => authorized,
    'denied' => denied,
    'not_determined' => notDetermined,
    _ => unknown,
  };
}

typedef SystemShiftAlarm = ({String id, DateTime at, bool scheduled});
typedef ShiftAlarmGroupKey = ({String work_id, String revision});

enum ShiftAlarmPhase { scheduled, stopped, cancelled, excluded, needsCheck }

typedef ShiftAlarmDetail = ({
  ShiftAlarmGroupKey? group,
  String? date,
  String? name,
  String? start,
  String id,
  DateTime at,
  ShiftAlarmPhase phase,
  bool can_restore,
});

class ShiftAlarmDeviceState {
  const ShiftAlarmDeviceState({
    this.details = const [],
    this.excluded = const {},
  });

  final List<ShiftAlarmDetail> details;
  final Map<ShiftAlarmGroupKey, int> excluded;

  bool excludes(ShiftAlarmTarget target) {
    final after =
        excluded[(
          work_id: target.group.work_id,
          revision: target.group.revision,
        )];
    return after != null && target.index > after;
  }

  static ShiftAlarmGroupKey _group(Object? value) {
    if (value case {
      'work_id': final String work_id,
      'revision': final String revision,
    }) {
      return (work_id: work_id, revision: revision);
    }
    throw const FormatException('알람 근무 식별 정보 오류');
  }

  static MapEntry<ShiftAlarmGroupKey, int> _exclusion(Object? value) {
    if (value case {'after': final int after}) {
      return MapEntry(_group(value), after);
    }
    throw const FormatException('알람 취소 상태 오류');
  }

  factory ShiftAlarmDeviceState.fromPlatform(Map<Object?, Object?>? result) {
    if (result case {
      'details': final List details,
      'excluded': final List excluded,
    }) {
      return ShiftAlarmDeviceState(
        details: [
          for (final row in details)
            if (row case {
              'id': final String id,
              'at': final int at,
              'phase': final String phase,
              'date': final String date,
              'name': final String name,
              'start': final String start,
              'can_restore': final bool can_restore,
            })
              (
                group: _group(row),
                date: date,
                name: name,
                start: start,
                id: id,
                at: DateTime.fromMillisecondsSinceEpoch(at, isUtc: true),
                phase: ShiftAlarmPhase.values.byName(phase),
                can_restore: can_restore,
              )
            else
              throw const FormatException('알람 기록 오류'),
        ],
        excluded: Map.fromEntries(excluded.map(_exclusion)),
      );
    }
    throw const FormatException('알람 기록 응답 없음');
  }
}

enum ShiftAlarmAction { cancel, retry, restore }

abstract interface class ShiftAlarmPlatform {
  bool get is_ios;
  Stream<Object?> get changes;
  Future<bool> isSupported();
  Future<ShiftAlarmAuthorization> authorization();
  Future<ShiftAlarmAuthorization> requestAuthorization();
  Future<List<SystemShiftAlarm>> alarms();
  Future<void> schedule(
    ShiftAlarmTarget target, {
    required String secondary,
    String? legacy_title,
  });
  Future<void> cancel(String id);
  Future<void> setScope(String? scope, {String? forget});
  Future<ShiftAlarmDeviceState> deviceState(String scope, {bool retry = false});
  Future<void> prune(
    String scope,
    DateTime start,
    DateTime end,
    Set<String> work_ids,
  );
  Future<void> action(
    String scope,
    ShiftAlarmGroupKey group,
    ShiftAlarmAction action,
  );
  Future<void> testAlarm(
    String scope,
    String name,
    int color,
    String secondary,
  );
  Future<bool> openSettings();
  Future<String?> readJournal();
  Future<void> writeJournal(String payload);
}

class IosShiftAlarmPlatform implements ShiftAlarmPlatform {
  const IosShiftAlarmPlatform();

  static const _methods = MethodChannel('shiftmate/shift_alarm');
  static const _events = EventChannel('shiftmate/shift_alarm_events');

  @override
  bool get is_ios => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  @override
  Stream<Object?> get changes => _events.receiveBroadcastStream();

  @override
  Future<bool> isSupported() async =>
      is_ios && await _methods.invokeMethod<bool>('isSupported') == true;

  @override
  Future<ShiftAlarmAuthorization> authorization() async =>
      ShiftAlarmAuthorization.fromPlatform(
        await _methods.invokeMethod<String>('authorization'),
      );

  @override
  Future<ShiftAlarmAuthorization> requestAuthorization() async =>
      ShiftAlarmAuthorization.fromPlatform(
        await _methods.invokeMethod<String>('requestAuthorization'),
      );

  @override
  Future<List<SystemShiftAlarm>> alarms() async {
    final result = await _methods.invokeListMethod<Object?>('list');
    if (result == null) throw const FormatException('시스템 알람 목록 응답 없음');
    return [
      for (final entry in result)
        if (entry case {
          'id': final String id,
          'at': final int at,
          'scheduled': final bool scheduled,
        })
          (
            id: id,
            at: DateTime.fromMillisecondsSinceEpoch(at, isUtc: true),
            scheduled: scheduled,
          )
        else
          throw const FormatException('시스템 알람 형식 오류'),
    ];
  }

  @override
  Future<void> schedule(
    ShiftAlarmTarget target, {
    required String secondary,
    String? legacy_title,
  }) => _methods.invokeMethod<void>('schedule', {
    'id': target.id,
    'at': target.at.millisecondsSinceEpoch,
    'title': target.title,
    'group': target.group.toPlatform(),
    'index': target.index,
    'color': target.color ?? AppTheme.primary_color.toARGB32(),
    'secondary': secondary,
    'legacy_title': legacy_title,
  });

  @override
  Future<void> cancel(String id) =>
      _methods.invokeMethod<void>('cancel', {'id': id});

  @override
  Future<void> setScope(String? scope, {String? forget}) => _methods
      .invokeMethod<void>('setScope', {'scope': scope, 'forget': forget});

  @override
  Future<ShiftAlarmDeviceState> deviceState(
    String scope, {
    bool retry = false,
  }) async => ShiftAlarmDeviceState.fromPlatform(
    await _methods.invokeMapMethod<Object?, Object?>('deviceState', {
      'scope': scope,
      'retry': retry,
    }),
  );

  @override
  Future<void> prune(
    String scope,
    DateTime start,
    DateTime end,
    Set<String> work_ids,
  ) => _methods.invokeMethod<void>('prune', {
    'scope': scope,
    'start': start.toIso8601String().split('T').first,
    'end': end.toIso8601String().split('T').first,
    'work_ids': work_ids.toList(),
  });

  @override
  Future<void> action(
    String scope,
    ShiftAlarmGroupKey group,
    ShiftAlarmAction action,
  ) => _methods.invokeMethod<void>('alarmAction', {
    'scope': scope,
    'work_id': group.work_id,
    'revision': group.revision,
    'action': action.name,
  });

  @override
  Future<void> testAlarm(
    String scope,
    String name,
    int color,
    String secondary,
  ) => _methods.invokeMethod<void>('testAlarm', {
    'scope': scope,
    'name': name,
    'color': color,
    'secondary': secondary,
  });

  @override
  Future<bool> openSettings() async =>
      is_ios && await _methods.invokeMethod<bool>('openSettings') == true;

  @override
  Future<String?> readJournal() => _methods.invokeMethod<String>('readJournal');

  @override
  Future<void> writeJournal(String payload) =>
      _methods.invokeMethod<void>('writeJournal', payload);
}

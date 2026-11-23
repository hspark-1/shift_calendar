// ignore_for_file: non_constant_identifier_names

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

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

abstract interface class ShiftAlarmPlatform {
  bool get is_ios;
  Stream<Object?> get changes;
  Future<bool> isSupported();
  Future<ShiftAlarmAuthorization> authorization();
  Future<ShiftAlarmAuthorization> requestAuthorization();
  Future<List<SystemShiftAlarm>> alarms();
  Future<void> schedule(String id, DateTime at, String title);
  Future<void> cancel(String id);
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
  Future<void> schedule(String id, DateTime at, String title) =>
      _methods.invokeMethod<void>('schedule', {
        'id': id,
        'at': at.millisecondsSinceEpoch,
        'title': title,
      });

  @override
  Future<void> cancel(String id) =>
      _methods.invokeMethod<void>('cancel', {'id': id});

  @override
  Future<bool> openSettings() async =>
      is_ios && await _methods.invokeMethod<bool>('openSettings') == true;

  @override
  Future<String?> readJournal() => _methods.invokeMethod<String>('readJournal');

  @override
  Future<void> writeJournal(String payload) =>
      _methods.invokeMethod<void>('writeJournal', payload);
}

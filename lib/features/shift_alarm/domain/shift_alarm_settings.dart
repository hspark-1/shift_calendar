// ignore_for_file: constant_identifier_names, non_constant_identifier_names

import 'package:flutter/foundation.dart';

@immutable
class ShiftAlarmSettings {
  const ShiftAlarmSettings({
    this.enabled = false,
    this.minutes_before = 30,
    this.repeat_interval_minutes = 5,
    this.repeat_count = 1,
  });

  static const max_minutes = 1440;
  static const max_repeats = 5;
  static const enabled_key = 'alarm_enabled';
  static const before_key = 'alarm_minutes_before';
  static const interval_key = 'alarm_repeat_interval_minutes';
  static const count_key = 'alarm_repeat_count';

  final bool enabled;
  final int minutes_before;
  final int repeat_interval_minutes;
  final int repeat_count;

  bool get is_valid =>
      minutes_before >= 1 &&
      minutes_before <= max_minutes &&
      repeat_interval_minutes >= 1 &&
      repeat_interval_minutes <= max_minutes &&
      repeat_count >= 1 &&
      repeat_count <= max_repeats &&
      (repeat_count - 1) * repeat_interval_minutes < minutes_before;

  Iterable<Duration> get offsets => List.generate(
    repeat_count,
    (index) =>
        Duration(minutes: index * repeat_interval_minutes - minutes_before),
  );

  static ShiftAlarmSettings? readOptional(Map<String, dynamic> json) {
    if (![
      enabled_key,
      before_key,
      interval_key,
      count_key,
    ].any(json.containsKey)) {
      return null;
    }
    try {
      return ShiftAlarmSettings.fromJson(json);
    } on FormatException {
      // Optional settings do not prevent the existing shift type from loading.
      return null;
    }
  }

  factory ShiftAlarmSettings.fromJson(Map<String, dynamic> json) {
    final enabled = json[enabled_key];
    final before = json[before_key];
    final interval = json[interval_key];
    final count = json[count_key];
    if (enabled is! bool ||
        before is! int ||
        interval is! int ||
        count is! int) {
      throw const FormatException('알람 설정 응답을 읽을 수 없습니다.');
    }
    final settings = ShiftAlarmSettings(
      enabled: enabled,
      minutes_before: before,
      repeat_interval_minutes: interval,
      repeat_count: count,
    );
    if (!settings.is_valid) {
      throw const FormatException('알람 설정 범위가 올바르지 않습니다.');
    }
    return settings;
  }

  ShiftAlarmSettings copyWith({
    bool? enabled,
    int? minutes_before,
    int? repeat_interval_minutes,
    int? repeat_count,
  }) => ShiftAlarmSettings(
    enabled: enabled ?? this.enabled,
    minutes_before: minutes_before ?? this.minutes_before,
    repeat_interval_minutes:
        repeat_interval_minutes ?? this.repeat_interval_minutes,
    repeat_count: repeat_count ?? this.repeat_count,
  );

  Map<String, Object> toJson() => {
    enabled_key: enabled,
    before_key: minutes_before,
    interval_key: repeat_interval_minutes,
    count_key: repeat_count,
  };

  Map<String, Object> changesFrom(ShiftAlarmSettings previous) {
    final old = previous.toJson();
    return toJson()..removeWhere((key, value) => old[key] == value);
  }
}

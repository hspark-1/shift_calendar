// ignore_for_file: constant_identifier_names, non_constant_identifier_names

import 'dart:convert';

import 'package:timezone/timezone.dart' as tz;
import 'package:uuid/uuid.dart';

import '../../../core/utils/color_parser.dart';
import 'shift_alarm_settings.dart';

const shift_alarm_window = Duration(days: 30);
const _alarm_namespace = '9d90c201-61c9-4ecc-bfed-c58751bef9e6';
const shift_alarm_id_prefix = '534d4101-';
const shift_alarm_test_id = '534d5401-df03-4fd4-94bd-acde6fde8140';
const shift_alarm_live_test_prefix = '534d5402-';

String shiftAlarmScope(String environment, String owner_id) =>
    jsonEncode([environment, owner_id]);

String shiftAlarmId(String scope, String work_shift_id, int repeat_index) {
  final uuid = const Uuid().v5(
    _alarm_namespace,
    jsonEncode([scope, work_shift_id, repeat_index]),
  );
  return '$shift_alarm_id_prefix${uuid.substring(9)}';
}

class ShiftAlarmWork {
  const ShiftAlarmWork({
    required this.id,
    required this.date,
    required this.shift_type_id,
    required this.name,
    required this.start,
    required this.settings,
    this.color,
  });

  final String id;
  final DateTime date;
  final String shift_type_id;
  final String name;
  final Duration? start;
  final ShiftAlarmSettings settings;
  final int? color;

  factory ShiftAlarmWork.fromJson(Map<String, dynamic> json) {
    final id = json['work_shift_id'];
    final raw_date = json['work_date'];
    final type = json['shift_type_id'];
    final name = json['shift_type_name'];
    final raw_start = json['start_time'];
    final settings = json['alarm_settings'];
    if (id is! String ||
        id.isEmpty ||
        type is! String ||
        type.isEmpty ||
        name is! String ||
        name.trim().isEmpty ||
        raw_date is! String ||
        !json.containsKey('start_time') ||
        (raw_start != null && raw_start is! String) ||
        settings is! Map<String, dynamic>) {
      throw const FormatException('근무표의 알람 정보를 읽을 수 없습니다.');
    }
    final date = DateTime.tryParse('${raw_date}T00:00:00Z');
    if (date == null || date.toIso8601String().split('T').first != raw_date) {
      throw const FormatException('근무일을 읽을 수 없습니다.');
    }
    return ShiftAlarmWork(
      id: id,
      date: date,
      shift_type_id: type,
      name: name,
      start: raw_start == null ? null : _parseStart(raw_start as String),
      settings: ShiftAlarmSettings.fromJson(settings),
      color: _alarmColor(json['shift_type_color']),
    );
  }

  static Duration _parseStart(String time) {
    if (!RegExp(r'^(?:[01]\d|2[0-3]):[0-5]\d:[0-5]\d$').hasMatch(time)) {
      throw const FormatException('근무 시작 시각을 읽을 수 없습니다.');
    }
    final parts = time.split(':').map(int.parse).toList();
    return Duration(hours: parts[0], minutes: parts[1], seconds: parts[2]);
  }
}

int? _alarmColor(Object? value) {
  final color = parseApiColorValue(value);
  if (color == null || color < -0x80000000 || color > 0xFFFFFFFF) return null;
  return color & 0xFFFFFFFF;
}

class ShiftAlarmGroup {
  const ShiftAlarmGroup({
    required this.scope,
    required this.work_id,
    required this.date,
    required this.name,
    required this.start,
    required this.starts_at,
    required this.revision,
    required this.slots,
  });

  final String scope;
  final String work_id;
  final String date;
  final String name;
  final String start;
  final DateTime starts_at;
  final String revision;
  final List<({String id, int at})> slots;

  Map<String, Object> toPlatform() => {
    'scope': scope,
    'work_id': work_id,
    'date': date,
    'name': name,
    'start': start,
    'starts_at': starts_at.millisecondsSinceEpoch,
    'revision': revision,
    'slots': [
      for (final slot in slots) {'id': slot.id, 'at': slot.at},
    ],
  };
}

class ShiftAlarmTarget {
  const ShiftAlarmTarget({
    required this.shift_type_id,
    required this.group,
    required this.index,
    this.color,
  });

  final String shift_type_id;
  final ShiftAlarmGroup group;
  final int index;
  final int? color;

  String get id => group.slots[index].id;
  DateTime get at =>
      DateTime.fromMillisecondsSinceEpoch(group.slots[index].at, isUtc: true);
  String get name => group.name;
  String get work_start => group.start;
  String get title => '$name 근무 · $work_start 출근';
  String get legacy_title => '$name 근무 출근 알람 · $work_start 출근';
}

({DateTime start, DateTime end}) shiftAlarmRange(
  DateTime now,
  tz.Location location,
) {
  DateTime calendarDate(DateTime instant) {
    final local = tz.TZDateTime.from(instant, location);
    return DateTime.utc(local.year, local.month, local.day);
  }

  return (
    start: calendarDate(now),
    end: calendarDate(
      now
          .add(shift_alarm_window)
          .add(const Duration(minutes: ShiftAlarmSettings.max_minutes)),
    ),
  );
}

// Work dates are calendar dates in the owner's IANA zone. Resolve both
// offsets around a transition and choose the earliest valid occurrence.
DateTime? _resolveWallClock(DateTime wall_clock, tz.Location location) {
  final offsets = {
    for (final days in [-2, 0, 2])
      location
          .timeZone(wall_clock.add(Duration(days: days)).millisecondsSinceEpoch)
          .offset,
  };
  final instants = [for (final offset in offsets) wall_clock.subtract(offset)]
    ..sort();
  for (final instant in instants) {
    final local = tz.TZDateTime.from(instant, location);
    if (DateTime.utc(
          local.year,
          local.month,
          local.day,
          local.hour,
          local.minute,
          local.second,
        ) ==
        wall_clock) {
      return instant;
    }
  }
  return null;
}

({List<ShiftAlarmTarget> targets, int unresolved}) planShiftAlarms({
  required String scope,
  required Iterable<ShiftAlarmWork> work,
  required DateTime now,
  required tz.Location location,
}) {
  final end = now.add(shift_alarm_window);
  final targets = <ShiftAlarmTarget>[];
  var unresolved = 0;
  for (final shift in work) {
    final start = shift.start;
    if (!shift.settings.enabled || start == null) continue;

    final wall_clock = shift.date.add(start);
    final work_start = _resolveWallClock(wall_clock, location);
    if (work_start == null) {
      unresolved++;
      continue;
    }
    final times = [
      for (final offset in shift.settings.offsets)
        work_start.add(offset).millisecondsSinceEpoch,
    ];
    final group = ShiftAlarmGroup(
      scope: scope,
      work_id: shift.id,
      date: shift.date.toIso8601String().split('T').first,
      name: shift.name,
      start: alarmClockText(wall_clock),
      starts_at: work_start,
      revision: const Uuid().v5(
        Namespace.url.value,
        jsonEncode([
          shift.shift_type_id,
          work_start.millisecondsSinceEpoch,
          times,
        ]),
      ),
      slots: [
        for (final (index, at) in times.indexed)
          (id: shiftAlarmId(scope, shift.id, index), at: at),
      ],
    );
    for (final (index, at) in times.indexed) {
      if (at > now.millisecondsSinceEpoch && at <= end.millisecondsSinceEpoch) {
        targets.add(
          ShiftAlarmTarget(
            shift_type_id: shift.shift_type_id,
            group: group,
            index: index,
            color: shift.color,
          ),
        );
      }
    }
  }
  targets.sort((left, right) {
    final order = left.at.compareTo(right.at);
    return order == 0 ? left.id.compareTo(right.id) : order;
  });
  return (targets: targets, unresolved: unresolved);
}

String alarmClockText(DateTime date) =>
    '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

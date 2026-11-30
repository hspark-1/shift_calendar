// ignore_for_file: constant_identifier_names, non_constant_identifier_names

import 'dart:math' as math;

import 'package:table_calendar/table_calendar.dart';

abstract final class CalendarLayoutPolicy {
  static const double short_screen_height = 750;
  static final first_calendar_day = DateTime.utc(2000, 1, 1);

  static CalendarFormat visibleFormat({
    required double screen_height,
    required CalendarFormat preferred_format,
    bool is_month_overview = false,
  }) {
    if (screen_height < short_screen_height) return CalendarFormat.threeWeeks;
    return is_month_overview ? CalendarFormat.month : preferred_format;
  }

  static double rowHeight({
    required double screen_height,
    required CalendarCellLayoutMode layout_mode,
  }) {
    if (layout_mode == CalendarCellLayoutMode.compact) {
      return 48;
    }
    return screen_height < short_screen_height ? 52 : 56;
  }

  static int monthWeekCount(DateTime month) {
    final first_weekday = DateTime(month.year, month.month, 1).weekday % 7;
    final day_count = DateTime(month.year, month.month + 1, 0).day;
    return ((first_weekday + day_count) / 7).ceil();
  }

  static int weekCount(CalendarFormat format, DateTime month) =>
      switch (format) {
        CalendarFormat.month => monthWeekCount(month),
        CalendarFormat.threeWeeks => 3,
        CalendarFormat.twoWeeks => 2,
        CalendarFormat.week => 1,
      };

  /// 표시 중인 페이지의 첫 일요일을 TableCalendar의 페이지 기준으로 계산한다.
  static DateTime pageStart(DateTime focused_day, CalendarFormat format) {
    final base_day = format == CalendarFormat.month
        ? DateTime.utc(focused_day.year, focused_day.month)
        : normalizeDate(focused_day);
    final week_start = base_day.subtract(Duration(days: base_day.weekday % 7));
    if (format == CalendarFormat.month) return week_start;

    final first_week = first_calendar_day.subtract(
      Duration(days: first_calendar_day.weekday % 7),
    );
    final week_index = week_start.difference(first_week).inDays ~/ 7;
    final week_on_page = week_index % weekCount(format, focused_day);
    return week_start.subtract(Duration(days: week_on_page * 7));
  }

  static bool pageContainsDate({
    required DateTime focused_day,
    required CalendarFormat format,
    required DateTime date,
  }) {
    final start = pageStart(focused_day, format);
    final end = start.add(Duration(days: weekCount(format, focused_day) * 7));
    final day = normalizeDate(date);
    return !day.isBefore(start) && day.isBefore(end);
  }

  static double overviewRowHeight({
    required DateTime month,
    required double available_height,
    required double weekday_height,
    required double text_height,
    CalendarFormat calendar_format = CalendarFormat.month,
  }) {
    final minimum_height = math.max(80.0, text_height * 3 + 32);
    final week_count = weekCount(calendar_format, month);
    return math.max(
      minimum_height,
      (available_height - weekday_height - 8) / week_count,
    );
  }
}

enum CalendarCellLayoutMode { compact, detailed }

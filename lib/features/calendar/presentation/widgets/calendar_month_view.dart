// ignore_for_file: non_constant_identifier_names

import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../../../core/theme/app_theme.dart';
import '../models/calendar_day_presentation.dart';
import '../models/calendar_layout_policy.dart';

class CalendarMonthHeader extends StatelessWidget {
  const CalendarMonthHeader({
    super.key,
    required this.focused_day,
    required this.can_go_to_previous_month,
    required this.can_go_to_next_month,
    required this.onPreviousMonth,
    required this.onNextMonth,
    required this.onSelectYearMonth,
    required this.trailing,
    this.onToday,
    this.today_key,
  });

  final DateTime focused_day;
  final bool can_go_to_previous_month;
  final bool can_go_to_next_month;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;
  final VoidCallback onSelectYearMonth;
  final Widget trailing;
  final VoidCallback? onToday;
  final Key? today_key;

  @override
  Widget build(BuildContext context) {
    final year_month = DateFormat('yyyy.MM', 'ko_KR').format(focused_day);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wrap_actions =
              constraints.maxWidth < 280 ||
              MediaQuery.textScalerOf(context).scale(16) > 20;
          final actions = Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (onToday != null)
                CupertinoButton(
                  key: today_key ?? const ValueKey('calendar-today-button'),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: AppTheme.button_min_size,
                  onPressed: onToday,
                  child: Text(
                    '오늘',
                    style: AppTheme.of(context).body_medium.copyWith(
                      color: AppTheme.of(context).primary_color,
                    ),
                  ),
                ),
              if (onToday != null) const SizedBox(width: AppTheme.spacing_sm),
              trailing,
            ],
          );
          final previous_button = CupertinoButton(
            padding: EdgeInsets.zero,
            minimumSize: AppTheme.button_min_size,
            onPressed: can_go_to_previous_month ? onPreviousMonth : null,
            child: const Icon(
              CupertinoIcons.chevron_left,
              size: 20,
              semanticLabel: '이전 달',
            ),
          );
          final next_button = CupertinoButton(
            padding: EdgeInsets.zero,
            minimumSize: AppTheme.button_min_size,
            onPressed: can_go_to_next_month ? onNextMonth : null,
            child: const Icon(
              CupertinoIcons.chevron_right,
              size: 20,
              semanticLabel: '다음 달',
            ),
          );
          final month_button = CupertinoButton(
            minimumSize: AppTheme.button_min_size,
            padding: EdgeInsets.zero,
            onPressed: onSelectYearMonth,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(year_month, style: AppTheme.of(context).heading_small),
                  const SizedBox(width: AppTheme.spacing_xs),
                  const Icon(CupertinoIcons.chevron_down, size: 12),
                ],
              ),
            ),
          );
          if (wrap_actions) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                month_button,
                Row(
                  children: [
                    previous_button,
                    const SizedBox(width: AppTheme.spacing_sm),
                    next_button,
                    const Spacer(),
                    actions,
                  ],
                ),
              ],
            );
          }
          return Row(
            children: [
              previous_button,
              Expanded(child: month_button),
              next_button,
              actions,
            ],
          );
        },
      ),
    );
  }
}

class CalendarMonthView<T> extends StatelessWidget {
  const CalendarMonthView({
    super.key,
    required this.calendar_key,
    this.calendar_state_key,
    required this.focused_day,
    required this.selected_day,
    required this.calendar_format,
    required this.row_height,
    required this.day_presentation_builder,
    required this.cell_layout,
    required this.onDaySelected,
    required this.onPageChanged,
    this.holiday_predicate,
    this.onFormatChanged,
    this.available_calendar_formats = const {
      CalendarFormat.month: '월',
      CalendarFormat.threeWeeks: '3주',
      CalendarFormat.twoWeeks: '2주',
      CalendarFormat.week: '주',
    },
    this.day_key_prefix,
    this.selection_key_prefix,
    this.days_of_week_height = 32,
    this.is_month_overview = false,
    this.show_detail_event_markers = true,
    this.focus_revision = 0,
  });

  final DateTime focused_day;
  final Key calendar_key;

  /// 개요/상세 배치가 달라져도 페이지 이동 컨트롤러의 수명을 유지한다.
  final GlobalKey? calendar_state_key;
  final DateTime? selected_day;
  final CalendarFormat calendar_format;
  final double row_height;
  final CalendarDayPresentationBuilder day_presentation_builder;
  final CalendarCellLayout cell_layout;
  final bool Function(DateTime day)? holiday_predicate;
  final void Function(DateTime selected_day, DateTime focused_day)
  onDaySelected;
  final void Function(DateTime focused_day) onPageChanged;
  final void Function(CalendarFormat format)? onFormatChanged;
  final Map<CalendarFormat, String> available_calendar_formats;
  final String? day_key_prefix;
  final String? selection_key_prefix;
  final double days_of_week_height;
  final bool is_month_overview;
  final bool show_detail_event_markers;
  final int focus_revision;

  static const _badgeHeight = 16.0;
  double get _dateSlotHeight => 28;
  double get _singleDotRowHeight => 8;
  double get _dotsOverviewTop => 10;
  double get _indicatorHeight => switch (cell_layout) {
    CalendarCellLayout.badge => _badgeHeight,
    CalendarCellLayout.comparison => _CalendarComparisonBadges.height,
    CalendarCellLayout.dots => 15,
    CalendarCellLayout.compact => _singleDotRowHeight,
  };
  double get _indicatorGap => switch (cell_layout) {
    CalendarCellLayout.badge || CalendarCellLayout.comparison => 2,
    CalendarCellLayout.compact || CalendarCellLayout.dots => 0,
  };
  double get _comparisonExtraHeight =>
      cell_layout == CalendarCellLayout.comparison
      ? _indicatorHeight - _badgeHeight
      : 0;
  double get _overviewEventAreaTop => cell_layout == CalendarCellLayout.dots
      ? _dotsOverviewTop + _dateSlotHeight + _indicatorHeight + 4
      : 58 + _comparisonExtraHeight;

  double _eventLaneHeight(BuildContext context) =>
      math.max(16.0, MediaQuery.textScalerOf(context).scale(10) * 1.1 + 4);

  @override
  Widget build(BuildContext context) {
    final weekday_style = AppTheme.of(context).body_small;
    final weekday_height =
        MediaQuery.textScalerOf(context).scale(weekday_style.fontSize!) *
        weekday_style.height!;
    final actual_weekday_height = weekday_height > days_of_week_height
        ? weekday_height
        : days_of_week_height;
    return _CalendarPageChangeBoundary(
      focused_day: focused_day,
      calendar_format: calendar_format,
      onPageChanged: onPageChanged,
      builder: (onUserPageChanged) {
        if (!is_month_overview) {
          return _buildCalendar(
            context,
            row_height + _comparisonExtraHeight,
            actual_weekday_height,
            onUserPageChanged,
          );
        }
        return _CalendarOverview(
          focused_day: focused_day,
          calendar_format: calendar_format,
          focus_revision: focus_revision,
          weekday_height: actual_weekday_height,
          minimum_row_height: cell_layout == CalendarCellLayout.comparison
              ? _overviewEventAreaTop + _eventLaneHeight(context)
              : 0,
          scroll_key: ValueKey('$calendar_key-overview-scroll'),
          builder: (height) => _buildCalendar(
            context,
            height,
            actual_weekday_height,
            onUserPageChanged,
          ),
        );
      },
    );
  }

  Widget _buildCalendar(
    BuildContext context,
    double actual_row_height,
    double weekday_height,
    ValueChanged<DateTime> onUserPageChanged,
  ) {
    final week_segments = <DateTime, List<CalendarEventSegment>>{};
    final day_presentations = <DateTime, CalendarDayPresentation>{};
    CalendarDayPresentation presentationFor(DateTime date) => day_presentations
        .putIfAbsent(date, () => day_presentation_builder(date));
    final today = DateTime.now();
    final calendar = TableCalendar<T>(
      key: calendar_key,
      firstDay: CalendarLayoutPolicy.first_calendar_day,
      lastDay: DateTime.utc(2050, 12, 31),
      focusedDay: focused_day,
      currentDay: today,
      calendarFormat: calendar_format,
      locale: 'ko_KR',
      headerVisible: false,
      daysOfWeekHeight: weekday_height,
      rowHeight: actual_row_height,
      formatAnimationDuration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 200),
      availableCalendarFormats: available_calendar_formats,
      availableGestures: AvailableGestures.horizontalSwipe,
      holidayPredicate: holiday_predicate,
      selectedDayPredicate: (day) => isSameDay(selected_day, day),
      onDaySelected: onDaySelected,
      onPageChanged: onUserPageChanged,
      onFormatChanged: onFormatChanged,
      daysOfWeekStyle: DaysOfWeekStyle(
        weekdayStyle: AppTheme.of(context).body_small.copyWith(
          color: AppTheme.of(context).on_surface_color,
          fontWeight: FontWeight.w600,
        ),
        weekendStyle: AppTheme.of(context).body_small.copyWith(
          color: AppTheme.of(context).accent_red_color,
          fontWeight: FontWeight.w600,
        ),
      ),
      calendarStyle: CalendarStyle(
        tableBorder: is_month_overview
            ? TableBorder(
                horizontalInside: BorderSide(
                  color: AppTheme.of(context).outline_variant_color,
                  width: 0.3,
                ),
              )
            : const TableBorder(),
        tablePadding: const EdgeInsets.only(bottom: AppTheme.spacing_sm),
        cellMargin: const EdgeInsets.all(2),
        markersAlignment: Alignment.bottomCenter,
        canMarkersOverflow: true,
        outsideDaysVisible: true,
        outsideTextStyle: TextStyle(
          color: AppTheme.of(context).on_surface_color.withValues(alpha: 0.25),
        ),
        defaultTextStyle: TextStyle(
          color: AppTheme.of(context).on_surface_color,
        ),
      ),
      calendarBuilders: CalendarBuilders<T>(
        daySemanticsLabelBuilder: (date) {
          final presentation = presentationFor(date);
          final comparison = presentation.indicator;
          if (comparison is! CalendarComparisonIndicator) return null;
          return '${DateFormat('M월 d일 EEEE', 'ko_KR').format(date)}'
              '${isSameDay(date, today) ? ', 오늘' : ''}'
              '${_comparisonLabel(comparison)}'
              '${is_month_overview && presentation.events.isNotEmpty ? ', ${presentation.events.map((event) => event.title).join(', ')}' : ''}';
        },
        markerBuilder: (context, date, _) {
          if (!is_month_overview) {
            return show_detail_event_markers
                ? _buildDetailEventMarker(
                    date,
                    presentationFor(date).events.length,
                  )
                : null;
          }
          final week_start = DateTime(
            date.year,
            date.month,
            date.day - date.weekday % 7,
          );
          final segments = week_segments.putIfAbsent(
            week_start,
            () => calendarEventSegmentsForWeek(week_start, presentationFor),
          );
          return _buildEventMarkers(context, date, actual_row_height, segments);
        },
        dowBuilder: (context, day) {
          final text_color = day.weekday == DateTime.sunday
              ? AppTheme.of(context).accent_red_color
              : day.weekday == DateTime.saturday
              ? AppTheme.of(context).primary_color
              : AppTheme.of(context).on_surface_variant_color;
          return Center(
            child: Text(
              DateFormat('E', 'ko_KR').format(day),
              style: AppTheme.of(context).body_small.copyWith(
                color: text_color,
                fontWeight: FontWeight.w600,
              ),
            ),
          );
        },
        holidayBuilder: holiday_predicate == null
            ? null
            : (context, date, focused_day) => _buildDayCell(
                context,
                date: date,
                presentation: presentationFor(date),
                is_outside:
                    date.year != focused_day.year ||
                    date.month != focused_day.month,
              ),
        defaultBuilder: (context, date, focused_day) => _buildDayCell(
          context,
          date: date,
          presentation: presentationFor(date),
        ),
        outsideBuilder: (context, date, focused_day) => _buildDayCell(
          context,
          date: date,
          presentation: presentationFor(date),
          is_outside: true,
        ),
        todayBuilder: (context, date, focused_day) => _buildDayCell(
          context,
          date: date,
          presentation: presentationFor(date),
          is_today: true,
        ),
        selectedBuilder: (context, date, focused_day) => _buildDayCell(
          context,
          date: date,
          presentation: presentationFor(date),
          is_today: isSameDay(date, today),
          is_selected: true,
          is_outside:
              date.year != focused_day.year || date.month != focused_day.month,
        ),
      ),
    );
    // AnimatedSize의 0초 전환은 자체 layout 중 listener를 호출하므로
    // 동작 줄이기에서 치수가 바뀌면 해당 subtree를 새 치수로 바로 구성한다.
    final rendered_calendar = MediaQuery.disableAnimationsOf(context)
        ? KeyedSubtree(
            key: ValueKey((calendar_format, actual_row_height, weekday_height)),
            child: calendar,
          )
        : calendar;
    return calendar_state_key == null
        ? rendered_calendar
        : KeyedSubtree(key: calendar_state_key, child: rendered_calendar);
  }

  Widget _buildDayCell(
    BuildContext context, {
    required DateTime date,
    required CalendarDayPresentation presentation,
    bool is_today = false,
    bool is_selected = false,
    bool is_outside = false,
  }) {
    final layout = _CellLayoutMetrics.from(cell_layout);
    final selection_height = cell_layout == CalendarCellLayout.comparison
        ? _dateSlotHeight + _indicatorGap + _indicatorHeight + 4
        : layout.selection_box_size;
    final theme = AppTheme.of(context);
    final outside_alpha = is_outside ? 0.4 : 1.0;
    final date_color = switch (presentation.date_role) {
      CalendarDateRole.holiday => theme.accent_red_color,
      CalendarDateRole.saturday => theme.primary_color,
      CalendarDateRole.weekday => theme.on_surface_color,
      null => presentation.date_color ?? theme.on_surface_color,
    };
    final is_holiday =
        presentation.date_role == CalendarDateRole.holiday ||
        (presentation.date_role == null &&
            (date_color == theme.accent_red_color ||
                date_color == AppTheme.light.accent_red_color));
    final today_color = is_holiday
        ? theme.calendar_today_holiday_color
        : date_color;
    final today_highlight_color = is_holiday
        ? theme.accent_red_color
        : theme.primary_color;
    final cell_canvas = is_selected
        ? Color.alphaBlend(
            theme.primary_color.withValues(alpha: 0.08),
            theme.background_color,
          )
        : theme.background_color;
    final today_canvas = Color.alphaBlend(
      today_highlight_color.withValues(alpha: 0.18),
      theme.background_color,
    );
    final preferred_text_color = is_today
        ? today_color
        : date_color.withValues(
            alpha: is_outside && theme.is_dark ? 0.7 : outside_alpha,
          );
    final text_color = theme.is_dark
        ? theme.readableForegroundColor(
            is_today ? today_canvas : cell_canvas,
            preferred_color: preferred_text_color,
          )
        : preferred_text_color;
    final date_text = Text(
      '${date.day}',
      maxLines: 1,
      softWrap: false,
      style: TextStyle(
        color: text_color,
        fontFamily: is_today ? AppTheme.default_font_family : null,
        fontSize: is_today ? 16 : 14,
        fontWeight: is_selected || is_today
            ? FontWeight.w700
            : FontWeight.normal,
      ),
    );
    final date_indicator = is_today
        ? SizedBox(
            width: 34,
            height: 26,
            child: DecoratedBox(
              key: _dateKey('calendar-today-indicator', date),
              decoration: BoxDecoration(
                color: today_canvas,
                borderRadius: BorderRadius.circular(AppTheme.chip_radius),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Center(
                  child: FittedBox(fit: BoxFit.scaleDown, child: date_text),
                ),
              ),
            ),
          )
        : FittedBox(fit: BoxFit.scaleDown, child: date_text);
    final cell_content = _buildCellContent(
      context,
      canvas_color: cell_canvas,
      date: date,
      date_indicator: date_indicator,
      indicator: presentation.indicator,
      outside_alpha: outside_alpha,
    );
    final cell = SizedBox.expand(
      key: _dateKey(day_key_prefix, date),
      child: ColoredBox(
        color: CupertinoColors.transparent,
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            Transform.translate(
              offset: Offset(0, layout.selection_box_offset_y),
              child: AnimatedContainer(
                key: _dateKey(selection_key_prefix, date),
                duration: Duration.zero,
                curve: Curves.easeInOut,
                width: is_selected ? layout.selection_box_size : 0,
                height: is_selected ? selection_height : 0,
                decoration: BoxDecoration(
                  color: is_selected
                      ? AppTheme.of(
                          context,
                        ).primary_color.withValues(alpha: 0.08)
                      : null,
                  borderRadius: BorderRadius.circular(AppTheme.radius_md),
                  border: is_selected
                      ? Border.all(
                          color: AppTheme.of(context).primary_dark_color,
                          width: 2,
                        )
                      : null,
                ),
              ),
            ),
            Positioned.fill(
              child: Padding(
                // 그룹 점은 기존 날짜 위치에서 아래쪽 여유를 사용한다.
                padding: cell_layout == CalendarCellLayout.dots
                    ? const EdgeInsets.symmetric(horizontal: 2)
                    : const EdgeInsets.all(2),
                child: cell_content,
              ),
            ),
          ],
        ),
      ),
    );

    final semantic_label =
        presentation.semantic_label ??
        '${DateFormat('M월 d일 EEEE', 'ko_KR').format(date)}'
            '${is_today ? ', 오늘' : ''}'
            '${is_month_overview && presentation.events.isNotEmpty ? ', ${presentation.events.map((event) => event.title).join(', ')}' : ''}';
    return Semantics(
      label: semantic_label,
      selected: is_selected,
      button: true,
      child: cell,
    );
  }

  String _comparisonLabel(CalendarComparisonIndicator indicator) {
    final friend = indicator.friend;
    final own = indicator.own;
    return '${friend == null ? '' : ', 친구 근무 ${friend.text}'}'
        '${own == null ? '' : ', 내 근무 ${own.text}'}';
  }

  Widget _buildCellContent(
    BuildContext context, {
    required Color canvas_color,
    required DateTime date,
    required Widget date_indicator,
    required CalendarDayIndicator? indicator,
    required double outside_alpha,
  }) {
    if (cell_layout == CalendarCellLayout.compact) {
      return Stack(
        alignment: Alignment.center,
        children: [
          Center(child: date_indicator),
          if (indicator != null)
            Positioned(
              bottom: 0,
              child: _buildIndicator(
                context,
                date,
                indicator,
                outside_alpha,
                canvas_color,
              ),
            ),
        ],
      );
    }

    final slots = [
      SizedBox(
        height: _dateSlotHeight,
        child: Center(child: date_indicator),
      ),
      SizedBox(height: _indicatorGap),
      SizedBox(
        key: indicator is CalendarDotsIndicator
            ? _dateKey('${indicator.key_prefix}-dots', date)
            : null,
        height: _indicatorHeight,
        child: indicator == null
            ? null
            : _buildIndicator(
                context,
                date,
                indicator,
                outside_alpha,
                canvas_color,
              ),
      ),
    ];
    if (cell_layout == CalendarCellLayout.dots) {
      return LayoutBuilder(
        builder: (context, constraints) {
          // 기존 8dp 한 줄 슬롯 기준 날짜 위치는 유지하고 아래로만 확장한다.
          final original_top = is_month_overview
              ? _dotsOverviewTop
              : (constraints.maxHeight -
                        _dateSlotHeight -
                        _singleDotRowHeight) /
                    2;
          final max_top = math.max(
            0.0,
            constraints.maxHeight - _dateSlotHeight - _indicatorHeight,
          );
          final top = original_top.clamp(0.0, max_top);
          return Padding(
            padding: EdgeInsets.only(top: top),
            child: Column(mainAxisSize: MainAxisSize.min, children: slots),
          );
        },
      );
    }
    return Column(
      mainAxisAlignment: is_month_overview
          ? MainAxisAlignment.start
          : MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [if (is_month_overview) const SizedBox(height: 8), ...slots],
    );
  }

  /// 상세 달력에서는 일정 제목 대신 날짜 오른쪽 위에 유무만 표시한다.
  /// 날짜/근무 영역과 별도 overlay여서 셀의 위치나 탭 영역을 바꾸지 않는다.
  Widget? _buildDetailEventMarker(DateTime date, int event_count) {
    if (event_count == 0) return null;
    final content_height = switch (cell_layout) {
      CalendarCellLayout.compact => _dateSlotHeight,
      CalendarCellLayout.dots => _dateSlotHeight + _singleDotRowHeight,
      CalendarCellLayout.badge || CalendarCellLayout.comparison =>
        _dateSlotHeight + _indicatorGap + _indicatorHeight,
    };
    return Positioned.fill(
      child: IgnorePointer(
        child: LayoutBuilder(
          builder: (context, constraints) => Stack(
            children: [
              Positioned(
                top:
                    math.max(
                      2.0,
                      (constraints.maxHeight - content_height) / 2,
                    ) +
                    4,
                right: math.max(2.0, (constraints.maxWidth - 38) / 2),
                child: Semantics(
                  label: '개인 일정 $event_count개',
                  child: Container(
                    key: _dateKey('calendar-event-dot', date),
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: AppTheme.of(context).primary_color,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget? _buildEventMarkers(
    BuildContext context,
    DateTime date,
    double actual_row_height,
    List<CalendarEventSegment> segments,
  ) {
    final area_top = _overviewEventAreaTop;
    final lane_height = _eventLaneHeight(context);
    final capacity = math.max(
      0,
      ((actual_row_height - area_top) / lane_height).floor(),
    );
    final starts = segments
        .where(
          (segment) =>
              segment.start_column == date.weekday % 7 &&
              segment.lane < capacity,
        )
        .toList();
    if (starts.isEmpty) return null;
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, constraints) => Stack(
          clipBehavior: Clip.none,
          children: [
            for (final segment in starts)
              Positioned(
                left: segment.continues_before ? 0 : 2,
                top: area_top + segment.lane * lane_height,
                width:
                    constraints.maxWidth *
                        (segment.end_column - segment.start_column + 1) -
                    (segment.continues_before ? 0 : 2) -
                    (segment.continues_after ? 0 : 2),
                height: lane_height - 2,
                child: Semantics(
                  label: segment.event.title,
                  child: Container(
                    key: ValueKey(
                      'calendar-event-bar-${segment.event.id}-${segment.week_start}',
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    alignment: AlignmentDirectional.centerStart,
                    decoration: BoxDecoration(
                      color: segment.event.color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.horizontal(
                        left: Radius.circular(segment.continues_before ? 0 : 4),
                        right: Radius.circular(segment.continues_after ? 0 : 4),
                      ),
                    ),
                    child: ExcludeSemantics(
                      child: Text(
                        segment.event.title,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.of(context).body_small.copyWith(
                          fontSize: 10,
                          height: 1.1,
                          color: AppTheme.of(context).readableForegroundColor(
                            segment.event.color.withValues(alpha: 0.12),
                            preferred_color: segment.event.color,
                            canvas_color: AppTheme.of(context).is_dark
                                ? AppTheme.of(context).background_color
                                : AppTheme.light.surface_color,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildIndicator(
    BuildContext context,
    DateTime date,
    CalendarDayIndicator indicator,
    double opacity,
    Color canvas_color,
  ) {
    return switch (indicator) {
      CalendarBadgeIndicator() => _CalendarDayBadge(
        badge: indicator,
        opacity: opacity,
        canvas_color: canvas_color,
      ),
      CalendarComparisonIndicator() => _CalendarComparisonBadges(
        key: _dateKey('calendar-comparison-badges', date),
        indicator: indicator,
        opacity: opacity,
        canvas_color: canvas_color,
      ),
      CalendarDotsIndicator() => _buildDotsIndicator(
        context,
        date,
        indicator,
        opacity,
        canvas_color,
      ),
    };
  }

  /// 기존 날짜/행 치수를 유지하면서 실제 근무자 전원의 점을 표시한다.
  /// 한 줄이 좁아지면 간격을 줄이고, 다 들어가지 않으면 두 줄로 배치한다.
  Widget _buildDotsIndicator(
    BuildContext context,
    DateTime date,
    CalendarDotsIndicator indicator,
    double opacity,
    Color canvas_color,
  ) {
    if (indicator.colors.isEmpty) return const SizedBox.shrink();
    Widget row(int start, int end, double dot_size, double spacing) => Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var index = start; index < end; index++) ...[
          if (index > start) SizedBox(width: spacing),
          Container(
            key: _dateIndexKey('${indicator.key_prefix}-dot', date, index),
            width: dot_size,
            height: dot_size,
            decoration: BoxDecoration(
              color: indicator.colors[index].withValues(alpha: opacity),
              border: _markerBorder(
                context,
                indicator.colors[index].withValues(alpha: opacity),
                canvas_color,
              ),
              shape: BoxShape.circle,
            ),
          ),
        ],
      ],
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final count = indicator.colors.length;
        final available_width = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : count * indicator.dot_size + (count - 1) * indicator.spacing;
        final available_height = constraints.hasBoundedHeight
            ? constraints.maxHeight
            : indicator.dot_size;
        final single_row_height = cell_layout == CalendarCellLayout.dots
            ? math.min(_singleDotRowHeight, available_height)
            : available_height;
        final single_dot_size = math.min(indicator.dot_size, single_row_height);
        final min_spacing = math.min(1.0, indicator.spacing);
        Widget singleRow(double dot_size, double spacing) {
          final dots = row(0, count, dot_size, spacing);
          return cell_layout == CalendarCellLayout.dots
              ? Align(
                  alignment: Alignment.topCenter,
                  child: SizedBox(height: single_row_height, child: dots),
                )
              : dots;
        }

        if (count == 1) {
          return singleRow(math.min(single_dot_size, available_width), 0);
        }
        if (count * single_dot_size + (count - 1) * min_spacing <=
            available_width) {
          final spacing = math.min(
            indicator.spacing,
            (available_width - count * single_dot_size) / (count - 1),
          );
          return singleRow(single_dot_size, spacing);
        }
        final columns = (count + 1) ~/ 2;
        final spacing = math.min(
          min_spacing,
          math.min(available_height / 3, available_width / (columns * 2)),
        );
        final dot_size = math.min(
          indicator.dot_size,
          math.min(
            (available_height - spacing) / 2,
            (available_width - (columns - 1) * spacing) / columns,
          ),
        );
        return Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            row(0, columns, dot_size, spacing),
            SizedBox(height: spacing),
            row(columns, count, dot_size, spacing),
          ],
        );
      },
    );
  }

  Border? _markerBorder(BuildContext context, Color color, Color canvas_color) {
    final outline = AppTheme.of(
      context,
    ).markerOutlineColor(color, canvas_color);
    return outline == null ? null : Border.all(color: outline, width: 0.7);
  }

  Key? _dateKey(String? prefix, DateTime date) {
    if (prefix == null) return null;
    return ValueKey(
      '$prefix-${date.year}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}',
    );
  }

  Key? _dateIndexKey(String? prefix, DateTime date, int index) {
    if (prefix == null) return null;
    return ValueKey(
      '$prefix-${date.year}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}-$index',
    );
  }
}

/// 프로그램의 기준 날짜/포맷 변경을 사용자의 월 스와이프로 처리하지 않는다.
class _CalendarPageChangeBoundary extends StatefulWidget {
  const _CalendarPageChangeBoundary({
    required this.builder,
    required this.onPageChanged,
    required this.focused_day,
    required this.calendar_format,
  });

  final DateTime focused_day;
  final CalendarFormat calendar_format;
  final Widget Function(ValueChanged<DateTime> onPageChanged) builder;
  final ValueChanged<DateTime> onPageChanged;

  @override
  State<_CalendarPageChangeBoundary> createState() =>
      _CalendarPageChangeBoundaryState();
}

class _CalendarPageChangeBoundaryState
    extends State<_CalendarPageChangeBoundary> {
  bool _is_user_paging = false;

  @override
  void didUpdateWidget(covariant _CalendarPageChangeBoundary oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.focused_day != oldWidget.focused_day ||
        widget.calendar_format != oldWidget.calendar_format) {
      _is_user_paging = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification.metrics.axis != Axis.horizontal) return false;
        if (notification is ScrollStartNotification &&
            notification.dragDetails != null) {
          _is_user_paging = true;
        } else if (notification is ScrollEndNotification) {
          _is_user_paging = false;
        }
        return false;
      },
      child: widget.builder((day) {
        if (_is_user_paging) widget.onPageChanged(day);
      }),
    );
  }
}

class _CalendarDayBadge extends StatelessWidget {
  const _CalendarDayBadge({
    required this.badge,
    required this.opacity,
    required this.canvas_color,
    this.outlined = false,
  });

  static const _textStyle = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w600,
  );
  final CalendarBadgeIndicator badge;
  final double opacity;
  final Color canvas_color;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final theme = AppTheme.of(context);
    final badge_background = badge.color.withValues(alpha: opacity);
    final foreground = theme.readableForegroundColor(
      outlined ? canvas_color : badge_background,
      preferred_color: outlined ? badge_background : null,
      canvas_color: canvas_color,
    );
    final outline = outlined
        ? foreground
        : theme.markerOutlineColor(badge_background, canvas_color);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 44),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: 4,
          vertical: outlined ? 0 : 1,
        ),
        decoration: BoxDecoration(
          color: outlined ? null : badge_background,
          border: outline == null
              ? null
              : Border.all(color: outline, width: outlined ? 1 : 0.7),
          borderRadius: BorderRadius.circular(AppTheme.radius_sm),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            badge.text,
            style: _textStyle.copyWith(color: foreground),
          ),
        ),
      ),
    );
  }
}

class _CalendarComparisonBadges extends StatelessWidget {
  const _CalendarComparisonBadges({
    required super.key,
    required this.indicator,
    required this.opacity,
    required this.canvas_color,
  });

  final CalendarComparisonIndicator indicator;
  final double opacity;
  final Color canvas_color;

  static const _rowHeight = CalendarMonthView._badgeHeight;
  static const _rowGap = 2.0;
  static const height = _rowHeight * 2 + _rowGap;

  Widget _row(CalendarBadgeIndicator? badge, {required bool outlined}) =>
      SizedBox(
        height: _rowHeight,
        child: badge == null
            ? null
            : _CalendarDayBadge(
                badge: badge,
                opacity: opacity,
                canvas_color: canvas_color,
                outlined: outlined,
              ),
      );

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _row(indicator.friend, outlined: false),
        const SizedBox(height: _rowGap),
        _row(indicator.own, outlined: true),
      ],
    ),
  );
}

class _CellLayoutMetrics {
  const _CellLayoutMetrics({
    required this.selection_box_size,
    required this.selection_box_offset_y,
  });

  factory _CellLayoutMetrics.from(CalendarCellLayout layout) {
    return switch (layout) {
      CalendarCellLayout.compact => const _CellLayoutMetrics(
        selection_box_size: 48,
        selection_box_offset_y: 8,
      ),
      CalendarCellLayout.badge ||
      CalendarCellLayout.dots => const _CellLayoutMetrics(
        selection_box_size: 58,
        selection_box_offset_y: 4,
      ),
      CalendarCellLayout.comparison => const _CellLayoutMetrics(
        selection_box_size: 58,
        selection_box_offset_y: 0,
      ),
    };
  }

  final double selection_box_size;
  final double selection_box_offset_y;
}

/// 카드 없는 달력의 스크롤을 분리하고 표시 형식에 맞춰 기준 주를 드러낸다.
class _CalendarOverview extends StatefulWidget {
  const _CalendarOverview({
    required this.focused_day,
    required this.calendar_format,
    required this.focus_revision,
    required this.weekday_height,
    required this.minimum_row_height,
    required this.scroll_key,
    required this.builder,
  });

  final DateTime focused_day;
  final CalendarFormat calendar_format;
  final double weekday_height;
  final double minimum_row_height;
  final Key scroll_key;
  final int focus_revision;
  final Widget Function(double row_height) builder;

  @override
  State<_CalendarOverview> createState() => _CalendarOverviewState();
}

class _CalendarOverviewState extends State<_CalendarOverview> {
  final _scroll_controller = ScrollController(keepScrollOffset: false);
  bool _reveal_focus = true;

  @override
  void didUpdateWidget(covariant _CalendarOverview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focused_day != widget.focused_day ||
        oldWidget.calendar_format != widget.calendar_format ||
        oldWidget.minimum_row_height != widget.minimum_row_height ||
        oldWidget.focus_revision != widget.focus_revision) {
      _reveal_focus = true;
    }
  }

  @override
  void dispose() {
    _scroll_controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final row_height = math.max(
        widget.minimum_row_height,
        CalendarLayoutPolicy.overviewRowHeight(
          month: widget.focused_day,
          available_height: constraints.maxHeight,
          weekday_height: widget.weekday_height,
          text_height: MediaQuery.textScalerOf(context).scale(14),
          calendar_format: widget.calendar_format,
        ),
      );
      if (_reveal_focus) {
        _reveal_focus = false;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || !_scroll_controller.hasClients) return;
          final page_start = CalendarLayoutPolicy.pageStart(
            widget.focused_day,
            widget.calendar_format,
          );
          final week_index =
              normalizeDate(widget.focused_day).difference(page_start).inDays ~/
              7;
          final position = _scroll_controller.position;
          final offset =
              (week_index * row_height -
                      (position.viewportDimension - row_height) / 2)
                  .clamp(0.0, position.maxScrollExtent);
          position.jumpTo(offset);
        });
      }
      return SingleChildScrollView(
        key: widget.scroll_key,
        controller: _scroll_controller,
        primary: false,
        child: widget.builder(row_height),
      );
    },
  );
}

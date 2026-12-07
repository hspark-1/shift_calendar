// ignore_for_file: non_constant_identifier_names

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_mate/core/theme/app_theme.dart';
import 'package:shift_mate/features/calendar/presentation/widgets/calendar_schedule_card.dart';
import 'package:table_calendar/table_calendar.dart';

Finder findCalendarEventDots() => find.byWidgetPredicate(
  (widget) =>
      widget.key is ValueKey<String> &&
      (widget.key! as ValueKey<String>).value.startsWith('calendar-event-dot-'),
);

Finder findCalendarEventDot(DateTime date) => find.byKey(
  ValueKey(
    'calendar-event-dot-${date.year}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}',
  ),
);

/// 날짜 의미는 글자색으로 유지하고 오늘은 같은 계열의 캡슐을 더한다.
void expectCalendarDateColor(
  WidgetTester tester,
  DateTime date,
  Color date_color,
) {
  final cell = find.byKey(
    ValueKey('CellContent-${date.year}-${date.month}-${date.day}'),
  );
  final text = tester.widget<Text>(
    find.descendant(of: cell, matching: find.text('${date.day}')),
  );
  if (!isSameDay(date, DateTime.now())) {
    expect(text.style?.color, date_color);
    return;
  }
  expect(
    text.style?.color,
    date_color == AppTheme.accent_red_color
        ? AppTheme.calendar_today_holiday_color
        : date_color,
  );
  final indicator = find.descendant(
    of: cell,
    matching: find.byWidgetPredicate(
      (widget) =>
          widget is DecoratedBox &&
          widget.key is ValueKey<String> &&
          (widget.key! as ValueKey<String>).value.startsWith(
            'calendar-today-indicator-',
          ),
    ),
  );
  final decoration =
      tester.widget<DecoratedBox>(indicator).decoration as BoxDecoration;
  expect(
    decoration.color,
    Color.alphaBlend(
      (date_color == AppTheme.accent_red_color
              ? AppTheme.accent_red_color
              : AppTheme.primary_color)
          .withValues(alpha: 0.18),
      AppTheme.background_color,
    ),
  );
}

/// 기존 상세 회귀는 월간 화면에서 실제 날짜 탭으로 진입한 뒤 실행한다.
Future<void> openCalendarDetails(WidgetTester tester) async {
  if (find.byType(CupertinoAlertDialog).evaluate().isNotEmpty) return;
  if (find.byType(CalendarScheduleDismissible).evaluate().isNotEmpty ||
      find.byKey(const ValueKey('shift-add-card')).evaluate().isNotEmpty) {
    return;
  }
  final calendars = find.byWidgetPredicate((widget) => widget is TableCalendar);
  if (calendars.evaluate().isEmpty) return;
  final table = tester.widget<TableCalendar>(calendars.first);
  if (table.selectedDayPredicate?.call(table.focusedDay) == true) return;
  final day = table.focusedDay;
  final cell = find.byKey(
    ValueKey('CellContent-${day.year}-${day.month}-${day.day}'),
  );
  final label = find
      .descendant(of: cell, matching: find.text('${day.day}'))
      .first;
  await revealCalendarDate(tester, label);
  await tester.pumpAndSettle();
  await tester.tap(label);
  await tester.pumpAndSettle();
}

Future<void> dismissCalendarDetails(WidgetTester tester) async {
  final header = find.byType(CalendarScheduleHeader);
  await tester.ensureVisible(header);
  await tester.pump();
  await tester.drag(header, const Offset(0, 150));
  await tester.pumpAndSettle();
}

Future<void> revealCalendarDate(WidgetTester tester, Finder cell) async {
  final scrollable = Scrollable.maybeOf(
    tester.element(cell),
    axis: Axis.vertical,
  );
  if (scrollable == null) return;
  final position = scrollable.position;
  position.jumpTo(0);
  await tester.pumpAndSettle();
  for (
    var step = 0;
    step < 40 && cell.hitTestable().evaluate().isEmpty;
    step++
  ) {
    final next_offset = (position.pixels + 40).clamp(
      0.0,
      position.maxScrollExtent,
    );
    if (next_offset == position.pixels) break;
    position.jumpTo(next_offset);
    await tester.pumpAndSettle();
  }
  expect(cell.hitTestable(), findsOneWidget);
}

/// 오늘 이동에서 기존 PageController가 유지되고 실제 수평 이동 프레임이
/// 나타나는지 확인한다. 단순히 최종 focusedDay만 비교하면 순간 전환도 통과한다.
Future<void> verifyTodayPageSlide(
  WidgetTester tester, {
  required Finder calendar,
  required Finder today_button,
  required Finder detail,
  required bool animate,
}) async {
  PageController pageController() => tester
      .widget<PageView>(
        find.descendant(of: calendar, matching: find.byType(PageView)),
      )
      .controller!;
  final previous_controller = pageController();
  final previous_page = previous_controller.page!;
  await tester.ensureVisible(today_button);
  await tester.tap(today_button);
  await tester.pump();
  if (animate) {
    expect(pageController(), same(previous_controller));
    await tester.pump(const Duration(milliseconds: 80));
    final in_flight_page = pageController().page!;
    expect(
      (in_flight_page - in_flight_page.round()).abs(),
      greaterThan(0.01),
      reason: '오늘 이동 중 실제 수평 슬라이드의 중간 프레임이 있어야 한다.',
    );
    expect(detail, findsOneWidget);
    await tester.pumpAndSettle();
    final completed_page = pageController().page!;
    expect(
      in_flight_page,
      inInclusiveRange(
        previous_page < completed_page ? previous_page : completed_page,
        previous_page > completed_page ? previous_page : completed_page,
      ),
    );
  } else {
    final page = pageController().page!;
    expect(page, closeTo(page.round(), 0.001));
    await tester.pumpAndSettle();
  }
  expect(detail, findsOneWidget);
  expect(tester.takeException(), isNull);
}

Future<void> verifyCalendarDetailTransitions(
  WidgetTester tester, {
  required String calendar_key,
  required String detail_key,
  required String today_key,
}) async {
  final calendar = find.byKey(ValueKey(calendar_key));
  final detail = find.byKey(ValueKey(detail_key));
  final initial = tester.widget<TableCalendar>(calendar);
  expect(initial.calendarFormat, CalendarFormat.month);
  expect(initial.selectedDayPredicate!(initial.focusedDay), isFalse);
  expect(detail, findsNothing);
  await openCalendarDetails(tester);
  expect(detail, findsOneWidget);
  expect(find.byKey(const ValueKey('calendar-schedule-close')), findsNothing);
  expect(
    tester.widget<TableCalendar>(calendar).selectedDayPredicate!(
      initial.focusedDay,
    ),
    isTrue,
  );
  final selected_month = tester
      .widget<TableCalendar>(calendar)
      .focusedDay
      .month;
  await dismissCalendarDetails(tester);
  expect(detail, findsNothing);
  expect(
    tester.widget<TableCalendar>(calendar).calendarFormat,
    CalendarFormat.month,
  );
  expect(
    tester.widget<TableCalendar>(calendar).focusedDay.month,
    selected_month,
  );

  // 월 경계의 회색 날짜 탭은 해당 월을 열며 뒤따르는 프로그램 이동으로 닫히지 않는다.
  final focused = tester.widget<TableCalendar>(calendar).focusedDay;
  final last_day = DateTime(focused.year, focused.month + 1, 0);
  final outside_day = last_day.weekday == DateTime.saturday
      ? DateTime(focused.year, focused.month, 0)
      : DateTime(focused.year, focused.month + 1, 1);
  final outside = find.byKey(
    ValueKey(
      'CellContent-${outside_day.year}-${outside_day.month}-${outside_day.day}',
    ),
  );
  // 일요일 시작/토요일 종료 월은 회색 날짜가 없어 일반 날짜를 선택한다.
  if (outside.evaluate().isNotEmpty) {
    await revealCalendarDate(tester, outside);
    await tester.pumpAndSettle();
    await tester.tap(outside);
    await tester.pumpAndSettle();
    expect(detail, findsOneWidget);
    expect(
      tester.widget<TableCalendar>(calendar).focusedDay.month,
      outside_day.month,
    );
    expect(
      tester.widget<TableCalendar>(calendar).selectedDayPredicate!(outside_day),
      isTrue,
    );
  } else {
    await openCalendarDetails(tester);
  }
  final selected_before_navigation = tester
      .widget<TableCalendar>(calendar)
      .selectedDayPredicate!;
  final selected_date = tester
      .widget<CalendarScheduleHeader>(find.byType(CalendarScheduleHeader))
      .selected_date;
  await tester.ensureVisible(find.byIcon(CupertinoIcons.chevron_right));
  await tester.tap(find.byIcon(CupertinoIcons.chevron_right));
  await tester.pumpAndSettle();
  expect(detail, findsOneWidget);
  expect(
    tester.widget<TableCalendar>(calendar).selectedDayPredicate!(outside_day),
    selected_before_navigation(outside_day),
  );
  expect(
    tester
        .widget<CalendarScheduleHeader>(find.byType(CalendarScheduleHeader))
        .selected_date,
    selected_date,
  );
  await tester.ensureVisible(calendar);
  await tester.drag(calendar, const Offset(-350, 0));
  await tester.pumpAndSettle();
  expect(detail, findsOneWidget);
  expect(
    tester
        .widget<CalendarScheduleHeader>(find.byType(CalendarScheduleHeader))
        .selected_date,
    selected_date,
  );
  expect(
    find.byKey(
      ValueKey(
        'CellContent-${selected_date.year}-${selected_date.month}-${selected_date.day}',
      ),
    ),
    findsNothing,
  );
  final today = DateTime.now();
  final other_date = DateTime(today.year, today.month - 2, 15);
  tester.widget<TableCalendar>(calendar).onDaySelected!(other_date, other_date);
  await tester.pumpAndSettle();

  final today_button = find.byKey(ValueKey(today_key));
  await verifyTodayPageSlide(
    tester,
    calendar: calendar,
    today_button: today_button,
    detail: detail,
    animate: true,
  );
  expect(
    isSameDay(tester.widget<TableCalendar>(calendar).focusedDay, today),
    isTrue,
  );
  expect(
    tester.widget<TableCalendar>(calendar).selectedDayPredicate!(today),
    isTrue,
  );
  expect(detail, findsOneWidget);

  final visible_other_date = DateTime(
    today.year,
    today.month,
    today.day == 1 ? 2 : 1,
  );
  tester.widget<TableCalendar>(calendar).onDaySelected!(
    visible_other_date,
    visible_other_date,
  );
  await tester.pumpAndSettle();
  final visible_page = tester.widget<TableCalendar>(calendar).focusedDay;
  await tester.ensureVisible(today_button);
  await tester.tap(today_button);
  await tester.pumpAndSettle();
  final same_page = tester.widget<TableCalendar>(calendar);
  expect(same_page.focusedDay, visible_page);
  expect(same_page.selectedDayPredicate!(today), isTrue);

  final next_month_button = find.byIcon(CupertinoIcons.chevron_right);
  for (var step = 0; step < 2; step++) {
    await tester.ensureVisible(next_month_button);
    await tester.tap(next_month_button);
    await tester.pumpAndSettle();
  }
  expect(
    find.byKey(
      ValueKey('CellContent-${today.year}-${today.month}-${today.day}'),
    ),
    findsNothing,
  );
  expect(
    tester.widget<TableCalendar>(calendar).selectedDayPredicate!(today),
    isTrue,
  );
  await tester.ensureVisible(today_button);
  await tester.tap(today_button);
  await tester.pumpAndSettle();
  expect(
    isSameDay(tester.widget<TableCalendar>(calendar).focusedDay, today),
    isTrue,
  );
  expect(detail, findsOneWidget);

  await tester.tap(today_button);
  await tester.pump();
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 120));
  expect(detail, findsOneWidget);
  final moving_card = tester.widget<Transform>(
    find.byKey(const ValueKey('calendar-schedule-drag-transform')),
  );
  expect(moving_card.transform.storage[13], greaterThan(0));
  await tester.pumpAndSettle();
  expect(detail, findsNothing);

  for (var step = 0; step < 2; step++) {
    await tester.ensureVisible(next_month_button);
    await tester.tap(next_month_button);
    await tester.pumpAndSettle();
  }
  expect(
    find.byKey(
      ValueKey('CellContent-${today.year}-${today.month}-${today.day}'),
    ),
    findsNothing,
  );
  expect(detail, findsNothing);
  await verifyTodayPageSlide(
    tester,
    calendar: calendar,
    today_button: today_button,
    detail: detail,
    animate: true,
  );
  expect(
    isSameDay(tester.widget<TableCalendar>(calendar).focusedDay, today),
    isTrue,
  );
  expect(
    tester.widget<TableCalendar>(calendar).selectedDayPredicate!(today),
    isTrue,
  );
  expect(detail, findsOneWidget);
  expect(tester.takeException(), isNull);
}

/// 실제 페이지의 달력 치수, 일정 접근, 탐색을 여러 화면 조건에서 검증한다.
Future<void> verifyResponsiveCalendar(
  WidgetTester tester, {
  required WidgetBuilder page_builder,
  required String prefix,
  required String calendar_key,
  required String last_member_key,
}) async {
  for (final entry in {
    'Cafe24SsurroundAir': 'assets/fonts/Cafe24SsurroundAir-v1.1.ttf',
    'Cafe24Ssurround': 'assets/fonts/Cafe24Ssurround-v2.0.ttf',
    'packages/cupertino_icons/CupertinoIcons':
        'packages/cupertino_icons/assets/CupertinoIcons.ttf',
  }.entries) {
    await (FontLoader(entry.key)..addFont(rootBundle.load(entry.value))).load();
  }
  addTearDown(() => tester.binding.setSurfaceSize(null));
  for (final scenario in [
    (size: const Size(320, 568), scale: 1.0, dark: false),
    (size: const Size(375, 667), scale: 1.0, dark: false),
    (size: const Size(390, 844), scale: 1.0, dark: false),
    (size: const Size(667, 375), scale: 1.0, dark: false),
    (size: const Size(768, 1024), scale: 1.0, dark: false),
    (size: const Size(375, 667), scale: 3.2, dark: false),
    (size: const Size(375, 667), scale: 1.0, dark: true),
  ]) {
    await tester.binding.setSurfaceSize(scenario.size);
    final capture_key = GlobalKey();
    await tester.pumpWidget(
      CupertinoApp(
        theme: AppTheme.lightTheme.copyWith(
          brightness: scenario.dark ? Brightness.dark : Brightness.light,
        ),
        home: MediaQuery(
          data: MediaQueryData(
            size: scenario.size,
            textScaler: TextScaler.linear(scenario.scale),
            disableAnimations: scenario.dark,
            padding: const EdgeInsets.only(top: 20, bottom: 24),
          ),
          child: RepaintBoundary(
            key: capture_key,
            child: Builder(builder: page_builder),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final expected_format = scenario.size.height < 750
        ? CalendarFormat.threeWeeks
        : CalendarFormat.month;
    final calendar = find.byKey(ValueKey(calendar_key));
    expect(
      tester.widget<TableCalendar>(calendar).calendarFormat,
      expected_format,
    );
    expect(find.byKey(const ValueKey('calendar-schedule-close')), findsNothing);
    await openCalendarDetails(tester);
    final table = tester.widget<TableCalendar<void>>(calendar);
    expect(table.daysOfWeekHeight, greaterThanOrEqualTo(32));
    final month_title = find.text(
      '${table.focusedDay.year}.${table.focusedDay.month.toString().padLeft(2, '0')}',
    );
    final title_paragraph = tester.renderObject<RenderParagraph>(month_title);
    final title_boxes = title_paragraph.getBoxesForSelection(
      const TextSelection(baseOffset: 0, extentOffset: 7),
    );
    expect(title_boxes.map((box) => box.top).toSet(), hasLength(1));
    final weekday = tester.renderObject<RenderParagraph>(find.text('월').first);
    expect(weekday.size.height, lessThanOrEqualTo(table.daysOfWeekHeight));
    expect(tester.getSize(calendar).width, scenario.size.width);
    final today = find.byKey(ValueKey('$prefix-today-button'));
    expect(tester.getSize(today).width, greaterThanOrEqualTo(44));
    expect(tester.getSize(today).height, greaterThanOrEqualTo(44));
    expect(tester.takeException(), isNull);

    final output = Platform.environment['GROUP_CALENDAR_RENDER_OUTPUT'];
    if (output != null) {
      final boundary =
          capture_key.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      await tester.runAsync(() async {
        Directory(output).createSync(recursive: true);
        final bitmap = await boundary.toImage(pixelRatio: 2);
        final bytes = await bitmap.toByteData(format: ui.ImageByteFormat.png);
        File(
          '$output/${prefix}_${scenario.size.width}_${scenario.size.height}'
          '_${scenario.scale}_${scenario.dark}.png',
        ).writeAsBytesSync(bytes!.buffer.asUint8List());
        bitmap.dispose();
      });
    }

    // 큰 글자에서는 전체 페이지를 먼저 내려 고정 높이의 구성원 목록에 접근한다.
    final list = find.byKey(ValueKey('$prefix-member-list'));
    await tester.ensureVisible(list);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(ValueKey(last_member_key)),
      120,
      scrollable: find.descendant(
        of: list,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Scrollable &&
              widget.axisDirection == AxisDirection.down,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(ValueKey(last_member_key)).hitTestable(), findsOneWidget);
    final next_month = find.byIcon(CupertinoIcons.chevron_right);
    await tester.ensureVisible(next_month);
    await tester.pumpAndSettle();
    await tester.tap(next_month);
    await tester.pumpAndSettle();
    final next_table = tester.widget<TableCalendar<void>>(calendar);
    expect(
      next_table.focusedDay.year * 12 + next_table.focusedDay.month,
      table.focusedDay.year * 12 + table.focusedDay.month + 1,
    );
    final selected_date = tester
        .widget<CalendarScheduleHeader>(find.byType(CalendarScheduleHeader))
        .selected_date;
    final current_date = DateTime.now();
    final today_cell = find.byKey(
      ValueKey(
        'CellContent-${current_date.year}-${current_date.month}-${current_date.day}',
      ),
    );
    final today_is_visible = today_cell.evaluate().isNotEmpty;
    await tester.ensureVisible(today);
    await tester.pumpAndSettle();
    await tester.tap(today);
    await tester.pumpAndSettle();
    if (today_is_visible && isSameDay(selected_date, current_date)) {
      expect(find.byType(CalendarScheduleHeader), findsNothing);
      expect(
        tester.widget<TableCalendar>(calendar).focusedDay.month,
        next_table.focusedDay.month,
      );
      await tester.tap(today);
      await tester.pumpAndSettle();
    }
    final updated_table = tester.widget<TableCalendar<void>>(calendar);
    if (today_is_visible) {
      expect(updated_table.focusedDay, next_table.focusedDay);
    } else {
      expect(isSameDay(updated_table.focusedDay, current_date), isTrue);
    }
    expect(updated_table.selectedDayPredicate!(current_date), isTrue);
    expect(updated_table.calendarFormat, expected_format);
    expect(find.byKey(const ValueKey('calendar-schedule-close')), findsNothing);
    await tester.ensureVisible(today);
    await tester.pumpAndSettle();
    await tester.tap(today);
    await tester.pumpAndSettle();
    expect(find.byType(CalendarScheduleHeader), findsNothing);
    expect(
      tester.widget<TableCalendar>(calendar).calendarFormat,
      expected_format,
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  }
}

/// 실제 목록 이동 전후의 헤더 배경과 고정 달력 위치를 확인한다.
Future<void> verifyCalendarHeaderOnScroll(
  WidgetTester tester, {
  required Finder calendar,
  required Finder list,
}) async {
  final calendar_rect = tester.getRect(calendar);
  final background = find
      .descendant(
        of: find.byType(CupertinoNavigationBar),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is DecoratedBox &&
              widget.decoration is BoxDecoration &&
              (widget.decoration as BoxDecoration).color != null,
        ),
      )
      .first;
  final initial_background =
      tester.widget<DecoratedBox>(background).decoration as BoxDecoration;
  expect(initial_background.color, AppTheme.background_color);
  expect(initial_background.border, isNull);
  final scrollable = find
      .descendant(
        of: list,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Scrollable &&
              widget.axisDirection == AxisDirection.down,
        ),
      )
      .first;
  final position = tester.state<ScrollableState>(scrollable).position;
  expect(position.maxScrollExtent, greaterThan(0));

  await tester.drag(list, const Offset(0, -180));
  await tester.pumpAndSettle();
  expect(position.pixels, greaterThan(0));
  expect(tester.getRect(calendar), calendar_rect);
  expect(
    tester.widget<DecoratedBox>(background).decoration,
    initial_background,
  );

  position.jumpTo(0);
  await tester.pumpAndSettle();
  expect(
    tester.widget<DecoratedBox>(background).decoration,
    initial_background,
  );
  expect(tester.getRect(calendar), calendar_rect);
  expect(tester.takeException(), isNull);
}

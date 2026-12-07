// ignore_for_file: non_constant_identifier_names

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shift_mate/core/theme/app_theme.dart';
import 'package:shift_mate/features/calendar/presentation/models/calendar_day_presentation.dart';
import 'package:shift_mate/features/calendar/presentation/widgets/calendar_month_view.dart';
import 'package:table_calendar/table_calendar.dart';

CalendarEventPresentation event(
  String id,
  int start,
  int end, {
  int month = 11,
}) => CalendarEventPresentation(
  id: id,
  title: id,
  start_at: DateTime(2026, month, start),
  end_at: DateTime(2026, month, end + 1),
  color: AppTheme.primary_color,
);

CalendarDayPresentation presentation(
  DateTime day,
  List<CalendarEventPresentation> events,
) => CalendarDayPresentation(
  date_color: AppTheme.on_surface_color,
  events: events
      .where(
        (event) =>
            !day.isBefore(event.start_day) && !day.isAfter(event.end_day),
      )
      .toList(),
);

Widget calendarApp(
  List<CalendarEventPresentation> events, {
  double height = 600,
  double scale = 1,
  bool overview = true,
  DateTime? focused_day,
  DateTime? selected_day,
  Size size = const Size(390, 844),
  CalendarCellLayout layout = CalendarCellLayout.badge,
  CalendarDayPresentationBuilder? day_builder,
  void Function(DateTime)? onSelected,
}) => CupertinoApp(
  theme: AppTheme.lightTheme,
  home: MediaQuery(
    data: MediaQueryData(
      size: size,
      textScaler: TextScaler.linear(scale),
      disableAnimations: true,
    ),
    child: Align(
      alignment: Alignment.topCenter,
      child: SizedBox(
        height: overview ? height : null,
        child: CalendarMonthView<void>(
          calendar_key: const ValueKey('event-calendar'),
          focused_day: focused_day ?? DateTime(2026, 11, 22),
          selected_day: selected_day,
          calendar_format: CalendarFormat.month,
          row_height: 56,
          is_month_overview: overview,
          cell_layout: layout,
          day_presentation_builder:
              day_builder ??
              (day) =>
                  presentation(DateTime(day.year, day.month, day.day), events),
          onDaySelected: (day, _) => onSelected?.call(day),
          onPageChanged: (_) {},
        ),
      ),
    ),
  ),
);

Finder bars() => find.byWidgetPredicate(
  (widget) =>
      widget is Container &&
      widget.key is ValueKey<String> &&
      (widget.key! as ValueKey<String>).value.startsWith('calendar-event-bar-'),
);

Finder eventDots() => find.byWidgetPredicate(
  (widget) =>
      widget.key is ValueKey<String> &&
      (widget.key! as ValueKey<String>).value.startsWith('calendar-event-dot-'),
);

Finder eventDot(DateTime date) => find.byKey(
  ValueKey(
    'calendar-event-dot-${date.year}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}',
  ),
);

Finder dayCell(DateTime date) =>
    find.byKey(ValueKey('CellContent-${date.year}-${date.month}-${date.day}'));

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await initializeDateFormatting('ko_KR');
    for (final entry in {
      AppTheme.default_font_family: 'assets/fonts/Cafe24SsurroundAir-v1.1.ttf',
      AppTheme.heading_font_family: 'assets/fonts/Cafe24Ssurround-v2.0.ttf',
    }.entries) {
      await (FontLoader(
        entry.key,
      )..addFont(rootBundle.load(entry.value))).load();
    }
  });

  test('종료 자정은 제외하고 시간 있는 마지막 날짜는 포함한다', () {
    expect(event('연속', 25, 27).end_day, DateTime(2026, 11, 27));
    final timed = CalendarEventPresentation(
      id: 'timed',
      title: '시간',
      start_at: DateTime(2026, 11, 25, 18),
      end_at: DateTime(2026, 11, 27, 20),
      color: AppTheme.primary_color,
    );
    expect(timed.end_day, DateTime(2026, 11, 27));
  });

  test('25~27일은 단일 구간이고 겹치는 일정은 별도 행을 사용한다', () {
    final events = [event('A', 25, 27), event('B', 26, 28), event('C', 28, 28)];
    final segments = calendarEventSegmentsForWeek(
      DateTime(2026, 11, 22),
      (day) => presentation(day, events),
    );
    final first = segments.firstWhere((segment) => segment.event.id == 'A');
    expect((first.start_column, first.end_column, first.lane), (3, 5, 0));
    expect(segments.firstWhere((segment) => segment.event.id == 'B').lane, 1);
    expect(segments.firstWhere((segment) => segment.event.id == 'C').lane, 0);
  });

  test('주 경계는 다음 행으로 이어지고 월 경계는 같은 주에서 연결한다', () {
    final events = [event('주 경계', 28, 30), event('월 경계', 30, 32)];
    final before = calendarEventSegmentsForWeek(
      DateTime(2026, 11, 22),
      (day) => presentation(day, events),
    );
    expect(before.single.continues_after, isTrue);
    expect((before.single.start_column, before.single.end_column), (6, 6));
    final after = calendarEventSegmentsForWeek(
      DateTime(2026, 11, 29),
      (day) => presentation(day, events),
    );
    expect(after.first.continues_before, isTrue);
    final cross_month = after.firstWhere(
      (segment) => segment.event.id == '월 경계',
    );
    expect((cross_month.start_column, cross_month.end_column), (1, 3));
  });

  test('조회 결과에 없는 날짜를 막대로 연결하거나 노출하지 않는다', () {
    final value = event('제한', 25, 27);
    final segments = calendarEventSegmentsForWeek(
      DateTime(2026, 11, 22),
      (day) => CalendarDayPresentation(
        date_color: AppTheme.on_surface_color,
        events: [if (day.day == 25 || day.day == 27) value],
      ),
    );
    expect(
      segments.map((segment) => (segment.start_column, segment.end_column)),
      [(3, 3), (5, 5)],
    );
  });

  testWidgets('연속 막대는 세 칸을 덮고 제목은 한 번 표시하며 날짜 탭을 통과시킨다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    DateTime? selected;
    await tester.pumpWidget(
      calendarApp([
        event('25~27 연속 일정', 25, 27),
      ], onSelected: (day) => selected = day),
    );
    await tester.pumpAndSettle();
    expect(bars(), findsOneWidget);
    expect(eventDots(), findsNothing);
    expect(find.text('25~27 연속 일정'), findsOneWidget);
    final rect = tester.getRect(bars());
    expect(rect.width, closeTo(390 / 7 * 3 - 4, 0.01));
    await tester.tapAt(Offset(rect.left + 390 / 7 * 1.5, rect.center.dy));
    await tester.pumpAndSettle();
    expect(isSameDay(selected, DateTime(2026, 11, 26)), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('카드가 열리면 실제 일별 일정마다 점 하나를 표시하고 누락 날짜는 보간하지 않는다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final semantics_handle = tester.ensureSemantics();
    try {
      final span = event('기간', 25, 27);
      final overlap = event('겹침', 26, 26);
      DateTime? selected;
      await tester.pumpWidget(
        calendarApp(
          [span, overlap],
          overview: false,
          selected_day: DateTime(2026, 11, 25),
          onSelected: (day) => selected = day,
          day_builder: (date) => CalendarDayPresentation(
            date_color: AppTheme.on_surface_color,
            events: [
              if (date.day == 25 || date.day == 26) span,
              if (date.day == 26) overlap,
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(bars(), findsNothing);
      expect(eventDots(), findsNWidgets(2));
      expect(eventDot(DateTime(2026, 11, 25)), findsOneWidget);
      expect(eventDot(DateTime(2026, 11, 26)), findsOneWidget);
      expect(eventDot(DateTime(2026, 11, 27)), findsNothing);
      expect(find.bySemanticsLabel(RegExp('개인 일정 2개')), findsOneWidget);
      await tester.tapAt(tester.getCenter(eventDot(DateTime(2026, 11, 26))));
      await tester.pumpAndSettle();
      expect(isSameDay(selected, DateTime(2026, 11, 26)), isTrue);
      expect(tester.takeException(), isNull);
    } finally {
      semantics_handle.dispose();
    }
  });

  testWidgets('다일 일정과 종료 자정 경계는 카드 열림 상태에서도 정확한 날짜만 표시한다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      calendarApp(
        [event('종일 기간', 25, 27), event('월 경계', 30, 32)],
        overview: false,
        selected_day: DateTime(2026, 11, 25),
      ),
    );
    await tester.pumpAndSettle();
    for (final day in [25, 26, 27, 30]) {
      expect(eventDot(DateTime(2026, 11, day)), findsOneWidget);
    }
    expect(eventDot(DateTime(2026, 11, 28)), findsNothing);
    expect(eventDot(DateTime(2026, 12, 1)), findsOneWidget);
    expect(eventDot(DateTime(2026, 12, 2)), findsOneWidget);
    expect(eventDot(DateTime(2026, 12, 3)), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final scenario in [
    (CalendarCellLayout.badge, const Size(320, 568), 1.0),
    (CalendarCellLayout.badge, const Size(320, 568), 3.2),
    (CalendarCellLayout.dots, const Size(390, 844), 1.0),
    (CalendarCellLayout.dots, const Size(320, 568), 3.2),
  ]) {
    testWidgets(
      '상세 ${scenario.$1.name} ${scenario.$2.width} 글자 ${scenario.$3}에서 점이 날짜와 근무 영역을 움직이지 않는다',
      (tester) async {
        await tester.binding.setSurfaceSize(scenario.$2);
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final today = DateTime.now();
        final date = DateTime(today.year, today.month, today.day);
        final ordinary_date = DateTime(
          today.year,
          today.month,
          today.day == 22 ? 23 : 22,
        );
        final value = CalendarEventPresentation(
          id: 'today-event',
          title: '오늘 일정',
          start_at: date,
          end_at: DateTime(date.year, date.month, date.day + 1),
          color: AppTheme.primary_color,
        );
        final ordinary_event = CalendarEventPresentation(
          id: 'ordinary-event',
          title: '다른 날 일정',
          start_at: ordinary_date,
          end_at: DateTime(
            ordinary_date.year,
            ordinary_date.month,
            ordinary_date.day + 1,
          ),
          color: AppTheme.primary_color,
        );
        final indicator = scenario.$1 == CalendarCellLayout.badge
            ? const CalendarBadgeIndicator(
                text: 'LONG',
                color: AppTheme.on_surface_color,
              )
            : const CalendarDotsIndicator(
                colors: [
                  AppTheme.accent_red_color,
                  AppTheme.primary_color,
                  AppTheme.secondary_color,
                  AppTheme.outline_color,
                ],
                key_prefix: 'test-shift',
              );
        Future<void> pump(bool has_event) async {
          await tester.pumpWidget(
            calendarApp(
              [value, ordinary_event],
              overview: false,
              selected_day: date,
              focused_day: date,
              size: scenario.$2,
              scale: scenario.$3,
              layout: scenario.$1,
              day_builder: (day) => CalendarDayPresentation(
                date_color: AppTheme.on_surface_color,
                indicator: indicator,
                events: [
                  if (has_event && isSameDay(day, date)) value,
                  if (has_event && isSameDay(day, ordinary_date))
                    ordinary_event,
                ],
              ),
            ),
          );
          await tester.pumpAndSettle();
        }

        await pump(false);
        final cell = dayCell(date);
        final date_text = find.descendant(
          of: cell,
          matching: find.text('${date.day}'),
        );
        final date_rect = tester.getRect(date_text);
        final badge = indicator is CalendarBadgeIndicator
            ? find.descendant(of: cell, matching: find.text('LONG'))
            : find.descendant(
                of: cell,
                matching: find.byWidgetPredicate(
                  (widget) =>
                      widget.key is ValueKey<String> &&
                      (widget.key! as ValueKey<String>).value.startsWith(
                        'test-shift-dot-',
                      ),
                ),
              );
        final work_rect = tester.getRect(badge.first);
        await pump(true);
        final dot = eventDot(date);
        expect(dot, findsOneWidget);
        expect(tester.getRect(date_text), date_rect);
        expect(tester.getRect(badge.first), work_rect);
        final dot_rect = tester.getRect(dot);
        expect(tester.getSize(dot), const Size.square(6));
        expect(
          tester.getRect(cell).inflate(0.1).contains(dot_rect.topLeft),
          isTrue,
        );
        expect(
          tester.getRect(cell).inflate(0.1).contains(dot_rect.bottomRight),
          isTrue,
        );
        expect(dot_rect.overlaps(work_rect), isFalse);
        expect(dot_rect.overlaps(date_rect), isFalse);
        final ordinary_text = find.descendant(
          of: dayCell(ordinary_date),
          matching: find.text('${ordinary_date.day}'),
        );
        expect(
          tester
              .getRect(eventDot(ordinary_date))
              .overlaps(tester.getRect(ordinary_text)),
          isFalse,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('일정은 실제 행 공간까지 표시하고 작은 행에서는 넘치지 않는다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final events = [
      for (var index = 0; index < 8; index++) event('일정 $index', 22, 22),
    ];
    await tester.pumpWidget(calendarApp(events));
    await tester.pumpAndSettle();
    expect(bars(), findsNWidgets(3));
    final first_rect = tester.getRect(bars().first);
    final last_rect = tester.getRect(bars().last);
    expect(first_rect.overlaps(last_rect), isFalse);
    await tester.pumpWidget(calendarApp(events, height: 400));
    await tester.pumpAndSettle();
    expect(bars(), findsOneWidget);
    await tester.pumpWidget(calendarApp(events, height: 400, scale: 3.2));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}

// ignore_for_file: non_constant_identifier_names, constant_identifier_names

import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shift_mate/core/theme/app_theme.dart';
import 'package:shift_mate/features/calendar/presentation/models/calendar_day_presentation.dart';
import 'package:shift_mate/features/calendar/presentation/widgets/calendar_month_view.dart';
import 'package:table_calendar/table_calendar.dart';

String dateSuffix(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

Finder todayIndicator(DateTime date) =>
    find.byKey(ValueKey('calendar-today-indicator-${dateSuffix(date)}'));

Finder dayCell(DateTime date) =>
    find.byKey(ValueKey('today-test-day-${dateSuffix(date)}'));

/// 실제 폰트의 렌더된 숫자 잉크 영역을 측정한다. 텍스트 레이아웃
/// 박스만 비교하면 글꼴의 비대칭 ascent/descent 오차가 드러나지 않는다.
Future<List<Offset>> measureInkCenters(
  WidgetTester tester,
  Finder boundary_finder,
  List<Finder> text_finders,
) async {
  const pixel_ratio = 4.0;
  final origin = tester.getTopLeft(boundary_finder);
  final boundary = tester.renderObject<RenderRepaintBoundary>(boundary_finder);
  final text_rects = text_finders
      .map((finder) => tester.getRect(finder).shift(-origin))
      .toList();
  final centers = await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: pixel_ratio);
    try {
      final data = (await image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      ))!;
      return text_rects.map((rect) {
        var left = image.width;
        var top = image.height;
        var right = -1;
        var bottom = -1;
        for (
          var y = (rect.top * pixel_ratio).floor();
          y < (rect.bottom * pixel_ratio).ceil();
          y++
        ) {
          for (
            var x = (rect.left * pixel_ratio).floor();
            x < (rect.right * pixel_ratio).ceil();
            x++
          ) {
            final index = (y * image.width + x) * 4;
            // 검정 날짜 숫자의 잉크는 옅은 배경과 구분된다.
            if (data.getUint8(index) >= 190 ||
                data.getUint8(index + 1) >= 190 ||
                data.getUint8(index + 2) >= 190) {
              continue;
            }
            if (x < left) left = x;
            if (x > right) right = x;
            if (y < top) top = y;
            if (y > bottom) bottom = y;
          }
        }
        expect(right, greaterThanOrEqualTo(left), reason: '날짜 잉크가 렌더되어야 한다.');
        expect(bottom, greaterThanOrEqualTo(top));
        return origin +
            Offset(
              (left + right + 1) / (2 * pixel_ratio),
              (top + bottom + 1) / (2 * pixel_ratio),
            );
      }).toList();
    } finally {
      image.dispose();
    }
  });
  return centers!;
}

Future<void> pumpCalendar(
  WidgetTester tester, {
  required DateTime today,
  required Color date_color,
  required CalendarCellLayout layout,
  DateTime? selected_day,
  CalendarFormat format = CalendarFormat.month,
  bool overview = true,
  Size size = const Size(375, 812),
  double scale = 1,
  bool dark = false,
  Color shift_color = AppTheme.primary_color,
  ValueChanged<DateTime>? onSelected,
}) async {
  await tester.binding.setSurfaceSize(size);
  await tester.pumpWidget(
    CupertinoApp(
      theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
      home: MediaQuery(
        data: MediaQueryData(
          size: size,
          textScaler: TextScaler.linear(scale),
          disableAnimations: true,
        ),
        child: ColoredBox(
          color: dark
              ? AppTheme.dark_background_color
              : AppTheme.background_color,
          child: Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              height: overview ? size.height : null,
              child: CalendarMonthView<void>(
                calendar_key: const ValueKey('today-test-calendar'),
                focused_day: today,
                selected_day: selected_day,
                calendar_format: format,
                row_height: 56,
                is_month_overview: overview,
                cell_layout: layout,
                day_key_prefix: 'today-test-day',
                selection_key_prefix: 'today-test-selection',
                day_presentation_builder: (date) => CalendarDayPresentation(
                  date_color: isSameDay(date, today)
                      ? date_color
                      : AppTheme.on_surface_color,
                  indicator: switch (layout) {
                    CalendarCellLayout.badge => CalendarBadgeIndicator(
                      text: 'D',
                      color: shift_color,
                    ),
                    CalendarCellLayout.comparison =>
                      const CalendarComparisonIndicator(
                        friend: CalendarBadgeIndicator(
                          text: 'OFF',
                          color: AppTheme.primary_color,
                        ),
                        own: CalendarBadgeIndicator(
                          text: 'OFF',
                          color: AppTheme.primary_color,
                        ),
                      ),
                    CalendarCellLayout.dots => CalendarDotsIndicator(
                      colors: [shift_color],
                      key_prefix: 'today-test-shift',
                    ),
                    CalendarCellLayout.compact => null,
                  },
                ),
                onDaySelected: (day, _) => onSelected?.call(day),
                onPageChanged: (_) {},
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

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

  testWidgets('실제 글꼴의 한 자리·두 자리 오늘 숫자가 캡슐과 일반 날짜 중앙에 맞는다', (tester) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final today = DateTime.now();
    await pumpCalendar(
      tester,
      today: today,
      date_color: AppTheme.on_surface_color,
      layout: CalendarCellLayout.badge,
      overview: false,
    );
    final calendar = find.byKey(const ValueKey('today-test-calendar'));
    final builders = tester
        .widget<TableCalendar<void>>(calendar)
        .calendarBuilders;
    const boundary_key = ValueKey('today-alignment-render');
    const today_key = ValueKey('today-alignment-cell');
    const normal_key = ValueKey('normal-alignment-cell');
    for (final scale in [1.0, 2.0, 3.2]) {
      for (final day in [1, 6, 11, 28]) {
        final date = DateTime(2026, 12, day);
        await tester.pumpWidget(
          CupertinoApp(
            theme: AppTheme.lightTheme,
            home: MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(scale)),
              child: Center(
                child: RepaintBoundary(
                  key: boundary_key,
                  child: ColoredBox(
                    color: AppTheme.background_color,
                    child: Builder(
                      builder: (context) => Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            key: today_key,
                            width: 320 / 7,
                            height: 56,
                            child: builders.todayBuilder!(context, date, date),
                          ),
                          SizedBox(
                            key: normal_key,
                            width: 320 / 7,
                            height: 56,
                            child: builders.defaultBuilder!(
                              context,
                              date,
                              date,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final today_text = find.descendant(
          of: find.byKey(today_key),
          matching: find.text('$day'),
        );
        final normal_text = find.descendant(
          of: find.byKey(normal_key),
          matching: find.text('$day'),
        );
        final centers = await measureInkCenters(
          tester,
          find.byKey(boundary_key),
          [today_text, normal_text],
        );
        final capsule_center = tester.getCenter(todayIndicator(date));
        expect(
          centers.first.dy,
          closeTo(capsule_center.dy, 1),
          reason: '$day일, 글자 배율 $scale: 캡슐 중앙',
        );
        expect(
          centers.first.dy,
          closeTo(centers.last.dy, 1),
          reason: '$day일, 글자 배율 $scale: 일반 날짜와 세로 중앙',
        );
        expect(
          centers.first.dx,
          closeTo(capsule_center.dx, 1.5),
          reason: '$day일, 글자 배율 $scale: 캡슐 가로 중앙',
        );
      }
    }
  });

  for (final entry in {
    AppTheme.on_surface_color: AppTheme.on_surface_color,
    AppTheme.primary_color: AppTheme.primary_color,
    AppTheme.accent_red_color: AppTheme.calendar_today_holiday_color,
  }.entries) {
    testWidgets('오늘은 날짜 의미별 소프트 캡슐과 큰 숫자로 구분된다: ${entry.key}', (tester) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final today = DateTime.now();
      await pumpCalendar(
        tester,
        today: today,
        date_color: entry.key,
        layout: CalendarCellLayout.badge,
      );

      final indicator = todayIndicator(today);
      expect(indicator, findsOneWidget);
      expect(tester.getSize(indicator), const Size(34, 26));
      final decoration =
          tester.widget<DecoratedBox>(indicator).decoration as BoxDecoration;
      final highlight_color = entry.key == AppTheme.accent_red_color
          ? AppTheme.accent_red_color
          : AppTheme.primary_color;
      expect(decoration.shape, BoxShape.rectangle);
      expect(decoration.border, isNull);
      expect(
        decoration.borderRadius,
        BorderRadius.circular(AppTheme.chip_radius),
      );
      expect(
        decoration.color,
        Color.alphaBlend(
          highlight_color.withValues(alpha: 0.18),
          AppTheme.background_color,
        ),
      );
      final date_text = tester.widget<Text>(
        find.descendant(of: indicator, matching: find.text('${today.day}')),
      );
      expect(date_text.style?.color, entry.value);
      expect(date_text.style?.fontFamily, AppTheme.default_font_family);
      expect(date_text.style?.fontWeight, FontWeight.w700);
      expect(date_text.style?.fontSize, 16);
      final contrast =
          (decoration.color!.computeLuminance() + 0.05) /
          (entry.value.computeLuminance() + 0.05);
      expect(contrast, greaterThanOrEqualTo(4.5));
      expect(
        find.byWidgetPredicate((widget) {
          final key = widget.key;
          return key is ValueKey<String> &&
              key.value.startsWith('calendar-today-indicator-');
        }),
        findsOneWidget,
      );

      // 오늘과 근무 배지는 별도 영역에 유지된다.
      final shift_badge = find.descendant(
        of: dayCell(today),
        matching: find.text('D'),
      );
      expect(
        tester.getRect(indicator).bottom,
        lessThan(tester.getRect(shift_badge).top),
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('두 모드의 선택일 근무 배지와 점은 낮은 대비에서만 테두리를 표시한다', (tester) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final today = DateTime.now();
    for (final (theme, low_contrast, middle_contrast) in [
      (AppTheme.light, CupertinoColors.white, const Color(0xFFA0A0A0)),
      (AppTheme.dark, CupertinoColors.black, const Color(0xFF5B5B5B)),
    ]) {
      final canvas = Color.alphaBlend(
        theme.primary_color.withValues(alpha: 0.08),
        theme.background_color,
      );
      expect(
        AppTheme.contrastRatio(middle_contrast, canvas),
        allOf(greaterThanOrEqualTo(2), lessThan(3)),
      );
      for (final layout in [
        CalendarCellLayout.badge,
        CalendarCellLayout.dots,
      ]) {
        for (final color in [low_contrast, middle_contrast]) {
          await pumpCalendar(
            tester,
            today: today,
            date_color: theme.on_surface_color,
            layout: layout,
            selected_day: today,
            dark: theme.is_dark,
            shift_color: color,
          );
          final marker = find.descendant(
            of: dayCell(today),
            matching: find.byWidgetPredicate((widget) {
              if (widget is! Container) return false;
              final decoration = widget.decoration;
              return decoration is BoxDecoration && decoration.color == color;
            }),
          );
          final decoration =
              tester.widget<Container>(marker).decoration! as BoxDecoration;
          final border = decoration.border as Border?;
          if (color == low_contrast) {
            expect(border?.top.width, 0.7);
            expect(
              AppTheme.contrastRatio(border!.top.color, canvas),
              greaterThanOrEqualTo(3),
            );
          } else {
            expect(border, isNull);
          }
          expect(tester.takeException(), isNull);
        }
      }
    }
  });

  for (final scenario in [
    (
      CalendarCellLayout.badge,
      CalendarFormat.month,
      true,
      const Size(375, 812),
      1.0,
      false,
    ),
    (
      CalendarCellLayout.badge,
      CalendarFormat.twoWeeks,
      false,
      const Size(320, 568),
      2.0,
      false,
    ),
    (
      CalendarCellLayout.comparison,
      CalendarFormat.threeWeeks,
      false,
      const Size(320, 568),
      2.0,
      false,
    ),
    (
      CalendarCellLayout.dots,
      CalendarFormat.threeWeeks,
      true,
      const Size(844, 390),
      2.0,
      true,
    ),
    (
      CalendarCellLayout.compact,
      CalendarFormat.week,
      false,
      const Size(768, 1024),
      3.2,
      true,
    ),
  ]) {
    testWidgets('${scenario.$1.name} ${scenario.$2.name}에서 오늘 강조는 선택과 독립적이다', (
      tester,
    ) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final today = DateTime.now();
      DateTime? selected;

      Future<void> pump(DateTime? selected_day) => pumpCalendar(
        tester,
        today: today,
        date_color: AppTheme.on_surface_color,
        layout: scenario.$1,
        format: scenario.$2,
        overview: scenario.$3,
        size: scenario.$4,
        scale: scenario.$5,
        dark: scenario.$6,
        selected_day: selected_day,
        onSelected: (day) => selected = day,
      );

      await pump(null);
      final indicator = todayIndicator(today);
      final selection = find.byKey(
        ValueKey('today-test-selection-${dateSuffix(today)}'),
      );
      final original_rect = tester.getRect(indicator);
      expect(tester.getSize(selection), Size.zero);
      await tester.tap(indicator);
      await tester.pumpAndSettle();
      expect(isSameDay(selected, today), isTrue);

      await pump(today);
      expect(indicator, findsOneWidget);
      expect(tester.getRect(indicator), original_rect);
      expect(tester.getSize(selection).width, greaterThan(34));
      final selection_decoration =
          tester.widget<AnimatedContainer>(selection).decoration!
              as BoxDecoration;
      expect(selection_decoration.shape, BoxShape.rectangle);
      expect((selection_decoration.border! as Border).top.width, 2);

      final another_day = DateTime(
        today.year,
        today.month,
        today.day + (today.weekday == DateTime.saturday ? -1 : 1),
      );
      await pump(another_day);
      expect(indicator, findsOneWidget);
      expect(tester.getRect(indicator), original_rect);
      expect(tester.getSize(selection), Size.zero);
      expect(todayIndicator(another_day), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}

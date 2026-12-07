// ignore_for_file: non_constant_identifier_names

import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_mate/core/theme/app_theme.dart';
import 'package:shift_mate/core/widgets/level_selector.dart';

Finder levelSegment(int level) => find.descendant(
  of: find.byType(LevelSelector),
  matching: find.byKey(ValueKey(level)),
);

Finder get indicator => find.descendant(
  of: find.byType(LevelSelector),
  matching: find.byType(AnimatedPositioned),
);

Future<void> mountSelector(
  WidgetTester tester, {
  required ValueNotifier<int> value,
  int min_level = 0,
  bool enabled = true,
  bool disable_animations = false,
  double scale = 1,
  bool dark = false,
  Size size = const Size(375, 812),
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  addTearDown(value.dispose);
  await tester.pumpWidget(
    CupertinoApp(
      theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(scale),
          disableAnimations: disable_animations,
        ),
        child: child!,
      ),
      home: CupertinoPageScaffold(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            children: [
              const SizedBox(height: 80),
              ValueListenableBuilder<int>(
                valueListenable: value,
                builder: (_, level, _) => LevelSelector(
                  value: level,
                  min_level: min_level,
                  max_level: 5,
                  semantic_label: '레벨',
                  on_changed: enabled ? (next) => value.value = next : null,
                ),
              ),
              const SizedBox(height: 1000),
            ],
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  for (final min_level in [0, 1]) {
    testWidgets('레벨 $min_level~5의 숫자·탭 경계·드래그와 선택 배경이 일치한다', (tester) async {
      final value = ValueNotifier(min_level);
      await mountSelector(tester, value: value, min_level: min_level);
      for (var level = min_level; level <= 5; level++) {
        final segment = tester.getRect(levelSegment(level));
        await tester.tapAt(Offset(segment.left + 0.5, segment.center.dy));
        await tester.pumpAndSettle();
        expect(value.value, level);
        expect(
          tester.getRect(indicator).center.dx,
          closeTo(segment.center.dx, 0.1),
        );
        expect(
          tester.widget<Text>(find.text('$level')).style!.color,
          CupertinoColors.white,
        );
      }
      expect(levelSegment(min_level - 1), findsNothing);
      final track = tester.getRect(find.byType(LevelSelector));
      final drag = await tester.startGesture(tester.getCenter(levelSegment(5)));
      await drag.moveBy(const Offset(-30, 0));
      await tester.pump();
      await drag.moveTo(Offset(track.left - 20, track.center.dy));
      await tester.pumpAndSettle();
      expect(value.value, min_level);
      await drag.moveTo(Offset(track.right + 20, track.center.dy));
      await tester.pumpAndSettle();
      expect(value.value, 5);
      await drag.up();
      await tester.pumpAndSettle();

      // 세로 스크롤을 시작한 숫자가 선택되면 안 된다.
      await tester.drag(levelSegment(min_level), const Offset(0, -100));
      await tester.pumpAndSettle();
      expect(value.value, 5);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('접근성으로 직접 선택·증감 가능하며 최솟값과 최댓값을 넘지 않는다', (tester) async {
    final semantics = tester.ensureSemantics();
    try {
      final value = ValueNotifier(1);
      await mountSelector(tester, value: value, min_level: 1);
      final slider = find.bySemanticsLabel('레벨');
      final data = tester.getSemantics(slider).getSemanticsData();
      expect(data.value, '1');
      expect(data.hasAction(ui.SemanticsAction.decrease), isFalse);
      expect(data.hasAction(ui.SemanticsAction.increase), isTrue);
      final five = find.bySemanticsLabel('레벨 5');
      final five_node = tester.getSemantics(five);
      expect(
        five_node.getSemanticsData().hasAction(ui.SemanticsAction.tap),
        isTrue,
      );
      five_node.owner!.performAction(five_node.id, ui.SemanticsAction.tap);
      await tester.pumpAndSettle();
      expect(value.value, 5);
      final updated = tester.getSemantics(slider);
      expect(updated.getSemanticsData().value, '5');
      expect(
        updated.getSemanticsData().hasAction(ui.SemanticsAction.increase),
        isFalse,
      );
      expect(
        updated.getSemanticsData().hasAction(ui.SemanticsAction.decrease),
        isTrue,
      );
      updated.owner!.performAction(updated.id, ui.SemanticsAction.decrease);
      await tester.pumpAndSettle();
      expect(value.value, 4);
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('비활성 컨트롤은 탭·드래그·접근성 변경을 막는다', (tester) async {
    final semantics = tester.ensureSemantics();
    try {
      final value = ValueNotifier(2);
      await mountSelector(tester, value: value, enabled: false);
      await tester.tap(levelSegment(5));
      await tester.drag(levelSegment(2), const Offset(100, 0));
      await tester.pumpAndSettle();
      expect(value.value, 2);
      final data = tester
          .getSemantics(find.bySemanticsLabel('레벨'))
          .getSemanticsData();
      expect(data.hasAction(ui.SemanticsAction.increase), isFalse);
      expect(data.hasAction(ui.SemanticsAction.decrease), isFalse);
      expect(
        tester
            .getSemantics(find.bySemanticsLabel('레벨 5'))
            .getSemanticsData()
            .hasAction(ui.SemanticsAction.tap),
        isFalse,
      );
    } finally {
      semantics.dispose();
    }
  });

  for (final disable_animations in [false, true]) {
    testWidgets('공용 선택 배경은 동작 줄이기 설정을 따른다: $disable_animations', (
      tester,
    ) async {
      final value = ValueNotifier(0);
      await mountSelector(
        tester,
        value: value,
        disable_animations: disable_animations,
      );
      final start = tester.getRect(indicator).center.dx;
      final end = tester.getCenter(levelSegment(5)).dx;
      await tester.tap(levelSegment(5));
      await tester.pump();
      expect(
        tester.widget<AnimatedPositioned>(indicator).duration,
        disable_animations ? Duration.zero : const Duration(milliseconds: 140),
      );
      await tester.pump(const Duration(milliseconds: 60));
      final current = tester.getRect(indicator).center.dx;
      if (disable_animations) {
        expect(current, closeTo(end, 0.1));
      } else {
        expect(current, inExclusiveRange(start, end));
      }
      await tester.pumpAndSettle();
      expect(tester.getRect(indicator).center.dx, closeTo(end, 0.1));
    });
  }

  for (final scenario in [
    (size: const Size(320, 568), scale: 3.2, dark: false),
    (size: const Size(375, 812), scale: 2.0, dark: true),
    (size: const Size(844, 390), scale: 1.0, dark: false),
    (size: const Size(768, 1024), scale: 1.0, dark: true),
  ]) {
    testWidgets(
      '크기 ${scenario.size}/글자 ${scenario.scale}/다크 ${scenario.dark}에서 선택 가능하다',
      (tester) async {
        final value = ValueNotifier(0);
        await mountSelector(
          tester,
          value: value,
          size: scenario.size,
          scale: scenario.scale,
          dark: scenario.dark,
        );
        expect(
          tester.getSize(find.byType(LevelSelector)).height,
          greaterThanOrEqualTo(48),
        );
        for (var level = 0; level <= 5; level++) {
          expect(levelSegment(level).hitTestable(), findsOneWidget);
          await tester.tap(levelSegment(level));
          await tester.pumpAndSettle();
          expect(value.value, level);
        }
        expect(tester.takeException(), isNull);
      },
    );
  }
}

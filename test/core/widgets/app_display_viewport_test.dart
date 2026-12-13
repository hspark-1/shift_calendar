// ignore_for_file: constant_identifier_names, non_constant_identifier_names

import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_mate/core/widgets/app_display_viewport.dart';

const _channel = MethodChannel('shiftmate/display_metrics');
const _home_key = ValueKey('display-home');
const _open_key = ValueKey('open-dialog');

void main() {
  testWidgets(
    'Android는 밀도가 바뀌어도 물리 크기와 Flutter 배치를 유지한다',
    (tester) async {
      _mockDisplay(tester, {'reference_density': 3});
      tester.view
        ..physicalSize = const Size(1080, 2400)
        ..devicePixelRatio = 3
        ..padding = const FakeViewPadding(top: 72, bottom: 90)
        ..viewPadding = const FakeViewPadding(top: 72, bottom: 90)
        ..systemGestureInsets = const FakeViewPadding(bottom: 90);
      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();
      final original_button = _physicalRect(tester, find.byKey(_open_key));

      tester.view.devicePixelRatio = 3.6;
      tester.binding.platformDispatcher.textScaleFactorTestValue = 2;
      await tester.pumpAndSettle();

      final media = MediaQuery.of(tester.element(find.byKey(_home_key)));
      expect(media.size, const Size(360, 800));
      expect(media.devicePixelRatio, closeTo(3, 0.0001));
      expect(media.textScaler.scale(16), 16);
      expect(media.viewPadding.top, closeTo(24, 0.0001));
      expect(media.systemGestureInsets.bottom, closeTo(30, 0.0001));
      final button = _physicalRect(tester, find.byKey(_open_key));
      expect(button.left, closeTo(original_button.left, 0.0001));
      expect(button.top, closeTo(original_button.top, 0.0001));
      expect(button.width, closeTo(original_button.width, 0.0001));
      expect(button.height, closeTo(original_button.height, 0.0001));

      await tester.tap(find.byKey(_open_key));
      await tester.pumpAndSettle();
      expect(find.text('확인 창'), findsOneWidget);
      final dialog_media = MediaQuery.of(tester.element(find.text('확인 창')));
      expect(dialog_media.size, media.size);
      expect(dialog_media.textScaler.scale(16), 16);
      await tester.tap(find.text('닫기'));
      await tester.pumpAndSettle();
      expect(find.text('확인 창'), findsNothing);

      tester.view
        ..physicalSize = const Size(810, 1800)
        ..padding = const FakeViewPadding(top: 72)
        ..viewInsets = const FakeViewPadding(bottom: 600)
        ..displayFeatures = const [
          ui.DisplayFeature(
            bounds: Rect.fromLTWH(100, 0, 10, 500),
            type: ui.DisplayFeatureType.hinge,
            state: ui.DisplayFeatureState.postureFlat,
          ),
        ];
      await tester.pumpAndSettle();
      final reduced = MediaQuery.of(tester.element(find.byKey(_home_key)));
      expect(reduced.size, const Size(270, 600));
      expect(reduced.viewInsets.bottom, closeTo(200, 0.0001));
      final hinge = reduced.displayFeatures.single.bounds;
      expect(hinge.left, closeTo(120, 0.0001));
      expect(hinge.width, closeTo(12, 0.0001));
      expect(hinge.bottom, closeTo(600, 0.0001));
    },
    variant: const TargetPlatformVariant({TargetPlatform.android}),
  );

  testWidgets(
    'iOS 화면 확대는 같은 레이아웃을 유지하고 열려 있는 경로를 보존한다',
    (tester) async {
      final metrics = <String, num>{'horizontal_scale': 1, 'vertical_scale': 1};
      _mockDisplay(tester, metrics);
      tester.view
        ..physicalSize = const Size(1179, 2556)
        ..devicePixelRatio = 3;
      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(_open_key));
      await tester.pumpAndSettle();

      metrics
        ..['horizontal_scale'] = 375 / 393
        ..['vertical_scale'] = 812 / 852;
      tester.view
        ..physicalSize = const Size(1125, 2436)
        ..padding = const FakeViewPadding(top: 150)
        ..viewPadding = const FakeViewPadding(top: 150, bottom: 90)
        ..viewInsets = const FakeViewPadding(bottom: 660);
      tester.binding.platformDispatcher.textScaleFactorTestValue = 3.2;
      await tester.pumpAndSettle();

      final media = MediaQuery.of(tester.element(find.byKey(_home_key)));
      expect(media.size, const Size(393, 852));
      expect(media.textScaler.scale(16), 16);
      expect(media.padding.top * 812 / 852, closeTo(50, 0.0001));
      expect(media.viewInsets.bottom * 812 / 852, closeTo(220, 0.0001));
      final dialog = find.text('확인 창');
      expect(MediaQuery.sizeOf(tester.element(dialog)), media.size);
      await tester.tap(find.text('닫기'));
      await tester.pumpAndSettle();
      expect(dialog, findsNothing);
      await tester.tap(find.byKey(_open_key));
      await tester.pumpAndSettle();
      expect(dialog, findsOneWidget);
    },
    variant: const TargetPlatformVariant({TargetPlatform.iOS}),
  );

  testWidgets(
    '기준 밀도를 읽지 못해도 화면을 열고 글자 배율은 1배로 적용한다',
    (tester) async {
      _mockDisplay(tester, {'reference_density': 0});
      tester.view
        ..physicalSize = const Size(900, 1950)
        ..devicePixelRatio = 3;
      tester.binding.platformDispatcher.textScaleFactorTestValue = 2;
      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();

      final media = MediaQuery.of(tester.element(find.byKey(_home_key)));
      expect(media.size, const Size(300, 650));
      expect(media.textScaler.scale(16), 16);
    },
    variant: const TargetPlatformVariant({TargetPlatform.android}),
  );
}

void _mockDisplay(WidgetTester tester, Map<String, num> metrics) {
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(_channel, (call) async {
    expect(call.method, 'getDisplayMetrics');
    return metrics;
  });
  addTearDown(() {
    messenger.setMockMethodCallHandler(_channel, null);
    tester.view.reset();
    tester.binding.platformDispatcher.clearTextScaleFactorTestValue();
  });
}

Widget _app() => CupertinoApp(
  builder: (context, child) => AppDisplayViewport(child: child!),
  home: CupertinoPageScaffold(
    key: _home_key,
    child: SafeArea(
      child: Align(
        alignment: Alignment.topLeft,
        child: Builder(
          builder: (context) => SizedBox(
            width: 120,
            height: 44,
            child: CupertinoButton(
              key: _open_key,
              padding: EdgeInsets.zero,
              onPressed: () => showCupertinoDialog<void>(
                context: context,
                builder: (context) => CupertinoAlertDialog(
                  title: const Text('확인 창'),
                  actions: [
                    CupertinoDialogAction(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('닫기'),
                    ),
                  ],
                ),
              ),
              child: const Text('열기'),
            ),
          ),
        ),
      ),
    ),
  ),
);

Rect _physicalRect(WidgetTester tester, Finder finder) {
  final ratio = tester.view.devicePixelRatio;
  return (tester.getTopLeft(finder) * ratio) &
      Size(
        (tester.getBottomRight(finder).dx - tester.getTopLeft(finder).dx) *
            ratio,
        (tester.getBottomRight(finder).dy - tester.getTopLeft(finder).dy) *
            ratio,
      );
}

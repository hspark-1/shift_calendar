// ignore_for_file: non_constant_identifier_names, constant_identifier_names

import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shift_mate/core/theme/app_appearance.dart';
import 'package:shift_mate/core/theme/app_appearance_provider.dart';
import 'package:shift_mate/core/theme/app_appearance_store.dart';
import 'package:shift_mate/core/theme/app_theme.dart';
import 'package:shift_mate/features/calendar/presentation/widgets/shift_color_selection.dart';

class _PendingStore extends AppAppearanceStore {
  final pending = Completer<bool>();
  int writes = 0;

  @override
  Future<bool> save(AppAppearance appearance) {
    writes++;
    return pending.future;
  }
}

void main() {
  test('기기 모드 3값 및 복원 실패가 시스템 모드로 안전하게 복구된다', () async {
    SharedPreferences.setMockInitialValues({});
    final store = AppAppearanceStore();
    expect(await store.load(), AppAppearance.system);
    for (final mode in AppAppearance.values) {
      expect(await store.save(mode), isTrue);
      expect(await AppAppearanceStore().load(), mode);
      expect(
        (await SharedPreferences.getInstance()).getString(
          AppAppearanceStore.key,
        ),
        mode.name,
      );
    }
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(AppAppearanceStore.key, 'invalid');
    expect(await store.load(), AppAppearance.system);
    await preferences.setInt(AppAppearanceStore.key, 2);
    expect(await store.load(), AppAppearance.system);
    final failed = AppAppearanceStore(
      preferences_loader: () async => throw StateError('unavailable'),
    );
    expect(await failed.load(), AppAppearance.system);
    expect(await failed.save(AppAppearance.dark), isFalse);
  });

  test('즉시 반영 후 저장 실패 시 복구하고 동시 선택을 중복 저장하지 않는다', () async {
    final store = _PendingStore();
    final container = ProviderContainer(
      overrides: [
        appAppearanceStoreProvider.overrideWithValue(store),
        initialAppearanceProvider.overrideWithValue(AppAppearance.light),
      ],
    );
    addTearDown(container.dispose);
    final notifier = container.read(appearanceProvider.notifier);
    final result = notifier.setAppearance(AppAppearance.dark);
    expect(container.read(appearanceProvider), AppAppearance.dark);
    expect(await notifier.setAppearance(AppAppearance.system), isFalse);
    expect(store.writes, 1);
    store.pending.complete(false);
    expect(await result, isFalse);
    expect(container.read(appearanceProvider), AppAppearance.light);
  });

  test('유효 모드만 시스템 밝기를 따라가고 고정 모드는 반대 OS에서도 유지한다', () {
    for (final brightness in Brightness.values) {
      expect(AppAppearance.system.resolve(brightness), brightness);
      expect(AppAppearance.light.resolve(brightness), Brightness.light);
      expect(AppAppearance.dark.resolve(brightness), Brightness.dark);
    }
  });

  test('두 팔레트의 글자, 선택 전경 및 다크 핵심 경계 대비와 저장 색상 계약', () {
    for (final theme in [AppTheme.light, AppTheme.dark]) {
      for (final surface in [
        theme.background_color,
        theme.surface_container_low_color,
        theme.surface_color,
        theme.surface_container_color,
        theme.surface_container_high_color,
        theme.surface_container_highest_color,
      ]) {
        expect(
          AppTheme.contrastRatio(theme.on_surface_color, surface),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          AppTheme.contrastRatio(theme.on_surface_variant_color, surface),
          greaterThanOrEqualTo(4.5),
        );
        if (theme.is_dark) {
          expect(
            AppTheme.contrastRatio(theme.primary_color, surface),
            greaterThanOrEqualTo(4.5),
          );
        }
      }
      expect(
        AppTheme.contrastRatio(theme.on_primary_color, theme.primary_color),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        AppTheme.contrastRatio(
          theme.on_error_container_color,
          theme.error_container_color,
        ),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        AppTheme.contrastRatio(
          theme.success_text_color,
          theme.success_container_color,
        ),
        greaterThanOrEqualTo(4.5),
      );
      const dark_marker = Color(0xFF000000);
      for (final base in [
        dark_marker,
        const Color(0xFF858585),
        const Color(0xFF0061A4),
        const Color(0xFFFFFFFF),
      ]) {
        for (final intensity in [0, 50, 100]) {
          final stored = calculateShiftColor(base, intensity);
          final fill = stored.withValues(alpha: 0.2);
          final effective = Color.alphaBlend(fill, theme.background_color);
          final foreground = theme.readableForegroundColor(
            fill,
            preferred_color: stored,
            canvas_color: theme.background_color,
          );
          expect(
            AppTheme.contrastRatio(
              Color.alphaBlend(foreground, effective),
              effective,
            ),
            greaterThanOrEqualTo(4.5),
          );
          expect(stored, calculateShiftColor(base, intensity));
          if (intensity == 0) expect(stored, CupertinoColors.white);
          if (intensity == 100) expect(stored, base);
        }
      }
    }
    expect(
      AppTheme.contrastRatio(
        AppTheme.dark.control_outline_color,
        AppTheme.dark.surface_color,
      ),
      greaterThanOrEqualTo(3),
    );
  });

  test('다크 화면의 바닥, 카드, 시트 순서로 표면 밝기가 높아진다', () {
    const theme = AppTheme.dark;
    expect(theme.background_color, const Color(0xFF121417));
    expect(
      theme.background_color.computeLuminance(),
      lessThan(theme.surface_color.computeLuminance()),
    );
    expect(
      theme.surface_color.computeLuminance(),
      lessThan(theme.elevated_surface_color.computeLuminance()),
    );
    expect(AppTheme.light.elevated_surface_color, AppTheme.light.surface_color);
    expect(HSLColor.fromColor(theme.primary_color).saturation, lessThan(0.5));
  });

  test('라이트와 다크에서 배경에 합성한 근무 색상의 대비로 테두리를 결정한다', () {
    for (final (theme, low_contrast, middle_contrast, high_contrast) in [
      (
        AppTheme.light,
        const Color(0xFFBEBEBE),
        const Color(0xFFA0A0A0),
        CupertinoColors.black,
      ),
      (
        AppTheme.dark,
        const Color(0xFF3E3E3E),
        const Color(0xFF5B5B5B),
        CupertinoColors.white,
      ),
    ]) {
      for (final canvas in [theme.background_color, theme.surface_color]) {
        final outline = theme.markerOutlineColor(low_contrast, canvas);
        expect(outline, theme.outline_color);
        expect(
          AppTheme.contrastRatio(outline!, canvas),
          greaterThanOrEqualTo(3),
        );
        expect(theme.markerBorderColor(low_contrast, canvas), outline);
        expect(theme.markerOutlineColor(middle_contrast, canvas), isNull);
        expect(
          theme.markerBorderColor(middle_contrast, canvas),
          middle_contrast,
        );
        expect(theme.markerOutlineColor(high_contrast, canvas), isNull);
        expect(theme.markerBorderColor(high_contrast, canvas), high_contrast);
        expect(
          theme.markerOutlineColor(
            high_contrast.withValues(alpha: 0.1),
            canvas,
          ),
          outline,
        );
      }
    }
  });

  testWidgets('Cupertino의 명시 테마가 OS보다 우선하며 고대비 헤더도 모드별 실제 색이다', (tester) async {
    final dispatcher = tester.binding.platformDispatcher;
    addTearDown(dispatcher.clearPlatformBrightnessTestValue);
    for (final brightness in Brightness.values) {
      dispatcher.platformBrightnessTestValue = brightness == Brightness.dark
          ? Brightness.light
          : Brightness.dark;
      for (final high_contrast in [false, true]) {
        await tester.pumpWidget(
          CupertinoApp(
            theme: AppTheme.themeFor(brightness, high_contrast: high_contrast),
            home: Builder(
              builder: (context) {
                final theme = AppTheme.of(context);
                final native = CupertinoTheme.of(context);
                expect(theme.brightness, brightness);
                expect(native.primaryColor, theme.primary_color);
                expect(native.primaryContrastingColor, theme.on_primary_color);
                expect(native.scaffoldBackgroundColor, theme.background_color);
                expect(
                  native.textTheme.textStyle.color,
                  theme.on_surface_color,
                );
                expect(
                  native.textTheme.pickerTextStyle.color,
                  theme.on_surface_color,
                );
                expect(
                  native.barBackgroundColor,
                  high_contrast
                      ? theme.surface_color
                      : theme.surface_color.withValues(alpha: 230 / 255),
                );
                return CupertinoPageScaffold(
                  child: Text('테마', style: theme.body_large),
                );
              },
            ),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
      }
    }
  });
}

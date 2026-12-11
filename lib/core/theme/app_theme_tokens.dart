// ignore_for_file: non_constant_identifier_names

import 'package:flutter/cupertino.dart';

import 'app_theme.dart';

/// 불변 표시 팔레트. 저장되는 사용자 색상과는 독립이다.
class AppThemeTokens {
  const AppThemeTokens(this.brightness);

  final Brightness brightness;
  bool get is_dark => brightness == Brightness.dark;

  Color get primary_color =>
      is_dark ? const Color(0xFF9ED0FF) : AppTheme.primary_color;
  Color get primary_dark_color =>
      is_dark ? primary_color : AppTheme.primary_dark_color;
  Color get on_primary_color =>
      is_dark ? const Color(0xFF002E52) : CupertinoColors.white;
  Color get background_color =>
      is_dark ? AppTheme.dark_background_color : AppTheme.background_color;
  Color get surface_color =>
      is_dark ? AppTheme.dark_surface_color : AppTheme.surface_color;
  Color get surface_container_low_color =>
      is_dark ? const Color(0xFF181B24) : AppTheme.surface_container_low_color;
  Color get surface_container_color =>
      is_dark ? const Color(0xFF252A34) : AppTheme.surface_container_color;
  Color get surface_container_high_color =>
      is_dark ? const Color(0xFF2D333E) : AppTheme.surface_container_high_color;
  Color get surface_container_highest_color => is_dark
      ? const Color(0xFF363D49)
      : AppTheme.surface_container_highest_color;
  Color get on_surface_color =>
      is_dark ? const Color(0xFFE8EAF0) : AppTheme.on_surface_color;
  Color get on_surface_variant_color =>
      is_dark ? const Color(0xFFB7BEC9) : AppTheme.on_surface_variant_color;
  Color get outline_color =>
      is_dark ? const Color(0xFFA1A8B5) : AppTheme.outline_color;
  Color get outline_variant_color =>
      is_dark ? const Color(0xFF535C6C) : AppTheme.outline_variant_color;
  Color get control_outline_color =>
      is_dark ? outline_color : outline_variant_color;
  Color get accent_red_color =>
      is_dark ? const Color(0xFFFFB4AB) : AppTheme.accent_red_color;
  Color get calendar_today_holiday_color =>
      is_dark ? accent_red_color : AppTheme.calendar_today_holiday_color;
  Color get error_text_color =>
      is_dark ? accent_red_color : AppTheme.error_text_color;
  Color get error_container_color =>
      is_dark ? const Color(0xFF572422) : const Color(0xFFFFDAD6);
  Color get on_error_container_color =>
      is_dark ? const Color(0xFFFFD2CD) : const Color(0xFF93000A);
  Color get on_error_color =>
      is_dark ? const Color(0xFF580F0B) : CupertinoColors.white;
  Color get primary_container_color =>
      is_dark ? const Color(0xFF243D56) : const Color(0xFFD1E4FF);
  Color get success_container_color =>
      is_dark ? const Color(0xFF203D2D) : const Color(0xFFE7F4EC);
  Color get success_text_color =>
      is_dark ? const Color(0xFF9FDFB6) : const Color(0xFF17623C);
  Color get info_container_color =>
      is_dark ? const Color(0xFF25374A) : const Color(0xFFEAF3FB);
  Color get shadow_color => CupertinoColors.black;

  /// 사용자 색 자체 대신 표시 경계로 대비를 보완한다.
  Color markerBorderColor(Color color, Color canvas_color) {
    final composed = Color.alphaBlend(color, canvas_color);
    return !is_dark || AppTheme.contrastRatio(composed, canvas_color) >= 3
        ? color
        : outline_color;
  }

  Color? markerOutlineColor(Color color, Color canvas_color) {
    final composed = Color.alphaBlend(color, canvas_color);
    return is_dark && AppTheme.contrastRatio(composed, canvas_color) < 3
        ? outline_color
        : null;
  }

  TextStyle get heading_large =>
      AppTheme.heading_large.copyWith(color: on_surface_color);
  TextStyle get heading_medium =>
      AppTheme.heading_medium.copyWith(color: on_surface_color);
  TextStyle get heading_small =>
      AppTheme.heading_small.copyWith(color: on_surface_color);
  TextStyle get body_large =>
      AppTheme.body_large.copyWith(color: on_surface_color);
  TextStyle get body_medium =>
      AppTheme.body_medium.copyWith(color: on_surface_color);
  TextStyle get body_small =>
      AppTheme.body_small.copyWith(color: on_surface_variant_color);

  BorderSide get subtle_border =>
      BorderSide(color: outline_variant_color, width: 1);

  BoxDecoration cardDecoration({
    Color? color,
    double radius = AppTheme.card_radius,
  }) => BoxDecoration(
    color: color ?? surface_color,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: outline_variant_color, width: 1),
  );

  /// 색상 데이터 자체를 변경하지 않고 실제 합성 배경에 맞는 전경색을 선택한다.
  Color readableForegroundColor(
    Color background_color, {
    Color? preferred_color,
    Color? canvas_color,
    double minimum_contrast_ratio = 4.5,
  }) => AppTheme.readableForegroundColor(
    background_color,
    preferred_color: preferred_color,
    canvas_color: canvas_color ?? surface_color,
    minimum_contrast_ratio: minimum_contrast_ratio,
  );
}

// ignore_for_file: non_constant_identifier_names

import 'package:flutter/foundation.dart';

/// 플랫폼별로 출시한 기능만 허용한다. OS 버전/권한은 각 기능에서 확인한다.
class PlatformCapabilities {
  PlatformCapabilities._();

  static bool get _is_ios =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  static bool get home_screen_widgets => _is_ios;
  static bool get system_alarms => _is_ios;
}

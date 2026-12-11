import 'package:flutter/cupertino.dart';

/// 기기 단위 화면 표시 선호. 시스템 밝기 자체는 저장하지 않는다.
enum AppAppearance {
  system('시스템 설정 따르기'),
  light('라이트'),
  dark('다크');

  const AppAppearance(this.label);

  final String label;

  Brightness resolve(Brightness system) => switch (this) {
    AppAppearance.system => system,
    AppAppearance.light => Brightness.light,
    AppAppearance.dark => Brightness.dark,
  };

  static AppAppearance fromStorage(String? value) {
    return AppAppearance.values.firstWhere(
      (mode) => mode.name == value,
      orElse: () => AppAppearance.system,
    );
  }
}

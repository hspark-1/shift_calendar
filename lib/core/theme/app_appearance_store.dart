// ignore_for_file: non_constant_identifier_names, constant_identifier_names

import 'package:shared_preferences/shared_preferences.dart';

import 'app_appearance.dart';

/// 계정 토큰/서버 설정과 분리된 로컬 외관 저장소.
class AppAppearanceStore {
  AppAppearanceStore({Future<SharedPreferences> Function()? preferences_loader})
    : _preferences_loader = preferences_loader ?? SharedPreferences.getInstance;

  static const key = 'app_appearance_v1';
  final Future<SharedPreferences> Function() _preferences_loader;

  Future<AppAppearance> load() async {
    try {
      final preferences = await _preferences_loader();
      return AppAppearance.fromStorage(preferences.getString(key));
    } on Object {
      return AppAppearance.system;
    }
  }

  Future<bool> save(AppAppearance appearance) async {
    SharedPreferences? preferences;
    try {
      preferences = await _preferences_loader();
      if (await preferences.setString(key, appearance.name)) return true;
    } on Object {
      // 실패 결과는 호출자가 기존 표시 모드로 복원하도록 전달한다.
    }
    // SharedPreferences는 저장 결과와 무관하게 메모리 캐시부터 갱신한다.
    // 실패 시 실제 기기 값으로 다시 읽어 캐시를 되돌린다.
    try {
      await preferences?.reload();
    } on Object {
      // 기기 저장소가 복구되면 다음 시작에서 다시 읽는다.
    }
    return false;
  }
}

// ignore_for_file: non_constant_identifier_names

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

typedef FriendCalendarShiftPreference = ({
  bool enabled,
  bool is_loading,
  bool is_saving,
});

final friendCalendarShiftPreferenceProvider =
    StateNotifierProvider.family<
      FriendCalendarShiftPreferenceNotifier,
      FriendCalendarShiftPreference,
      String
    >((ref, account_id) => FriendCalendarShiftPreferenceNotifier(account_id));

class FriendCalendarShiftPreferenceNotifier
    extends StateNotifier<FriendCalendarShiftPreference> {
  FriendCalendarShiftPreferenceNotifier(
    String account_id, {
    Future<SharedPreferences> Function()? preferences_loader,
  }) : _key = 'friend_calendar_show_own_shifts_v1_$account_id',
       _preferences_loader =
           preferences_loader ?? SharedPreferences.getInstance,
       super((enabled: false, is_loading: true, is_saving: false)) {
    unawaited(_load());
  }

  final String _key;
  final Future<SharedPreferences> Function() _preferences_loader;

  Future<void> _load() async {
    var enabled = false;
    try {
      final preferences = await _preferences_loader();
      enabled = preferences.getBool(_key) ?? false;
    } on Object {
      // 부재나 손상, 읽기 실패에서는 기본값을 적용한다.
    }
    if (mounted) {
      state = (enabled: enabled, is_loading: false, is_saving: false);
    }
  }

  Future<bool> setEnabled(bool enabled) async {
    if (state.is_loading || state.is_saving || state.enabled == enabled) {
      return true;
    }
    final previous = state;
    state = (enabled: enabled, is_loading: false, is_saving: true);
    SharedPreferences? preferences;
    try {
      preferences = await _preferences_loader();
      if (await preferences.setBool(_key, enabled)) {
        if (mounted) {
          state = (enabled: enabled, is_loading: false, is_saving: false);
        }
        return true;
      }
    } on Object {
      // 저장 실패는 이전 선택으로 복원한 뒤 호출자에게 전달한다.
    }
    try {
      await preferences?.reload();
    } on Object {
      // 저장소가 다시 열릴 때 디스크 값을 복원한다.
    }
    if (mounted) state = previous;
    return false;
  }
}

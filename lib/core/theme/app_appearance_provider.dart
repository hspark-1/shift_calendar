// ignore_for_file: non_constant_identifier_names

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_appearance.dart';
import 'app_appearance_store.dart';

final appAppearanceStoreProvider = Provider<AppAppearanceStore>(
  (_) => AppAppearanceStore(),
);

/// main에서 첫 프레임 이전에 복원한 기기 설정을 주입한다.
final initialAppearanceProvider = Provider<AppAppearance>(
  (_) => AppAppearance.system,
);

final appearanceProvider =
    StateNotifierProvider<AppearanceNotifier, AppAppearance>(
      (ref) => AppearanceNotifier(
        ref.watch(initialAppearanceProvider),
        ref.watch(appAppearanceStoreProvider),
      ),
    );

class AppearanceNotifier extends StateNotifier<AppAppearance> {
  AppearanceNotifier(super.state, this._store);

  final AppAppearanceStore _store;
  bool _saving = false;

  /// 이전 요청이 완료될 때까지 추가 저장을 거부한다. 실패 시 기존 외관을 복원한다.
  Future<bool> setAppearance(AppAppearance appearance) async {
    if (_saving) return false;
    if (state == appearance) return true;
    final previous = state;
    _saving = true;
    state = appearance;
    try {
      final saved = await _store.save(appearance);
      if (!saved && mounted) state = previous;
      return saved;
    } on Object {
      if (mounted) state = previous;
      return false;
    } finally {
      _saving = false;
    }
  }
}

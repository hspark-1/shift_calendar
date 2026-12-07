// ignore_for_file: non_constant_identifier_names

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../network/account_request_scope.dart';
import 'push_preference_remote_datasource.dart';
import 'push_preferences.dart';

/// One instance per authenticated, profile-complete session. The screen shows
/// the latest local intent immediately; writes continue independently of it.
class PushPreferenceController extends StateNotifier<PushPreferenceState> {
  final PushPreferenceRemoteDataSource _remote;
  final AccountRequestScope? _scope;
  Future<void>? _read_in_flight;
  Future<void>? _write_tail;
  int _intent_revision = 0;

  PushPreferenceController(this._remote, {required String? user_id})
    : _scope = user_id == null ? null : AccountRequestScope(user_id),
      super(const PushPreferenceState());

  bool get _active =>
      mounted && _scope != null && !_scope.cancel_token.isCancelled;

  bool _isCurrentRead(int revision) => _active && revision == _intent_revision;

  Future<void> refresh() {
    if (!_active) return Future.value();
    // A resume/entry GET while writes are queued could fetch a stale value.
    // Skip that read; a later normal refresh will read the server again.
    final pending = _write_tail ?? _read_in_flight;
    if (pending != null) return pending;
    final revision = _intent_revision;
    late final Future<void> future;
    future =
        Future<void>.microtask(() async {
          if (_isCurrentRead(revision)) await _fetch(revision);
        }).whenComplete(() {
          if (identical(_read_in_flight, future)) _read_in_flight = null;
        });
    _read_in_flight = future;
    return future;
  }

  /// Update the switch synchronously. Each distinct intent is sent in order in
  /// the background, without using its response (success or failure) as UI state.
  Future<void> setEnabled(bool enabled) {
    if (!_active ||
        !state.can_change ||
        state.preference!.push_enabled == enabled) {
      return Future.value();
    }
    _intent_revision++;
    _read_in_flight = null;

    final previous = _write_tail ?? Future<void>.value();
    late final Future<void> future;
    future = previous
        .then((_) async {
          if (!_active) return;
          try {
            await _remote.setPreference(_scope!, enabled);
          } catch (error) {
            if (_active) {
              debugPrint('푸시 설정 전송 실패: ${error.runtimeType}');
            }
          }
        })
        .whenComplete(() {
          if (identical(_write_tail, future)) _write_tail = null;
        });
    _write_tail = future;
    state = PushPreferenceState(
      phase: PushPreferencePhase.ready,
      // This is a local intent, not a server-confirmed timestamp.
      preference: PushPreference(push_enabled: enabled, updated_at: null),
    );
    return future;
  }

  Future<void> _fetch(int revision) async {
    final previous = state.preference;
    state = PushPreferenceState(
      phase: PushPreferencePhase.loading,
      preference: previous,
    );
    try {
      final result = await _remote.getPreference(_scope!);
      if (_isCurrentRead(revision)) {
        state = PushPreferenceState(
          phase: PushPreferencePhase.ready,
          preference: result,
        );
      }
    } catch (error) {
      if (!_isCurrentRead(revision)) return;
      if (error is PushPreferenceFailure &&
          error.kind == PushPreferenceFailureKind.unsupported) {
        state = PushPreferenceState(
          phase: PushPreferencePhase.unsupported,
          preference: previous,
          message: '현재 서버에서 지원하지 않아요.',
        );
      } else {
        state = PushPreferenceState(
          phase: PushPreferencePhase.failed,
          preference: previous,
          message: '설정을 확인하지 못했어요.',
        );
      }
    }
  }

  @override
  void dispose() {
    _scope?.cancel();
    super.dispose();
  }
}

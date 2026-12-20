// ignore_for_file: constant_identifier_names, non_constant_identifier_names

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/network/api_client.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import '../data/api_invitation_repository.dart';
import '../data/invitation_links.dart';
import '../data/invitation_store.dart';
import '../data/mock_invitation_repository.dart';
import '../domain/invitation.dart';

const invitation_mock_enabled =
    kDebugMode && bool.fromEnvironment('INVITATION_MOCK_ENABLED');

final invitationRepositoryProvider = Provider<InvitationRepository?>((ref) {
  if (invitation_mock_enabled) return MockInvitationRepository();
  if (!kDebugMode || ApiConstants.base_url == ApiConstants.base_url_dev) {
    return ApiInvitationRepository(ref.watch(dioProvider));
  }
  return null;
});

final invitationLinkStreamProvider = Provider<Stream<String>>(
  (ref) => platformInvitationLinks(),
);

final invitationLinkParserProvider = Provider<InvitationLinkParser>(
  (ref) => InvitationLinkParser(
    https_host: invitation_web_host,
    kakao_app_key: AppConstants.kakao_native_app_key,
  ),
);

final invitationStoreProvider = Provider<InvitationStore>((ref) {
  if (!kDebugMode) {
    return const InvitationStore(storage_key: 'production_pending_invite_v1');
  }
  return InvitationStore(
    storage_key: ref.watch(invitationRepositoryProvider)?.is_mock == false
        ? 'stage_pending_invite_v1'
        : 'stage_mock_pending_invite_v1',
  );
});

final invitationInboxProvider =
    StateNotifierProvider<InvitationInbox, PendingInvitation?>((ref) {
      final repository = ref.watch(invitationRepositoryProvider);
      final inbox = InvitationInbox(
        ref.watch(invitationStoreProvider),
        accepts_token: repository?.is_mock == false
            ? isIssuedInvitationToken
            : (token) => token.startsWith(MockInvitationRepository.prefix),
      );
      ref.listen<AuthState>(
        authProvider,
        (_, next) => inbox.updateAccount(next),
        fireImmediately: true,
      );
      return inbox;
    });

class InvitationInbox extends StateNotifier<PendingInvitation?> {
  InvitationInbox(this._store, {required bool Function(String) accepts_token})
    : _accepts_token = accepts_token,
      super(null) {
    unawaited(_enqueue(_restore));
  }

  static const _max_age = Duration(days: 1);

  final InvitationStore _store;
  final bool Function(String) _accepts_token;
  Future<void> _tail = Future.value();
  bool _auth_resolved = false;
  String? _account_id;
  PendingInvitation? _active;

  bool _expired(PendingInvitation invitation) {
    final age = DateTime.now().difference(invitation.received_at);
    return age >= _max_age || age.isNegative;
  }

  Future<void> _enqueue(Future<void> Function() operation) =>
      _tail = _tail.then((_) async {
        if (!mounted) return;
        try {
          await operation();
        } catch (_) {
          debugPrint('invitation_storage_unavailable');
        }
      });

  Future<void> _restore() async {
    final saved = await _store.read();
    if (!mounted || saved == null) return;
    await _setPending(_forCurrentAccount(saved));
  }

  PendingInvitation? _forCurrentAccount(PendingInvitation invitation) {
    if (_expired(invitation) || !_accepts_token(invitation.token)) return null;
    final account_id = _account_id;
    if (!_auth_resolved) return invitation;
    if (invitation.account_id != null && invitation.account_id != account_id) {
      return null;
    }
    return account_id == null || invitation.account_id == account_id
        ? invitation
        : invitation.forAccount(account_id);
  }

  void updateAccount(AuthState auth_state) {
    if (auth_state.status == AuthStatus.initial) return;
    final next_id = auth_state.status == AuthStatus.authenticated
        ? auth_state.user?.id
        : null;
    if (_auth_resolved && next_id == _account_id) return;
    final previous_id = _account_id;
    _account_id = next_id;
    _auth_resolved = true;
    unawaited(
      _enqueue(() async {
        final pending = state;
        if (pending == null) return;
        if (previous_id != null && pending.account_id == previous_id) {
          await _setPending(null);
        } else {
          final current = _forCurrentAccount(pending);
          if (!identical(current, pending)) await _setPending(current);
        }
      }),
    );
  }

  Future<void> receive(String token) {
    if (!_accepts_token(token)) return Future.value();
    final captured_account = _account_id;
    final received_at = DateTime.now();
    return _enqueue(() async {
      if (captured_account != null && captured_account != _account_id) return;
      if (_active?.token == token || state?.token == token) return;
      final pending = _forCurrentAccount(
        PendingInvitation(
          token: token,
          received_at: received_at,
          account_id: captured_account,
        ),
      );
      if (pending != null) await _setPending(pending);
    });
  }

  PendingInvitation? claim(String account_id) {
    final pending = state;
    if (_active != null ||
        pending == null ||
        pending.account_id != account_id) {
      return null;
    }
    if (_expired(pending)) {
      unawaited(discard(pending));
      return null;
    }
    return _active = pending;
  }

  Future<void> discard(PendingInvitation invitation) => _enqueue(() async {
    if (identical(_active, invitation)) _active = null;
    if (identical(state, invitation)) await _setPending(null);
  });

  Future<void> clearStored(PendingInvitation invitation) => _enqueue(() async {
    if (identical(state, invitation)) await _setPending(null);
  });

  Future<void> _setPending(PendingInvitation? invitation) {
    state = invitation;
    return _store.write(invitation);
  }
}

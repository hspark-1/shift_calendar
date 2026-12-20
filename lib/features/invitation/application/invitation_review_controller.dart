// ignore_for_file: non_constant_identifier_names

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/account_request_scope.dart';
import '../domain/invitation.dart';
import 'invitation_inbox.dart';

class InvitationReview {
  InvitationReview({required this.token, required this.scope});

  final String token;
  final AccountRequestScope scope;
}

class InvitationReviewState {
  const InvitationReviewState({
    this.details,
    this.failure,
    this.busy = false,
    this.cooldown = false,
  });

  final InvitationDetails? details;
  final InvitationFailureReason? failure;
  final bool busy;
  final bool cooldown;

  bool get is_terminal_failure => switch (failure) {
    InvitationFailureReason.temporary ||
    InvitationFailureReason.rateLimited ||
    null => false,
    _ => true,
  };
}

final invitationReviewProvider = StateNotifierProvider.autoDispose
    .family<
      InvitationReviewController,
      InvitationReviewState,
      InvitationReview
    >((ref, review) {
      return InvitationReviewController(
        ref.watch(invitationRepositoryProvider)!,
        review,
      );
    });

class InvitationReviewController extends StateNotifier<InvitationReviewState> {
  InvitationReviewController(this._repository, this._review)
    : super(const InvitationReviewState(busy: true)) {
    unawaited(_run());
  }

  final InvitationRepository _repository;
  final InvitationReview _review;
  Timer? _retry_timer;

  bool get _is_active => mounted && !_review.scope.cancel_token.isCancelled;

  Future<void> refresh() async {
    if (!_is_active ||
        state.busy ||
        state.cooldown ||
        state.is_terminal_failure) {
      return;
    }
    await _run();
  }

  Future<void> submit() async {
    final details = state.details;
    if (!_is_active ||
        state.busy ||
        state.failure != null ||
        details?.status != InvitationStatus.available) {
      return;
    }
    await _run(details);
  }

  Future<void> _run([InvitationDetails? submission]) async {
    state = InvitationReviewState(busy: true, details: state.details);
    try {
      final details = submission == null
          ? await _repository.resolve(_review.token, _review.scope)
          : await _repository.redeem(_review.token, submission, _review.scope);
      if (_is_active) state = InvitationReviewState(details: details);
    } on InvitationFailure catch (error) {
      if (!_is_active) return;
      final retry_after = error.retry_after;
      final cooldown = retry_after != null && retry_after > Duration.zero;
      state = InvitationReviewState(failure: error.reason, cooldown: cooldown);
      if (cooldown) {
        _retry_timer?.cancel();
        _retry_timer = Timer(retry_after, () {
          if (_is_active) state = InvitationReviewState(failure: error.reason);
        });
      }
    } catch (_) {
      if (_is_active) {
        state = const InvitationReviewState(
          failure: InvitationFailureReason.temporary,
        );
      }
    }
  }

  @override
  void dispose() {
    _retry_timer?.cancel();
    super.dispose();
  }
}

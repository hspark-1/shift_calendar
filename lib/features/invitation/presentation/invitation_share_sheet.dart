// ignore_for_file: non_constant_identifier_names

import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/account_request_scope.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import '../application/invitation_inbox.dart';
import '../data/kakao_invitation_share.dart';
import '../domain/invitation.dart';

final kakaoInvitationShareProvider = Provider<KakaoInvitationShare>(
  (ref) => KakaoInvitationShare.forEnvironment(
    is_mock: ref.watch(invitationRepositoryProvider)?.is_mock == true,
  ),
);

enum InvitationMethod { existing, kakao }

Future<InvitationMethod?> chooseInvitationMethod(
  BuildContext context, {
  required String title,
  required String existing_label,
  required String kakao_label,
}) => showCupertinoModalPopup<InvitationMethod>(
  context: context,
  builder: (context) => CupertinoActionSheet(
    title: Text(title),
    actions: [
      CupertinoActionSheetAction(
        onPressed: () => Navigator.of(context).pop(InvitationMethod.existing),
        child: Text(existing_label),
      ),
      CupertinoActionSheetAction(
        onPressed: () => Navigator.of(context).pop(InvitationMethod.kakao),
        child: Text(kakao_label),
      ),
    ],
    cancelButton: CupertinoActionSheetAction(
      onPressed: () => Navigator.of(context).pop(),
      child: const Text('취소'),
    ),
  ),
);

Future<void> showInvitationShare(
  BuildContext context,
  InvitationShareTarget target,
) => showCupertinoModalPopup<void>(
  context: context,
  barrierDismissible: false,
  builder: (_) => _InvitationShareSheet(target: target),
);

class _InvitationShareSheet extends ConsumerStatefulWidget {
  const _InvitationShareSheet({required this.target});

  final InvitationShareTarget target;

  @override
  ConsumerState<_InvitationShareSheet> createState() =>
      _InvitationShareSheetState();
}

class _InvitationShareSheetState extends ConsumerState<_InvitationShareSheet> {
  AccountRequestScope? _scope;
  InvitationSharePayload? _issued;
  Timer? _retry_timer;
  bool _busy = true;
  InvitationFailureReason? _failure;
  bool _in_flight = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _share();
    });
  }

  @override
  void dispose() {
    _retry_timer?.cancel();
    _scope?.cancel();
    super.dispose();
  }

  Future<void> _share() async {
    if (_in_flight || _retry_timer?.isActive == true) return;
    final auth = ref.read(authProvider);
    final user_id = auth.user?.id;
    final repository = ref.read(invitationRepositoryProvider);
    final service = ref.read(kakaoInvitationShareProvider);
    if (auth.status != AuthStatus.authenticated ||
        auth.requires_profile_setup ||
        user_id == null ||
        repository == null ||
        !service.isConfigured(widget.target.kind)) {
      _showFailure();
      return;
    }

    setState(() {
      _busy = true;
      _failure = null;
    });
    final scope = AccountRequestScope(user_id);
    _scope = scope;
    _in_flight = true;
    try {
      final payload = _issued ?? await repository.create(widget.target, scope);
      if (!mounted || scope.cancel_token.isCancelled) return;
      _issued = payload;
      final outcome = await service.share(payload, scope);
      if (!mounted || scope.cancel_token.isCancelled) return;
      if (outcome != InvitationShareOutcome.previewed) {
        Navigator.of(context).pop();
        return;
      }
      setState(() => _busy = false);
    } on InvitationFailure catch (error) {
      if (mounted && !scope.cancel_token.isCancelled) {
        final retry_after = error.retry_after;
        if (retry_after != null && retry_after > Duration.zero) {
          _retry_timer = Timer(retry_after, () {
            if (mounted) setState(() => _retry_timer = null);
          });
        }
        _showFailure(error.reason);
      }
    } catch (_) {
      if (mounted && !scope.cancel_token.isCancelled) _showFailure();
    } finally {
      _in_flight = false;
    }
  }

  void _showFailure([
    InvitationFailureReason reason = InvitationFailureReason.temporary,
  ]) => setState(() {
    _busy = false;
    _failure = reason;
  });

  @override
  Widget build(BuildContext context) {
    final waiting_to_retry = _retry_timer?.isActive == true;
    ref.listen<AuthState>(authProvider, (_, current) {
      final scope = _scope;
      if (scope != null &&
          (current.user?.id != scope.user_id ||
              current.status != AuthStatus.authenticated ||
              current.requires_profile_setup)) {
        scope.cancel();
        _issued = null;
        if (ModalRoute.of(context)?.isCurrent == true) {
          Navigator.of(context).pop();
        }
      }
    });

    return PopScope<void>(
      onPopInvokedWithResult: (did_pop, _) {
        if (did_pop) _scope?.cancel();
      },
      child: CupertinoActionSheet(
        title: const Text('카카오톡으로 초대'),
        message: _busy
            ? Semantics(
                label: '초대 공유를 준비하고 있어요',
                liveRegion: true,
                child: const CupertinoActivityIndicator(),
              )
            : Semantics(
                liveRegion: true,
                child: Text(
                  waiting_to_retry
                      ? '요청이 많아요. 잠시 후 다시 시도해주세요.'
                      : switch (_failure) {
                          InvitationFailureReason.disabled =>
                            '지금은 카카오톡 초대를 사용할 수 없어요.',
                          null => '모의 공유를 확인했어요.',
                          _ => '초대를 준비하지 못했어요.',
                        },
                ),
              ),
        actions: [
          if (_failure != null &&
              _failure != InvitationFailureReason.disabled &&
              !waiting_to_retry)
            CupertinoActionSheetAction(
              onPressed: _share,
              child: const Text('다시 시도'),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () {
            _scope?.cancel();
            Navigator.of(context).pop();
          },
          child: const Padding(
            padding: EdgeInsets.symmetric(vertical: AppTheme.spacing_xs),
            child: Text('닫기'),
          ),
        ),
      ),
    );
  }
}

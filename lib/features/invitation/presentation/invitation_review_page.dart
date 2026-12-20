// ignore_for_file: non_constant_identifier_names

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/profile_image.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import '../../friend/presentation/providers/friend_provider.dart';
import '../../friend/presentation/widgets/add_friend_modal.dart';
import '../application/invitation_inbox.dart';
import '../application/invitation_review_controller.dart';
import '../domain/invitation.dart';

class InvitationReviewPage extends ConsumerWidget {
  const InvitationReviewPage({
    super.key,
    required this.review,
    required this.onResolved,
  });

  final InvitationReview review;
  final VoidCallback onResolved;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(authProvider);
    if (account.status != AuthStatus.authenticated ||
        account.requires_profile_setup ||
        account.user?.id != review.scope.user_id) {
      review.scope.cancel();
      return const SizedBox.shrink();
    }
    final provider = invitationReviewProvider(review);
    final state = ref.watch(provider);
    final details = state.details;
    final theme = AppTheme.of(context);
    final is_mock = ref.watch(invitationRepositoryProvider)!.is_mock;
    final controller = ref.read(provider.notifier);
    ref.listen(provider, (previous, next) {
      if (next.is_terminal_failure) onResolved();
      if (previous?.details?.status != InvitationStatus.available ||
          next.busy ||
          next.details?.status == InvitationStatus.available ||
          next.details == null) {
        return;
      }
      onResolved();
      if (is_mock) return;
      if (next.details?.status == InvitationStatus.groupJoined &&
          ModalRoute.of(context)?.isCurrent == true) {
        Navigator.of(context).pop(next.details);
      } else if (next.details?.status == InvitationStatus.friendRequestSent) {
        ref.read(friendRequestsProvider.notifier).loadSentRequests();
      }
    });
    final is_group = details?.kind == InvitationKind.group;
    final can_close = !state.busy || details == null;
    final on_close = can_close ? () => Navigator.of(context).pop() : null;
    final action = state.busy || state.failure != null || details == null
        ? null
        : _buildAction(context, details, is_mock, controller.submit);
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (is_mock)
          Padding(
            padding: const EdgeInsets.only(bottom: AppTheme.spacing_md),
            child: Text(
              '모의 초대',
              style: theme.body_small,
              textAlign: TextAlign.center,
            ),
          ),
        if (details != null) ...[
          if (is_group)
            _GroupInvitationSummary(details: details)
          else
            FriendModalProfile(
              name: details.name,
              image_url: details.image_url,
              phone_last4: details.phone_last4,
              status: _statusMessage(details.status),
            ),
          if (state.busy || state.failure != null || action != null)
            const SizedBox(height: AppTheme.spacing_lg),
        ],
        if (state.busy)
          Center(
            child: Semantics(
              label: '초대를 확인하고 있어요',
              liveRegion: true,
              child: const CupertinoActivityIndicator(),
            ),
          )
        else if (state.failure case final failure?) ...[
          Semantics(
            liveRegion: true,
            child: Text(
              _failureMessage(failure),
              style: theme.body_medium,
              textAlign: TextAlign.center,
            ),
          ),
          if (!state.is_terminal_failure) ...[
            const SizedBox(height: AppTheme.spacing_md),
            FriendModalPrimaryButton(
              label: state.cooldown ? '잠시 기다려주세요' : '상태 다시 확인',
              on_pressed: state.cooldown ? null : controller.refresh,
            ),
          ],
        ] else if (action != null)
          action,
      ],
    );
    return PopScope<InvitationDetails>(
      canPop: can_close,
      child: _CenteredInvitationReview(
        title: switch (details?.kind) {
          InvitationKind.friend => '친구 추가',
          InvitationKind.group => '그룹 초대',
          null => '초대 확인',
        },
        on_close: on_close,
        child: content,
      ),
    );
  }

  Widget? _buildAction(
    BuildContext context,
    InvitationDetails details,
    bool is_mock,
    VoidCallback submit,
  ) {
    final is_group = details.kind == InvitationKind.group;
    if (is_group && !is_mock && !AppConstants.group_api_enabled) {
      return const Text(
        '이 빌드에서는 그룹 초대를 사용할 수 없어요.',
        textAlign: TextAlign.center,
      );
    }

    if (details.status == InvitationStatus.available) {
      return FriendModalPrimaryButton(
        label: is_group ? '그룹 참여하기' : '친구 요청 보내기',
        on_pressed: submit,
      );
    }

    final destination = switch (details.status) {
      InvitationStatus.friendRequestReceived => '받은 요청 확인',
      InvitationStatus.alreadyFriends => '친구 캘린더 열기',
      InvitationStatus.groupJoined => '그룹 캘린더 열기',
      InvitationStatus.groupDirectInvitationPending => '받은 그룹 초대 확인',
      _ => null,
    };
    final action = destination == null || is_mock
        ? null
        : FriendModalPrimaryButton(
            label: destination,
            on_pressed: () => Navigator.of(context).pop(details),
          );
    if (!is_group) return action;
    final theme = AppTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          liveRegion: true,
          child: Text(
            _statusMessage(details.status) ?? '',
            textAlign: TextAlign.center,
            style: theme.body_medium.copyWith(
              color: theme.on_surface_variant_color,
            ),
          ),
        ),
        if (action != null) ...[
          const SizedBox(height: AppTheme.spacing_md),
          action,
        ],
      ],
    );
  }

  String? _statusMessage(InvitationStatus status) => switch (status) {
    InvitationStatus.friendRequestSent => '친구 요청을 보냈어요.',
    InvitationStatus.friendRequestReceived => '이미 받은 친구 요청이 있어요.',
    InvitationStatus.alreadyFriends =>
      FriendModalProfile.already_friends_message,
    InvitationStatus.selfInvite => '내가 보낸 친구 초대예요.',
    InvitationStatus.blocked => '이 친구 초대를 사용할 수 없어요.',
    InvitationStatus.groupJoined => '그룹에 참여했어요.',
    InvitationStatus.groupApprovalPending => '그룹 가입 승인을 기다리고 있어요.',
    InvitationStatus.groupDirectInvitationPending => '이미 받은 그룹 초대가 있어요.',
    InvitationStatus.available => null,
  };

  String _failureMessage(InvitationFailureReason failure) => switch (failure) {
    InvitationFailureReason.disabled => '지금은 카카오톡 초대를 사용할 수 없어요.',
    InvitationFailureReason.expired => '초대가 만료됐어요. 새 링크를 요청해주세요.',
    InvitationFailureReason.memberLimit => '그룹 인원이 가득 찼어요.',
    InvitationFailureReason.permissionDenied => '이 초대를 사용할 권한이 없어요.',
    InvitationFailureReason.rateLimited => '요청이 많아요. 잠시 후 다시 확인해주세요.',
    InvitationFailureReason.temporary => '초대 상태를 확인하지 못했어요. 다시 확인해주세요.',
    _ => '이 초대 링크를 사용할 수 없어요.',
  };
}

class _CenteredInvitationReview extends StatelessWidget {
  const _CenteredInvitationReview({
    required this.title,
    required this.on_close,
    required this.child,
  });

  final String title;
  final VoidCallback? on_close;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = AppTheme.of(context);
    return SafeArea(
      minimum: AppTheme.card_insets,
      child: Center(
        child: Container(
          key: const ValueKey('invitation-review-card'),
          constraints: const BoxConstraints(maxWidth: 360),
          width: double.infinity,
          decoration: theme.cardDecoration(color: theme.elevated_surface_color),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FriendModalHeader(title: title, on_close: on_close),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppTheme.spacing_md,
                    AppTheme.spacing_sm,
                    AppTheme.spacing_md,
                    AppTheme.spacing_lg,
                  ),
                  child: child,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GroupInvitationSummary extends StatelessWidget {
  const _GroupInvitationSummary({required this.details});

  final InvitationDetails details;

  @override
  Widget build(BuildContext context) {
    final theme = AppTheme.of(context);
    final supporting_style = theme.body_medium.copyWith(
      color: theme.on_surface_variant_color,
    );
    final inviter = details.inviter_name;
    final member_count = details.member_count;
    final description = details.description;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: ExcludeSemantics(
            child: SizedBox.square(
              dimension: 64,
              child: ClipOval(
                child: ColoredBox(
                  color: theme.surface_container_high_color,
                  child: ProfileImage(
                    image_url: details.image_url ?? '',
                    fallback: Icon(
                      CupertinoIcons.group,
                      color: theme.primary_color,
                      size: 30,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Semantics(
          header: true,
          child: Text(
            details.name,
            textAlign: TextAlign.center,
            style: theme.heading_small,
          ),
        ),
        if (inviter != null || member_count != null) ...[
          const SizedBox(height: AppTheme.spacing_xs),
          if (inviter != null)
            Text(
              '초대한 사람 $inviter',
              textAlign: TextAlign.center,
              style: supporting_style,
            ),
          if (member_count != null)
            Text(
              '구성원 $member_count명',
              textAlign: TextAlign.center,
              style: supporting_style,
            ),
        ],
        if (description != null) ...[
          const SizedBox(height: AppTheme.spacing_sm),
          Text(
            description,
            textAlign: TextAlign.center,
            style: theme.body_medium,
          ),
        ],
      ],
    );
  }
}

// ignore_for_file: non_constant_identifier_names

import '../../../core/network/account_request_scope.dart';
import '../domain/invitation.dart';

class MockInvitationRepository implements InvitationRepository {
  static const prefix = 'sm-mock-';

  final _redeemed = <(String, String), InvitationDetails>{};
  final _temporary_failure_seen = <(String, String)>{};

  @override
  bool get is_mock => true;

  @override
  Future<InvitationDetails> resolve(
    String token,
    AccountRequestScope scope,
  ) async {
    final identity = (scope.user_id, token);
    final redeemed = _redeemed[identity];
    if (redeemed != null) return redeemed;

    return switch (token) {
      '${prefix}friend' => _friend(InvitationStatus.available),
      '${prefix}friend-sent' => _friend(InvitationStatus.friendRequestSent),
      '${prefix}friend-received' => _friend(
        InvitationStatus.friendRequestReceived,
      ),
      '${prefix}friend-existing' => _friend(InvitationStatus.alreadyFriends),
      '${prefix}self' => _friend(InvitationStatus.selfInvite),
      '${prefix}blocked' => _friend(InvitationStatus.blocked),
      '${prefix}group' ||
      '${prefix}group-approval' => _group(InvitationStatus.available),
      '${prefix}group-existing' => _group(InvitationStatus.groupJoined),
      '${prefix}group-pending' => _group(InvitationStatus.groupApprovalPending),
      '${prefix}temporary' when !_temporary_failure_seen.add(identity) =>
        _friend(InvitationStatus.available),
      '${prefix}temporary' => throw const InvitationFailure(
        InvitationFailureReason.temporary,
      ),
      '${prefix}expired' => throw const InvitationFailure(
        InvitationFailureReason.expired,
      ),
      '${prefix}revoked' => throw const InvitationFailure(
        InvitationFailureReason.revoked,
      ),
      '${prefix}exhausted' => throw const InvitationFailure(
        InvitationFailureReason.exhausted,
      ),
      '${prefix}group-full' => throw const InvitationFailure(
        InvitationFailureReason.memberLimit,
      ),
      '${prefix}permission' => throw const InvitationFailure(
        InvitationFailureReason.permissionDenied,
      ),
      '${prefix}rate-limit' => throw const InvitationFailure(
        InvitationFailureReason.rateLimited,
        retry_after: Duration(seconds: 3),
      ),
      _ => throw const InvitationFailure(InvitationFailureReason.unavailable),
    };
  }

  @override
  Future<InvitationDetails> redeem(
    String token,
    InvitationDetails details,
    AccountRequestScope scope,
  ) async {
    final current = await resolve(token, scope);
    if (scope.cancel_token.isCancelled) {
      throw const InvitationFailure(InvitationFailureReason.temporary);
    }
    if (current.status != InvitationStatus.available) return current;
    final status = switch (current.kind) {
      InvitationKind.friend => InvitationStatus.friendRequestSent,
      InvitationKind.group when token == '${prefix}group-approval' =>
        InvitationStatus.groupApprovalPending,
      InvitationKind.group => InvitationStatus.groupJoined,
    };
    return _redeemed[(scope.user_id, token)] = current.withStatus(status);
  }

  @override
  Future<InvitationSharePayload> create(
    InvitationShareTarget target,
    AccountRequestScope scope,
  ) async {
    final group = target.kind == InvitationKind.group;
    return InvitationSharePayload(
      kind: target.kind,
      token: group ? '${prefix}group' : '${prefix}friend',
      inviter_name: '테스트 사용자',
      group_name: group ? '테스트 그룹' : null,
    );
  }

  InvitationDetails _friend(InvitationStatus status) => InvitationDetails(
    kind: InvitationKind.friend,
    target_id: 'mock-friend',
    name: '테스트 사용자',
    phone_last4: '0000',
    status: status,
  );

  InvitationDetails _group(InvitationStatus status) => InvitationDetails(
    kind: InvitationKind.group,
    target_id: 'mock-group',
    name: '테스트 그룹',
    inviter_name: '테스트 사용자',
    member_count: 4,
    status: status,
  );
}

// ignore_for_file: non_constant_identifier_names

import '../../../core/network/account_request_scope.dart';

enum InvitationKind { friend, group }

enum InvitationStatus {
  available,
  friendRequestSent,
  friendRequestReceived,
  alreadyFriends,
  selfInvite,
  blocked,
  groupJoined,
  groupApprovalPending,
  groupDirectInvitationPending,
}

enum InvitationFailureReason {
  disabled,
  unavailable,
  expired,
  revoked,
  exhausted,
  memberLimit,
  permissionDenied,
  rateLimited,
  temporary,
}

class InvitationFailure implements Exception {
  const InvitationFailure(this.reason, {this.retry_after});
  final InvitationFailureReason reason;
  final Duration? retry_after;

  @override
  String toString() => 'InvitationFailure(${reason.name})';
}

class InvitationDetails {
  const InvitationDetails({
    required this.kind,
    required this.target_id,
    required this.name,
    required this.status,
    this.inviter_name,
    this.image_url,
    this.phone_last4,
    this.member_count,
    this.description,
  });

  final InvitationKind kind;
  final String target_id;
  final String name;
  final InvitationStatus status;
  final String? inviter_name;
  final String? image_url;
  final String? phone_last4;
  final int? member_count;
  final String? description;

  InvitationDetails withStatus(InvitationStatus status) => InvitationDetails(
    kind: kind,
    target_id: target_id,
    name: name,
    status: status,
    inviter_name: inviter_name,
    image_url: image_url,
    phone_last4: phone_last4,
    member_count: member_count,
    description: description,
  );
}

class InvitationSharePayload {
  const InvitationSharePayload({
    required this.kind,
    required this.token,
    required this.inviter_name,
    this.group_name,
  });

  final InvitationKind kind;
  final String token;
  final String inviter_name;
  final String? group_name;
}

class InvitationShareTarget {
  const InvitationShareTarget.friend()
    : kind = InvitationKind.friend,
      group_id = null;
  const InvitationShareTarget.group(String this.group_id)
    : kind = InvitationKind.group;

  final InvitationKind kind;
  final String? group_id;
}

final _issued_token_pattern = RegExp(r'^[A-Za-z0-9_-]{42}[AEIMQUYcgkosw048]$');

bool isIssuedInvitationToken(String token) =>
    token.length == 43 && _issued_token_pattern.hasMatch(token);

abstract interface class InvitationRepository {
  bool get is_mock;

  Future<InvitationDetails> resolve(String token, AccountRequestScope scope);

  Future<InvitationDetails> redeem(
    String token,
    InvitationDetails details,
    AccountRequestScope scope,
  );

  Future<InvitationSharePayload> create(
    InvitationShareTarget target,
    AccountRequestScope scope,
  );
}

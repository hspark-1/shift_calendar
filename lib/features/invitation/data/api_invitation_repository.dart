// ignore_for_file: non_constant_identifier_names, constant_identifier_names

import 'package:dio/dio.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/network/account_request_scope.dart';
import '../domain/invitation.dart';

class ApiInvitationRepository implements InvitationRepository {
  const ApiInvitationRepository(this._dio);

  final Dio _dio;

  @override
  bool get is_mock => false;

  @override
  Future<InvitationSharePayload> create(
    InvitationShareTarget target,
    AccountRequestScope scope,
  ) async {
    final invite_type = switch (target.kind) {
      InvitationKind.friend => 'FRIEND_INVITE',
      InvitationKind.group => 'GROUP_INVITE',
    };
    final data = await _post(ApiConstants.invitations, {
      'invite_type': invite_type,
      if (target.group_id case final group_id?) 'group_id': group_id,
    }, scope);
    if (data
        case {
          'invite_type': final String issued_type,
          'invite_token': final String token,
          'inviter_name': final String inviter_name,
          'group_name': final String? group_name,
        }
        when issued_type == invite_type &&
            isIssuedInvitationToken(token) &&
            inviter_name.trim().isNotEmpty &&
            (target.kind == InvitationKind.friend ||
                group_name?.trim().isNotEmpty == true)) {
      return InvitationSharePayload(
        kind: target.kind,
        token: token,
        inviter_name: inviter_name,
        group_name: group_name,
      );
    }
    throw const InvitationFailure(InvitationFailureReason.temporary);
  }

  @override
  Future<InvitationDetails> resolve(
    String token,
    AccountRequestScope scope,
  ) async {
    final data = await _post(
      ApiConstants.invitations_resolve,
      _tokenBody(token),
      scope,
    );
    return switch (data) {
      {
        'invite_type': 'FRIEND_INVITE',
        'status': final String status,
        'friend':
            final Map<String, dynamic> friend &&
            {
              'addressee_user_id': final String id,
              'name': final String name,
              'profile_image_url': final String? image_url,
            },
      } =>
        InvitationDetails(
          kind: InvitationKind.friend,
          target_id: id,
          name: name,
          image_url: image_url,
          phone_last4: _parsePhoneLast4(friend['phone_last4']),
          status: _friendStatus(status),
        ),
      {
        'invite_type': 'GROUP_INVITE',
        'status': final String status,
        'group_id': final String id,
        'group_name': final String name,
        'inviter_name': final String inviter_name,
        'member_count': final int member_count,
      } =>
        InvitationDetails(
          kind: InvitationKind.group,
          target_id: id,
          name: name,
          inviter_name: inviter_name,
          member_count: member_count,
          status: _groupStatus(status),
        ),
      _ => throw const InvitationFailure(InvitationFailureReason.temporary),
    };
  }

  @override
  Future<InvitationDetails> redeem(
    String token,
    InvitationDetails details,
    AccountRequestScope scope,
  ) async {
    if (details.status != InvitationStatus.available) return details;
    final body = _tokenBody(token);
    if (details.kind == InvitationKind.friend) {
      try {
        await _post(ApiConstants.friend_requests, {
          ...body,
          'addressee_user_id': details.target_id,
        }, scope);
      } on DioException catch (error) {
        switch (_errorCode(error)) {
          case 'PENDING_REQUEST_EXISTS':
          case 'ALREADY_FRIENDS':
          case 'SELF_REQUEST':
            return resolve(token, scope);
          default:
            throw _mapError(error);
        }
      }
      return details.withStatus(InvitationStatus.friendRequestSent);
    }

    final data = await _post(ApiConstants.invitations_accept, body, scope);
    if (data case {
      'group_id': final String group_id,
      'status': final String status,
    } when group_id == details.target_id && status != 'CAN_JOIN') {
      return details.withStatus(_groupStatus(status));
    }
    throw const InvitationFailure(InvitationFailureReason.temporary);
  }

  Future<Map<String, dynamic>> _post(
    String path,
    Map<String, dynamic> body,
    AccountRequestScope scope,
  ) async {
    try {
      final response = await _dio.post<Object?>(
        path,
        data: body,
        options: scope.options.copyWith(followRedirects: false),
        cancelToken: scope.cancel_token,
      );
      if (response.data case {
        'success': true,
        'data': final Map<String, dynamic> data,
      } when !scope.cancel_token.isCancelled) {
        return data;
      }
    } on DioException catch (error) {
      if (path == ApiConstants.friend_requests) rethrow;
      throw _mapError(error);
    }
    throw const InvitationFailure(InvitationFailureReason.temporary);
  }

  static Map<String, String> _tokenBody(String token) {
    if (!isIssuedInvitationToken(token)) {
      throw const InvitationFailure(InvitationFailureReason.unavailable);
    }
    return {'invite_token': token};
  }

  static String? _parsePhoneLast4(Object? value) =>
      value is String &&
          value.length == 4 &&
          RegExp(r'^[0-9]{4}$').hasMatch(value)
      ? value
      : null;

  static InvitationStatus _friendStatus(String status) => switch (status) {
    'CAN_REQUEST' => InvitationStatus.available,
    'SELF' => InvitationStatus.selfInvite,
    'ALREADY_FRIENDS' => InvitationStatus.alreadyFriends,
    'OUTGOING_PENDING' => InvitationStatus.friendRequestSent,
    'INCOMING_PENDING' => InvitationStatus.friendRequestReceived,
    _ => throw const InvitationFailure(InvitationFailureReason.temporary),
  };

  static InvitationStatus _groupStatus(String status) => switch (status) {
    'CAN_JOIN' => InvitationStatus.available,
    'JOINED' || 'ALREADY_MEMBER' => InvitationStatus.groupJoined,
    'DIRECT_INVITATION_PENDING' =>
      InvitationStatus.groupDirectInvitationPending,
    _ => throw const InvitationFailure(InvitationFailureReason.temporary),
  };

  static String? _errorCode(DioException error) =>
      switch (error.response?.data) {
        {'error': {'code': final String code}} => code,
        _ => null,
      };

  static InvitationFailure _mapError(DioException error) {
    final response = error.response;
    if (response?.statusCode == 429) {
      final seconds = int.tryParse(
        response?.headers.value('Retry-After') ?? '',
      );
      return InvitationFailure(
        InvitationFailureReason.rateLimited,
        retry_after: seconds != null && seconds > 0
            ? Duration(seconds: seconds)
            : null,
      );
    }
    final reason = switch (_errorCode(error)) {
      'INVITATIONS_DISABLED' => InvitationFailureReason.disabled,
      'INVITATION_EXPIRED' => InvitationFailureReason.expired,
      'INVITATION_REVOKED' => InvitationFailureReason.revoked,
      'INVITATION_MAX_USES_EXCEEDED' => InvitationFailureReason.exhausted,
      'INVITATION_ALREADY_REDEEMED' => InvitationFailureReason.unavailable,
      'GROUP_MEMBER_LIMIT_REACHED' => InvitationFailureReason.memberLimit,
      'PROFILE_SETUP_REQUIRED' || 'ACCOUNT_DELETION_IN_PROGRESS' =>
        InvitationFailureReason.permissionDenied,
      _ => switch (response?.statusCode) {
        401 || 403 => InvitationFailureReason.permissionDenied,
        400 || 404 || 410 => InvitationFailureReason.unavailable,
        _ => InvitationFailureReason.temporary,
      },
    };
    return InvitationFailure(reason);
  }
}

// ignore_for_file: non_constant_identifier_names, constant_identifier_names

import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_mate/core/network/account_request_scope.dart';
import 'package:shift_mate/core/network/api_client.dart';
import 'package:shift_mate/core/services/token_service.dart';
import 'package:shift_mate/features/invitation/application/invitation_inbox.dart';
import 'package:shift_mate/features/invitation/data/api_invitation_repository.dart';
import 'package:shift_mate/features/invitation/domain/invitation.dart';

const _token = 'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA';
const _friend = InvitationDetails(
  kind: InvitationKind.friend,
  target_id: 'inviter',
  name: '초대자',
  status: InvitationStatus.available,
);
const _group = InvitationDetails(
  kind: InvitationKind.group,
  target_id: 'group',
  name: '그룹',
  status: InvitationStatus.available,
);

class _Tokens extends TokenService {
  @override
  Future<String?> getAccessToken() async {
    final payload = base64Url.encode(utf8.encode('{"user_id":"account"}'));
    return 'header.$payload.signature';
  }

  @override
  Future<bool> isTokenExpired() async => false;
}

class _Adapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  final queue = <ResponseBody>[];

  void respond(Object? data, {int status = 200, int? retry_after}) {
    queue.add(
      ResponseBody.fromString(
        jsonEncode(data),
        status,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
          if (retry_after != null) 'retry-after': ['$retry_after'],
        },
      ),
    );
  }

  void success(Map<String, Object?> data, {int status = 200}) =>
      respond({'success': true, 'data': data}, status: status);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? request_stream,
    Future<void>? cancel_future,
  ) async {
    requests.add(options);
    return queue.removeAt(0);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late _Adapter adapter;
  late Dio dio;
  late AccountRequestScope scope;
  late ApiInvitationRepository repository;

  setUp(() {
    adapter = _Adapter();
    dio = ApiClient.createDio(token_service: _Tokens());
    dio.httpClientAdapter = adapter;
    scope = AccountRequestScope('account');
    repository = ApiInvitationRepository(dio);
  });
  tearDown(() => dio.close(force: true));

  test('발급은 기존 Dio 인증과 고정 경로를 사용하고 토큰을 공유 데이터로 반환한다', () async {
    for (final (target, type, group_name) in [
      (const InvitationShareTarget.friend(), 'FRIEND_INVITE', null),
      (const InvitationShareTarget.group('group'), 'GROUP_INVITE', '그룹'),
    ]) {
      adapter.success({
        'invite_type': type,
        'invite_token': _token,
        'inviter_name': '초대자',
        'group_name': group_name,
      }, status: 201);
      final issued = await repository.create(target, scope);
      final request = adapter.requests.last;
      expect(request.method, 'POST');
      expect(request.path, '/invitations');
      expect(request.followRedirects, isFalse);
      expect(request.headers['Authorization'], startsWith('Bearer '));
      expect(request.cancelToken, same(scope.cancel_token));
      expect(request.data, {
        'invite_type': type,
        if (target.group_id != null) 'group_id': target.group_id,
      });
      expect(issued.kind, target.kind);
      expect(issued.token, _token);
      expect(issued.inviter_name, '초대자');
      expect(issued.group_name, group_name);
    }
  });

  test('친구 초대는 본문으로 조회하고 기존 친구 요청에 토큰을 함께 보낸다', () async {
    final friend = {
      'addressee_user_id': 'inviter',
      'name': '초대자',
      'profile_image_url': null,
      'phone_last4': '0042',
    };
    adapter.success({
      'invite_type': 'FRIEND_INVITE',
      'status': 'CAN_REQUEST',
      'friend': friend,
    });
    adapter.success({'request_id': 'request'}, status: 201);
    final details = await repository.resolve(_token, scope);
    final sent = await repository.redeem(_token, details, scope);

    expect(details.status, InvitationStatus.available);
    expect(details.phone_last4, '0042');
    expect(sent.status, InvitationStatus.friendRequestSent);
    expect(sent.phone_last4, '0042');
    expect(adapter.requests.map((request) => request.path), [
      '/invitations/resolve',
      '/friend-requests',
    ]);
    expect(adapter.requests.first.data, {'invite_token': _token});
    expect(adapter.requests.last.data, {
      'addressee_user_id': 'inviter',
      'invite_token': _token,
    });
    expect(
      adapter.requests.every((request) => request.uri.query.isEmpty),
      true,
    );
  });

  test('친구 관계가 처리 중 바뀌면 대기 방향을 서버에서 다시 읽는다', () async {
    adapter.respond({
      'error': {'code': 'PENDING_REQUEST_EXISTS'},
    }, status: 400);
    adapter.success({
      'invite_type': 'FRIEND_INVITE',
      'status': 'INCOMING_PENDING',
      'friend': {
        'addressee_user_id': 'inviter',
        'name': '초대자',
        'profile_image_url': null,
        'phone_last4': '010-0000-0042',
      },
    });
    final result = await repository.redeem(_token, _friend, scope);
    expect(result.status, InvitationStatus.friendRequestReceived);
    expect(result.phone_last4, isNull);
    expect(adapter.requests.map((request) => request.path), [
      '/friend-requests',
      '/invitations/resolve',
    ]);
  });

  test('그룹 가입과 기존 지정 초대를 각각 응답 상태에 맞게 표시한다', () async {
    for (final (status, expected) in [
      ('JOINED', InvitationStatus.groupJoined),
      ('ALREADY_MEMBER', InvitationStatus.groupJoined),
      (
        'DIRECT_INVITATION_PENDING',
        InvitationStatus.groupDirectInvitationPending,
      ),
    ]) {
      adapter.success({'group_id': 'group', 'status': status});
      final result = await repository.redeem(_token, _group, scope);
      expect(result.status, expected);
      expect(adapter.requests.last.path, '/invitations/accept');
      expect(adapter.requests.last.data, {'invite_token': _token});
    }
  });

  test('토큰 형식, 취소된 세션과 서버 오류를 처리한다', () async {
    await expectLater(
      repository.resolve('sm-mock-friend', scope),
      throwsA(isA<InvitationFailure>()),
    );
    final cancelled = AccountRequestScope('account')..cancel();
    await expectLater(
      repository.create(const InvitationShareTarget.friend(), cancelled),
      throwsA(isA<InvitationFailure>()),
    );
    expect(adapter.requests, isEmpty);

    for (final (code, status, reason) in [
      ('INVITATION_EXPIRED', 410, InvitationFailureReason.expired),
      ('GROUP_MEMBER_LIMIT_REACHED', 409, InvitationFailureReason.memberLimit),
      ('INVITATIONS_DISABLED', 404, InvitationFailureReason.disabled),
      ('INVITATION_NOT_FOUND', 404, InvitationFailureReason.unavailable),
      (
        'INVITATION_RATE_LIMIT_EXCEEDED',
        429,
        InvitationFailureReason.rateLimited,
      ),
    ]) {
      adapter.respond(
        {
          'error': {'code': code},
        },
        status: status,
        retry_after: status == 429 ? 60 : null,
      );
      await expectLater(
        repository.resolve(_token, scope),
        throwsA(
          isA<InvitationFailure>()
              .having((error) => error.reason, 'reason', reason)
              .having(
                (error) => error.retry_after,
                'retry_after',
                status == 429 ? const Duration(seconds: 60) : null,
              ),
        ),
      );
    }
  });

  test('운영 및 기본 Stage에서 실제 초대 API와 환경별 저장 키를 사용한다', () async {
    final container = ProviderContainer(
      overrides: [dioProvider.overrideWithValue(dio)],
    );
    addTearDown(container.dispose);
    final configured = container.read(invitationRepositoryProvider);
    const mock = bool.fromEnvironment('INVITATION_MOCK_ENABLED');
    const local = bool.fromEnvironment('USE_LOCAL_API');
    final storage_key = container.read(invitationStoreProvider).storage_key;
    if (!kDebugMode) {
      expect(configured, isA<ApiInvitationRepository>());
      expect(storage_key, 'production_pending_invite_v1');
    } else if (mock) {
      expect(configured?.is_mock, true);
      expect(storage_key, 'stage_mock_pending_invite_v1');
    } else if (!local) {
      expect(configured, isA<ApiInvitationRepository>());
      expect(storage_key, 'stage_pending_invite_v1');
      adapter.success({
        'invite_type': 'FRIEND_INVITE',
        'invite_token': _token,
        'inviter_name': '초대자',
        'group_name': null,
      }, status: 201);
      await configured!.create(const InvitationShareTarget.friend(), scope);
      expect(
        adapter.requests.single.uri.toString(),
        'https://stage-api.shiftmate.co.kr/api/v1/invitations',
      );
    } else {
      expect(configured, isNull);
    }
  });
}

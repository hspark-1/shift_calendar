// ignore_for_file: non_constant_identifier_names

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:kakao_flutter_sdk_share/kakao_flutter_sdk_share.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/network/account_request_scope.dart';
import '../domain/invitation.dart';

enum InvitationShareOutcome { opened, cancelled, previewed }

abstract interface class KakaoInvitationClient {
  Future<bool> canOpen();
  Future<void> open(
    int template_id,
    Map<String, String> args,
    AccountRequestScope scope,
  );
  Future<void> openWeb(
    int template_id,
    Map<String, String> args,
    AccountRequestScope scope,
  );
}

class SdkKakaoInvitationClient implements KakaoInvitationClient {
  const SdkKakaoInvitationClient();

  @override
  Future<bool> canOpen() => ShareClient.instance.isKakaoTalkSharingAvailable();

  @override
  Future<void> open(
    int template_id,
    Map<String, String> args,
    AccountRequestScope scope,
  ) async {
    final client = ShareClient.instance;
    final url = await client.shareCustom(
      templateId: template_id,
      templateArgs: args,
    );
    if (!scope.cancel_token.isCancelled) await client.launchKakaoTalk(url);
  }

  @override
  Future<void> openWeb(
    int template_id,
    Map<String, String> args,
    AccountRequestScope scope,
  ) async {
    final url = await WebSharerClient.instance.makeCustomUrl(
      templateId: template_id,
      templateArgs: args,
    );
    if (scope.cancel_token.isCancelled) return;
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      throw const InvitationFailure(InvitationFailureReason.temporary);
    }
  }
}

class MockKakaoInvitationClient implements KakaoInvitationClient {
  const MockKakaoInvitationClient();

  @override
  Future<bool> canOpen() async => true;

  @override
  Future<void> open(
    int template_id,
    Map<String, String> args,
    AccountRequestScope scope,
  ) async {}

  @override
  Future<void> openWeb(
    int template_id,
    Map<String, String> args,
    AccountRequestScope scope,
  ) async {}
}

class KakaoInvitationShare {
  const KakaoInvitationShare({
    required this.client,
    required this.friend_template_id,
    required this.group_template_id,
    this.is_mock = false,
  });

  factory KakaoInvitationShare.forEnvironment({required bool is_mock}) {
    if (is_mock) {
      return const KakaoInvitationShare(
        client: MockKakaoInvitationClient(),
        friend_template_id: 1,
        group_template_id: 2,
        is_mock: true,
      );
    }
    return const KakaoInvitationShare(
      client: SdkKakaoInvitationClient(),
      friend_template_id: kDebugMode
          ? int.fromEnvironment('KAKAO_FRIEND_INVITE_TEMPLATE_ID_STAGE')
          : int.fromEnvironment('KAKAO_FRIEND_INVITE_TEMPLATE_ID'),
      group_template_id: kDebugMode
          ? int.fromEnvironment('KAKAO_GROUP_INVITE_TEMPLATE_ID_STAGE')
          : int.fromEnvironment('KAKAO_GROUP_INVITE_TEMPLATE_ID'),
    );
  }

  final KakaoInvitationClient client;
  final int friend_template_id;
  final int group_template_id;
  final bool is_mock;

  bool isConfigured(InvitationKind kind) => _templateId(kind) > 0;

  int _templateId(InvitationKind kind) => switch (kind) {
    InvitationKind.friend => friend_template_id,
    InvitationKind.group => group_template_id,
  };

  Future<InvitationShareOutcome> share(
    InvitationSharePayload payload,
    AccountRequestScope scope,
  ) async {
    final template_id = _templateId(payload.kind);
    final group_name = payload.group_name;
    if (template_id <= 0 ||
        payload.token.isEmpty ||
        payload.inviter_name.isEmpty ||
        payload.kind == InvitationKind.group &&
            (group_name == null || group_name.isEmpty)) {
      throw const InvitationFailure(InvitationFailureReason.unavailable);
    }
    final args = {
      'inviter_name': payload.inviter_name,
      'invite_token': payload.token,
      if (payload.kind == InvitationKind.group) 'group_name': group_name!,
    };
    if (scope.cancel_token.isCancelled) return InvitationShareOutcome.cancelled;
    try {
      final can_open = await client.canOpen();
      if (scope.cancel_token.isCancelled) {
        return InvitationShareOutcome.cancelled;
      }
      if (can_open) {
        await client.open(template_id, args, scope);
      } else {
        await client.openWeb(template_id, args, scope);
      }
      if (scope.cancel_token.isCancelled) {
        return InvitationShareOutcome.cancelled;
      }
      if (is_mock) return InvitationShareOutcome.previewed;
      debugPrint('kakao_share_requested type=${payload.kind.name}');
      return InvitationShareOutcome.opened;
    } on KakaoClientException catch (error) {
      if (error.reason == ClientErrorCause.cancelled) {
        return InvitationShareOutcome.cancelled;
      }
      throw const InvitationFailure(InvitationFailureReason.temporary);
    } on PlatformException catch (error) {
      if (error.code == 'CANCELED') return InvitationShareOutcome.cancelled;
      throw const InvitationFailure(InvitationFailureReason.temporary);
    } catch (_) {
      throw const InvitationFailure(InvitationFailureReason.temporary);
    }
  }
}

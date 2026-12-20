// ignore_for_file: non_constant_identifier_names

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_mate/core/network/account_request_scope.dart';
import 'package:shift_mate/features/auth/domain/entities/user.dart';
import 'package:shift_mate/features/auth/presentation/providers/auth_provider.dart';
import 'package:shift_mate/features/invitation/application/invitation_inbox.dart';
import 'package:shift_mate/features/invitation/application/invitation_review_controller.dart';
import 'package:shift_mate/features/invitation/data/invitation_links.dart';
import 'package:shift_mate/features/invitation/data/invitation_store.dart';
import 'package:shift_mate/features/invitation/data/kakao_invitation_share.dart';
import 'package:shift_mate/features/invitation/data/mock_invitation_repository.dart';
import 'package:shift_mate/features/invitation/domain/invitation.dart';

class _MemoryStore extends InvitationStore {
  _MemoryStore() : super(storage_key: 'test-invitation');
  PendingInvitation? saved;

  @override
  Future<PendingInvitation?> read() async => saved;

  @override
  Future<void> write(PendingInvitation? invitation) async => saved = invitation;
}

AuthState _account(String id) => AuthState(
  status: AuthStatus.authenticated,
  user: User(id: id, email: 'test@example.com', name: '테스트'),
);

class _RecordingClient implements KakaoInvitationClient {
  bool available = true;
  bool cancel = false;
  bool use_web = false;
  int template_id = 0;
  Map<String, String>? args;

  @override
  Future<bool> canOpen() async => available;

  @override
  Future<void> open(
    int template_id,
    Map<String, String> args,
    AccountRequestScope scope,
  ) async {
    if (cancel) throw PlatformException(code: 'CANCELED');
    this.template_id = template_id;
    this.args = args;
  }

  @override
  Future<void> openWeb(
    int template_id,
    Map<String, String> args,
    AccountRequestScope scope,
  ) async {
    use_web = true;
    await open(template_id, args, scope);
  }
}

class _DelayedRepository extends MockInvitationRepository {
  final unlock = Completer<void>();
  int submit_count = 0;

  @override
  Future<InvitationDetails> redeem(
    String token,
    InvitationDetails details,
    AccountRequestScope scope,
  ) async {
    submit_count++;
    await unlock.future;
    return super.redeem(token, details, scope);
  }
}

void main() {
  const parser = InvitationLinkParser(
    https_host: 'www.shiftmate.co.kr',
    kakao_app_key: 'test-key',
  );

  test('HTTPS 경로와 현재 환경의 카카오 입력에서 같은 토큰을 꺼낸다', () {
    expect(
      parser.parse('https://www.shiftmate.co.kr/invite/sm-mock-friend'),
      'sm-mock-friend',
    );
    expect(
      parser.parse(
        'kakaotest-key://kakaolink?action=invite&invite_token=sm-mock-friend',
      ),
      'sm-mock-friend',
    );

    for (final invalid in [
      'http://www.shiftmate.co.kr/invite/mock',
      'https://stage-www.shiftmate.co.kr/invite/mock',
      'https://www.shiftmate.co.kr:443/invite/mock',
      'https://www.shiftmate.co.kr/invite/',
      'https://www.shiftmate.co.kr/invite/one/two',
      'https://www.shiftmate.co.kr/invite/%2F',
      'https://www.shiftmate.co.kr/invite/%255c',
      'https://www.shiftmate.co.kr/invite/%',
      'https://www.shiftmate.co.kr/invite/%00',
      'https://www.shiftmate.co.kr/invite/%2e%2e',
      'https://www.shiftmate.co.kr/invite/mock?invite_token=other',
      'https://www.shiftmate.co.kr/invite/mock#fragment',
      'kakaotest-key://oauth?action=invite&invite_token=mock',
      'kakaoother-key://kakaolink?action=invite&invite_token=mock',
      'kakaotest-key://kakaolink?action=login&invite_token=mock',
      'kakaotest-key://kakaolink?action=invite&action=invite&invite_token=mock',
      'kakaotest-key://kakaolink?action=invite&invite_token=mock&invite_token=mock',
    ]) {
      expect(parser.parse(invalid), isNull, reason: invalid);
    }
  });

  test('프로세스 재시작 뒤 초대를 복원하고 같은 토큰을 한 번만 표시한다', () async {
    final store = _MemoryStore();
    final original = InvitationInbox(store, accepts_token: (_) => true);
    await original.receive('first');
    expect(store.saved?.account_id, isNull);
    original.dispose();

    final restored = InvitationInbox(store, accepts_token: (_) => true);
    addTearDown(restored.dispose);
    restored.updateAccount(_account('owner'));
    await restored.receive('first');
    final active = restored.claim('owner');
    expect(active?.token, 'first');
    await restored.clearStored(active!);
    await restored.receive('first');
    expect(restored.claim('owner'), isNull);
    expect(store.saved, isNull);
    await restored.receive('second');
    await restored.discard(active);
    expect(restored.claim('owner')?.token, 'second');
  });

  test('로그아웃과 새 계정으로의 전환은 이전 계정 초대를 폐기한다', () async {
    final store = _MemoryStore();
    final inbox = InvitationInbox(store, accepts_token: (_) => true);
    addTearDown(inbox.dispose);

    inbox.updateAccount(_account('first'));
    await inbox.receive('first-token');
    expect(store.saved?.account_id, 'first');
    inbox.updateAccount(const AuthState(status: AuthStatus.unauthenticated));
    inbox.updateAccount(_account('second'));
    await inbox.receive('other-token');
    expect(store.saved?.account_id, 'second');
    expect(inbox.claim('second')?.token, 'other-token');
  });

  test('친구 요청은 버튼을 누른 뒤에만 제출하며 중복과 늦은 응답을 막는다', () async {
    final repository = _DelayedRepository();
    final scope = AccountRequestScope('owner');
    final controller = InvitationReviewController(
      repository,
      InvitationReview(token: 'sm-mock-friend', scope: scope),
    );
    addTearDown(controller.dispose);
    await Future<void>.delayed(Duration.zero);
    expect(repository.submit_count, 0);

    final first = controller.submit();
    await controller.submit();
    expect(repository.submit_count, 1);
    scope.cancel();
    repository.unlock.complete();
    await first;
    expect(
      (await repository.resolve('sm-mock-friend', scope)).status,
      InvitationStatus.available,
    );
  });

  test('그룹 참여는 승인 정책 상태를 반환한다', () async {
    final repository = MockInvitationRepository();
    final scope = AccountRequestScope('owner');
    const token = 'sm-mock-group-approval';
    final details = await repository.resolve(token, scope);
    expect(details.status, InvitationStatus.available);
    expect(
      (await repository.redeem(token, details, scope)).status,
      InvitationStatus.groupApprovalPending,
    );
    expect(
      (await repository.resolve(token, scope)).status,
      InvitationStatus.groupApprovalPending,
    );
  });

  test('카카오톡 미설치 시 그룹 템플릿으로 웹 공유를 열고 취소를 구분한다', () async {
    final client = _RecordingClient()..available = false;
    final service = KakaoInvitationShare(
      client: client,
      friend_template_id: 1,
      group_template_id: 2,
      is_mock: true,
    );
    const payload = InvitationSharePayload(
      kind: InvitationKind.group,
      token: 'sm-mock-group',
      inviter_name: '테스트 사용자',
      group_name: '테스트 그룹',
    );
    final scope = AccountRequestScope('owner');
    expect(
      await service.share(payload, scope),
      InvitationShareOutcome.previewed,
    );
    expect(client.use_web, true);
    expect(client.template_id, 2);
    expect(client.args, {
      'invite_token': 'sm-mock-group',
      'inviter_name': '테스트 사용자',
      'group_name': '테스트 그룹',
    });
    client.cancel = true;
    expect(
      await service.share(payload, scope),
      InvitationShareOutcome.cancelled,
    );
  });
}

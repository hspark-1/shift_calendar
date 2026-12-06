// ignore_for_file: non_constant_identifier_names

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_mate/core/network/api_exception.dart';
import 'package:shift_mate/core/utils/privacy_policy.dart';
import 'package:shift_mate/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:shift_mate/features/auth/domain/entities/user.dart';
import 'package:shift_mate/features/auth/data/services/google_login_service.dart';
import 'package:shift_mate/features/auth/domain/entities/profile_image_upload.dart';
import 'package:shift_mate/features/auth/presentation/pages/login_page.dart';
import 'package:shift_mate/features/auth/presentation/pages/settings_page.dart';
import 'package:shift_mate/features/auth/presentation/providers/auth_provider.dart';
import 'package:shift_mate/features/app_update/application/apk_update_controller.dart';
import 'package:shift_mate/features/app_update/application/app_update_controller.dart';
import 'package:shift_mate/features/app_update/data/android_apk_installer.dart';
import 'package:shift_mate/features/app_update/domain/apk_update_channel.dart';
import 'package:shift_mate/features/app_update/presentation/apk_update_panel.dart';

class _SettingsAuthRepository implements AuthRepository {
  Object? delete_account_error;
  int delete_account_count = 0;
  int update_count = 0;

  static const user = User(
    id: 'user-id',
    email: 'user@example.com',
    name: '사용자',
    phone: '010-1234-5678',
    timezone: 'Asia/Seoul',
    requires_profile_setup: false,
  );

  @override
  Future<bool> isLoggedIn() async => true;

  @override
  Future<User> getProfile() async => user;

  @override
  Future<void> deleteAccount(User user) async {
    delete_account_count += 1;
    final current_error = delete_account_error;
    if (current_error != null) throw current_error;
  }

  @override
  Future<void> logout() async {}

  @override
  Future<String?> getAccessToken() async => null;

  @override
  Future<AuthResponse> loginWithApple() => throw UnimplementedError();

  @override
  Future<AuthResponse> loginWithGoogle() => throw UnimplementedError();

  @override
  Future<AuthResponse> loginWithKakao() => throw UnimplementedError();

  @override
  Future<AuthResponse> loginWithNaver() => throw UnimplementedError();

  @override
  Future<AuthToken> refreshToken() => throw UnimplementedError();

  @override
  Future<User> updateProfile({
    String? name,
    String? timezone,
    String? profile_image_url,
    ProfileImageUpload? profile_image,
    String? phone,
    String? phone_verification_token,
    String? idempotency_key,
    String? job_type,
    String? workplace,
  }) async {
    update_count += 1;
    return user.copyWith(name: name ?? user.name);
  }

  @override
  Future<User> completeProfile({
    required String name,
    required String timezone,
    required String phone,
    required String phone_verification_token,
    required String idempotency_key,
    ProfileImageUpload? profile_image,
    String? job_type,
    String? workplace,
  }) => throw UnimplementedError();
}

Future<void> _pumpSettings(
  WidgetTester tester,
  _SettingsAuthRepository repository, {
  PrivacyPolicyLauncher launch_privacy_policy = launchPrivacyPolicy,
}) async {
  final container = ProviderContainer(
    overrides: [authRepositoryProvider.overrideWithValue(repository)],
  );
  addTearDown(container.dispose);
  await container.read(authProvider.notifier).checkAuthStatus();

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: CupertinoApp(
        home: Consumer(
          builder: (context, ref, _) =>
              ref.watch(authProvider).status == AuthStatus.unauthenticated
              ? const LoginPage()
              : SettingsPage(launch_privacy_policy: launch_privacy_policy),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _scrollToDeleteAccount(WidgetTester tester) async {
  await tester.scrollUntilVisible(
    find.byKey(const Key('delete_account_button')),
    300,
    scrollable: find.byType(Scrollable),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('직접 배포 Android 설정에 표시용 번호를 표시하고 업데이트 확인 화면을 연다', (tester) async {
    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(_SettingsAuthRepository()),
        directApkChannelProvider.overrideWithValue(true),
        installedApkInfoProvider.overrideWith(
          (ref) async => const InstalledApkInfo(
            package_name: 'com.hspark.shiftmate',
            version: '1.3.0',
            build_number: 8,
            release_build_number: 1,
            signing_certificate_sha256: 'test-signer',
          ),
        ),
        appUpdateControllerProvider.overrideWith(
          (ref) => AppUpdateController(repository: null),
        ),
      ],
    );
    addTearDown(container.dispose);
    await container.read(authProvider.notifier).checkAuthStatus();
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const CupertinoApp(home: SettingsPage()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('버전 정보'),
      300,
      scrollable: find.byType(Scrollable),
    );
    expect(find.text('v1.3.0 (1)'), findsOneWidget);
    await tester.tap(find.text('버전 정보'));
    await tester.pumpAndSettle();
    expect(find.byType(ApkUpdatePage), findsOneWidget);
    expect(find.text('업데이트 확인'), findsOneWidget);
    expect(find.text('현재 v1.3.0 (1)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('설정 프로필 편집 저장은 설정으로 돌아와 새 이름을 표시한다', (tester) async {
    final repository = _SettingsAuthRepository();
    await _pumpSettings(tester, repository);
    await tester.tap(find.byKey(const Key('edit_profile_button')));
    await tester.pumpAndSettle();
    expect(find.text('프로필 수정'), findsOneWidget);
    final name_field = find.descendant(
      of: find.byKey(const Key('profile_name_field')),
      matching: find.byType(CupertinoTextField),
    );
    await tester.enterText(name_field, '새 이름');
    await tester.pump();
    await tester.tap(find.text('변경사항 저장'));
    await tester.pumpAndSettle();
    expect(repository.update_count, 1);
    expect(find.text('새 이름'), findsOneWidget);
    expect(find.text('설정'), findsOneWidget);
    expect(find.text('프로필 수정'), findsNothing);
  });

  testWidgets('프로필 편집에서 저장하지 않고 뒤로 가면 기존 정보를 유지한다', (tester) async {
    final repository = _SettingsAuthRepository();
    await _pumpSettings(tester, repository);
    await tester.tap(find.byKey(const Key('edit_profile_button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byKey(const Key('profile_name_field')),
        matching: find.byType(CupertinoTextField),
      ),
      '저장 안 한 이름',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('profile_edit_back_button')));
    await tester.pumpAndSettle();
    expect(find.byType(CupertinoAlertDialog), findsNothing);
    expect(find.text('설정'), findsOneWidget);
    expect(repository.update_count, 0);
    expect(find.text('사용자'), findsOneWidget);
    expect(find.text('저장 안 한 이름'), findsNothing);
  });

  testWidgets('로그인 상태에서 설정의 정책 링크를 열고 설정 화면을 유지한다', (tester) async {
    Uri? opened_url;
    await _pumpSettings(
      tester,
      _SettingsAuthRepository(),
      launch_privacy_policy: (url) async {
        opened_url = url;
        return true;
      },
    );
    await tester.scrollUntilVisible(
      find.text('개인정보처리방침'),
      200,
      scrollable: find.byType(Scrollable),
    );
    await tester.pumpAndSettle();
    await Scrollable.ensureVisible(
      tester.element(find.text('개인정보처리방침')),
      alignment: 0.5,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('개인정보처리방침'));
    await tester.pumpAndSettle();

    expect(opened_url, Uri.parse('https://www.shiftmate.co.kr/privacy'));
    expect(find.byType(SettingsPage), findsOneWidget);
    expect(find.byType(LoginPage), findsNothing);
    expect(find.byType(CupertinoAlertDialog), findsNothing);
  });

  testWidgets('설정 정책 열기 실패 후 안내를 닫고 재시도한다', (tester) async {
    var request_count = 0;
    await _pumpSettings(
      tester,
      _SettingsAuthRepository(),
      launch_privacy_policy: (_) async => ++request_count > 1,
    );
    await tester.scrollUntilVisible(
      find.text('개인정보처리방침'),
      200,
      scrollable: find.byType(Scrollable),
    );
    await tester.pumpAndSettle();
    await Scrollable.ensureVisible(
      tester.element(find.text('개인정보처리방침')),
      alignment: 0.5,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('개인정보처리방침'));
    await tester.pumpAndSettle();
    expect(find.text('페이지 열기 실패'), findsOneWidget);
    expect(
      find.textContaining('https://www.shiftmate.co.kr/privacy'),
      findsOneWidget,
    );
    await tester.tap(find.text('확인'));
    await tester.pumpAndSettle();
    await tester.pumpAndSettle();
    await Scrollable.ensureVisible(
      tester.element(find.text('개인정보처리방침')),
      alignment: 0.5,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('개인정보처리방침'));
    await tester.pumpAndSettle();
    expect(request_count, 2);
    expect(find.byType(CupertinoAlertDialog), findsNothing);
    expect(find.byType(SettingsPage), findsOneWidget);
  });

  testWidgets('로그아웃과 회원 탈퇴 버튼을 함께 표시한다', (tester) async {
    await _pumpSettings(tester, _SettingsAuthRepository());
    await _scrollToDeleteAccount(tester);

    expect(find.text('로그아웃'), findsOneWidget);
    expect(find.byKey(const Key('delete_account_button')), findsOneWidget);
    expect(find.text('회원 탈퇴'), findsOneWidget);
  });

  testWidgets('복구 불가 안내 확인 후 탈퇴를 요청하고 로그인 화면으로 이동한다', (tester) async {
    final repository = _SettingsAuthRepository();
    await _pumpSettings(tester, repository);
    await _scrollToDeleteAccount(tester);

    await tester.tap(find.byKey(const Key('delete_account_button')));
    await tester.pumpAndSettle();

    expect(find.textContaining('삭제된 데이터는 복구할 수 없습니다'), findsOneWidget);
    await tester.tap(find.widgetWithText(CupertinoDialogAction, '탈퇴'));
    await tester.pumpAndSettle();

    expect(repository.delete_account_count, 1);
    expect(find.byType(LoginPage), findsOneWidget);
  });

  testWidgets('Google revoke 400 재인증은 다시 로그인으로 이동한다', (tester) async {
    final repository = _SettingsAuthRepository()
      ..delete_account_error =
          const GoogleAccountDeletionReauthenticationRequiredException();
    await _pumpSettings(tester, repository);
    await _scrollToDeleteAccount(tester);
    await tester.tap(find.byKey(const Key('delete_account_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CupertinoDialogAction, '탈퇴'));
    await tester.pumpAndSettle();
    expect(find.text('다시 로그인이 필요합니다'), findsOneWidget);
    expect(find.text('회원 탈퇴 실패'), findsNothing);
    expect(find.byType(SettingsPage), findsOneWidget);
    await tester.tap(find.widgetWithText(CupertinoDialogAction, '다시 로그인'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
    expect(repository.delete_account_count, 1);
  });

  testWidgets('재인증 필요 응답은 설정 화면을 유지하고 다시 로그인을 안내한다', (tester) async {
    final repository = _SettingsAuthRepository()
      ..delete_account_error = ApiException(
        code: 'REAUTHENTICATION_REQUIRED',
        message: '회원 탈퇴를 위해 다시 로그인해주세요.',
        statusCode: 403,
      );
    await _pumpSettings(tester, repository);
    await _scrollToDeleteAccount(tester);

    await tester.tap(find.byKey(const Key('delete_account_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CupertinoDialogAction, '탈퇴'));
    await tester.pumpAndSettle();

    expect(find.text('다시 로그인이 필요합니다'), findsOneWidget);
    expect(find.text('다시 로그인'), findsOneWidget);
    expect(find.byType(SettingsPage), findsOneWidget);
  });
}

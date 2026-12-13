// ignore_for_file: non_constant_identifier_names, constant_identifier_names

import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shift_mate/core/network/api_exception.dart';
import 'package:shift_mate/core/push/push_preference_remote_datasource.dart';
import 'package:shift_mate/core/push/push_providers.dart';
import 'package:shift_mate/core/network/account_request_scope.dart';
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
import 'package:shift_mate/features/friend/presentation/providers/friend_calendar_shift_preference.dart';

class _SettingsAuthRepository implements AuthRepository {
  Object? delete_account_error;
  int delete_account_count = 0;
  int update_count = 0;
  User current_user = user;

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
  Future<User> getProfile() async => current_user;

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
  List<Override> overrides = const [],
}) async {
  final container = ProviderContainer(
    overrides: [
      authRepositoryProvider.overrideWithValue(repository),
      pushPreferencesEnabledProvider.overrideWithValue(false),
      ...overrides,
    ],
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

Future<ProviderContainer> _pumpPushSettings(
  WidgetTester tester,
  Dio dio, {
  bool feature_enabled = true,
  bool? permission_allowed,
  double text_scale = 1,
}) async {
  final container = ProviderContainer(
    overrides: [
      authRepositoryProvider.overrideWithValue(_SettingsAuthRepository()),
      pushPreferencesEnabledProvider.overrideWithValue(feature_enabled),
      pushPreferenceRemoteDataSourceProvider.overrideWithValue(
        PushPreferenceRemoteDataSource(dio),
      ),
    ],
  );
  addTearDown(container.dispose);
  await container.read(authProvider.notifier).checkAuthStatus();
  container.read(pushPermissionAllowedProvider.notifier).state =
      permission_allowed;
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: CupertinoApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(text_scale)),
          child: child!,
        ),
        home: const SettingsPage(),
      ),
    ),
  );
  return container;
}

void _respondPreference(
  RequestOptions options,
  RequestInterceptorHandler handler,
  bool enabled,
) {
  handler.resolve(
    Response(
      requestOptions: options,
      statusCode: 200,
      data: {
        'success': true,
        'data': {'push_enabled': enabled, 'updated_at': null},
      },
    ),
  );
}

void main() {
  const shift_default_switch = ValueKey(
    'friend-calendar-own-shift-default-switch',
  );

  testWidgets('친구 캘린더 기본 표시는 같은 기기에서 로그인 계정별로 저장·복원한다', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final repository = _SettingsAuthRepository();
    await _pumpSettings(tester, repository);
    final toggle = find.byKey(shift_default_switch);
    await tester.ensureVisible(toggle);
    expect(find.text('내 근무 표시'), findsOneWidget);
    expect(find.text('친구 캘린더를 열 때 내 근무를 함께 보여줘요.'), findsNothing);
    expect(tester.widget<CupertinoSwitch>(toggle).value, isFalse);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(tester.widget<CupertinoSwitch>(toggle).value, isTrue);
    final preferences = await SharedPreferences.getInstance();
    expect(
      preferences.getKeys(),
      contains('friend_calendar_show_own_shifts_v1_user-id'),
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await _pumpSettings(tester, repository);
    await tester.ensureVisible(toggle);
    expect(tester.widget<CupertinoSwitch>(toggle).value, isTrue);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(SettingsPage)),
    );
    repository.current_user = const User(
      id: 'other',
      email: 'other@example.com',
      name: '다른 계정',
      requires_profile_setup: false,
    );
    await container.read(authProvider.notifier).checkAuthStatus();
    await tester.pumpAndSettle();
    await tester.ensureVisible(toggle);
    expect(tester.widget<CupertinoSwitch>(toggle).value, isFalse);
  });

  testWidgets('친구 캘린더 기본 표시 저장 실패는 이전 값을 복원한다', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await _pumpSettings(
      tester,
      _SettingsAuthRepository(),
      overrides: [
        friendCalendarShiftPreferenceProvider.overrideWith(
          (_, account_id) => FriendCalendarShiftPreferenceNotifier(
            account_id,
            preferences_loader: () async =>
                throw StateError('storage unavailable'),
          ),
        ),
      ],
    );
    final toggle = find.byKey(shift_default_switch);
    await tester.ensureVisible(toggle);
    expect(tester.widget<CupertinoSwitch>(toggle).value, isFalse);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(find.text('기본 표시를 저장하지 못했어요'), findsOneWidget);
    expect(tester.widget<CupertinoSwitch>(toggle).value, isFalse);
  });
  testWidgets('전체 푸시 알림은 서버 응답 전 즉시 바뀌고 연속 조작 가능하다', (tester) async {
    final dio = Dio();
    addTearDown(dio.close);
    var enabled = true;
    final requests = <RequestOptions>[];
    final pending = Completer<void>();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          requests.add(options);
          if (options.method == 'PUT') {
            await pending.future;
            enabled = options.data['push_enabled'] as bool;
          }
          _respondPreference(options, handler, enabled);
        },
      ),
    );
    await _pumpPushSettings(tester, dio, permission_allowed: false);
    await tester.pumpAndSettle();
    final toggle = find.byKey(const ValueKey('push-preference-switch'));
    await tester.scrollUntilVisible(
      toggle,
      150,
      scrollable: find.byType(Scrollable),
    );
    expect(find.text('푸시 알림'), findsOneWidget);
    expect(find.text('기기 알림 권한'), findsNothing);
    expect(find.text('휴대폰 설정에서 ShiftMate 알림을 허용해주세요.'), findsOneWidget);
    expect(tester.widget<CupertinoSwitch>(toggle).value, isTrue);
    await tester.tap(toggle);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('저장 중'), findsNothing);
    expect(tester.widget<CupertinoSwitch>(toggle).onChanged, isNotNull);
    expect(tester.widget<CupertinoSwitch>(toggle).value, isFalse);
    expect(find.text('휴대폰 설정에서 ShiftMate 알림을 허용해주세요.'), findsNothing);
    expect(requests.map((r) => r.method), ['GET', 'PUT']);
    expect(requests.last.data, {'push_enabled': false});
    await tester.tap(toggle);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.widget<CupertinoSwitch>(toggle).value, isTrue);
    expect(tester.widget<CupertinoSwitch>(toggle).onChanged, isNotNull);
    expect(find.text('휴대폰 설정에서 ShiftMate 알림을 허용해주세요.'), findsOneWidget);
    expect(requests.length, 2); // first transport still pending
    pending.complete();
    await tester.pumpAndSettle();
    expect(tester.widget<CupertinoSwitch>(toggle).value, isTrue);
    expect(requests.map((r) => r.method), ['GET', 'PUT', 'PUT']);
    expect(requests.last.data, {'push_enabled': true});
    expect(tester.takeException(), isNull);
  });

  testWidgets('미배포 API와 기능 비활성은 임의 스위치 값을 만들지 않고 재시도를 허용한다', (tester) async {
    final dio = Dio();
    addTearDown(dio.close);
    var supported = false;
    var get_count = 0;
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          get_count++;
          if (supported) {
            _respondPreference(options, handler, false);
          } else {
            handler.reject(
              DioException(
                requestOptions: options,
                response: Response(requestOptions: options, statusCode: 404),
                type: DioExceptionType.badResponse,
              ),
            );
          }
        },
      ),
    );
    await _pumpPushSettings(tester, dio, feature_enabled: false);
    await tester.pumpAndSettle();
    expect(find.text('푸시 알림'), findsNothing);
    expect(get_count, 0);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await _pumpPushSettings(tester, dio);
    await tester.pumpAndSettle();
    final retry = find.byKey(const ValueKey('push-preference-retry'));
    await tester.scrollUntilVisible(
      retry,
      150,
      scrollable: find.byType(Scrollable),
    );
    expect(find.text('현재 서버에서 지원하지 않아요.'), findsOneWidget);
    expect(find.byKey(const ValueKey('push-preference-switch')), findsNothing);
    supported = true;
    await tester.tap(retry);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<CupertinoSwitch>(
            find.byKey(const ValueKey('push-preference-switch')),
          )
          .value,
      isFalse,
    );
    expect(get_count, 2);
  });

  testWidgets('320dp 글자 200%에서도 단일 스위치의 권한 안내 및 조회 실패 재시도가 넘치지 않는다', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final dio = Dio();
    addTearDown(dio.close);
    var get_should_fail = false;
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          if (options.method == 'PUT' || get_should_fail) {
            handler.reject(
              DioException(
                requestOptions: options,
                response: Response(requestOptions: options, statusCode: 400),
                type: DioExceptionType.badResponse,
              ),
            );
          } else {
            _respondPreference(options, handler, true);
          }
        },
      ),
    );
    final container = await _pumpPushSettings(
      tester,
      dio,
      permission_allowed: false,
      text_scale: 2,
    );
    await tester.pumpAndSettle();
    final toggle = find.byKey(const ValueKey('push-preference-switch'));
    await tester.scrollUntilVisible(
      toggle,
      120,
      scrollable: find.byType(Scrollable),
    );
    await Scrollable.ensureVisible(tester.element(toggle), alignment: 0.5);
    await tester.pumpAndSettle();
    expect(toggle.hitTestable(), findsOneWidget);
    expect(tester.getSize(toggle).height, greaterThanOrEqualTo(48));
    expect(tester.takeException(), isNull);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    final retry = find.byKey(const ValueKey('push-preference-retry'));
    expect(tester.widget<CupertinoSwitch>(toggle).value, isFalse);
    expect(tester.widget<CupertinoSwitch>(toggle).onChanged, isNotNull);
    expect(retry, findsNothing); // PUT error is ignored
    get_should_fail = true;
    unawaited(
      container.read(pushPreferenceControllerProvider.notifier).refresh(),
    );
    await tester.pumpAndSettle();
    expect(retry, findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(
      retry,
      120,
      scrollable: find.byType(Scrollable),
    );
    await Scrollable.ensureVisible(tester.element(retry), alignment: 0.5);
    await tester.pumpAndSettle();
    expect(retry.hitTestable(), findsOneWidget);
    get_should_fail = false;
    await tester.tap(retry);
    await tester.pumpAndSettle();
    expect(tester.widget<CupertinoSwitch>(toggle).value, isTrue);
    expect(tester.takeException(), isNull);
  });

  test('계정 변경으로 preference provider는 이전 요청을 취소하고 새 GET만 반영한다', () async {
    final repository = _SettingsAuthRepository();
    final dio = Dio();
    addTearDown(dio.close);
    final entered = Completer<AccountRequestScope>();
    final release = Completer<void>();
    var old_put_count = 0;
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final scope =
              options.extra[AccountRequestScope.extra_key]
                  as AccountRequestScope;
          if (scope.user_id == 'user-id' && options.method == 'PUT') {
            old_put_count++;
            if (!entered.isCompleted) entered.complete(scope);
            await release.future;
          }
          _respondPreference(options, handler, scope.user_id == 'user-id');
        },
      ),
    );
    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(repository),
        pushPreferencesEnabledProvider.overrideWithValue(true),
        pushPreferenceRemoteDataSourceProvider.overrideWithValue(
          PushPreferenceRemoteDataSource(dio),
        ),
      ],
    );
    addTearDown(container.dispose);
    await container.read(authProvider.notifier).checkAuthStatus();
    final old_controller = container.read(
      pushPreferenceControllerProvider.notifier,
    );
    await old_controller.refresh();
    expect(
      container.read(pushPreferenceControllerProvider).preference?.push_enabled,
      isTrue,
    );
    final old = old_controller.setEnabled(false);
    final scope = await entered.future;
    final queued = old_controller.setEnabled(true);
    repository.current_user = _SettingsAuthRepository.user.copyWith(
      id: 'user-b',
    );
    await container.read(authProvider.notifier).checkAuthStatus();
    final fresh = container.read(pushPreferenceControllerProvider.notifier);
    expect(fresh, isNot(same(old_controller)));
    expect(scope.cancel_token.isCancelled, isTrue);
    await fresh.refresh();
    release.complete();
    await Future.wait([old, queued]);
    expect(old_put_count, 1);
    expect(
      container.read(pushPreferenceControllerProvider).preference?.push_enabled,
      isFalse,
    );
  });

  testWidgets('직접 배포 Android 설정에 표시용 번호를 표시하고 업데이트 확인 화면을 연다', (tester) async {
    final dio = Dio();
    addTearDown(dio.close);
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          _respondPreference(options, handler, true);
        },
      ),
    );
    final container = ProviderContainer(
      overrides: [
        pushPreferenceRemoteDataSourceProvider.overrideWithValue(
          PushPreferenceRemoteDataSource(dio),
        ),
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
    await Scrollable.ensureVisible(
      tester.element(find.text('버전 정보')),
      alignment: 0.5,
    );
    await tester.pumpAndSettle();
    expect(find.text('버전 정보').hitTestable(), findsOneWidget);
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

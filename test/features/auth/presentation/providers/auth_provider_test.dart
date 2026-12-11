// ignore_for_file: constant_identifier_names, non_constant_identifier_names

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_mate/features/auth/data/models/apple_auth_models.dart';
import 'package:shift_mate/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:shift_mate/features/auth/data/services/google_login_service.dart';
import 'package:shift_mate/features/auth/domain/entities/user.dart';
import 'package:shift_mate/features/auth/domain/entities/profile_image_upload.dart';
import 'package:shift_mate/features/auth/presentation/providers/auth_provider.dart';
import 'package:shift_mate/core/network/api_exception.dart';
import 'package:shift_mate/core/push/push_providers.dart';
import 'package:shift_mate/core/widgets/profile_image.dart';
import 'package:shift_mate/features/calendar/data/models/event_api_model.dart';
import 'package:shift_mate/features/calendar/domain/entities/shift_type_info.dart';
import 'package:shift_mate/features/calendar/presentation/providers/shift_types_provider.dart';
import 'package:shift_mate/features/home_widget/application/widget_sync_coordinator.dart';
import 'package:shift_mate/features/home_widget/data/home_widget_store.dart';

class _WidgetCleanupProbe extends WidgetSyncCoordinator {
  _WidgetCleanupProbe()
    : super(
        enabled: false,
        store: IosHomeWidgetStore(),
        loader: ({required start_date, required end_date}) async =>
            CalendarRangeData(workShifts: [], events: []),
        device_timezone: () async => 'Asia/Seoul',
      );
  int cleanups = 0;

  @override
  Future<void> setSession({String? owner_id, String? timezone}) async {
    if (owner_id == null) cleanups++;
  }
}

class _FakeAuthRepository implements AuthRepository {
  Object? apple_login_error;
  Object? google_login_error;
  AuthResponse? google_login_response;
  Object? delete_account_error;
  int delete_account_count = 0;
  int logout_count = 0;
  bool is_logged_in = false;
  User? profile;
  User? completed_profile;
  Object? complete_error;
  Object? profile_error;
  Map<String, String?>? completed_profile_request;
  User? updated_profile;
  Object? update_error;

  @override
  Future<bool> isLoggedIn() async => is_logged_in;

  @override
  Future<AuthResponse> loginWithApple() async {
    final current_error = apple_login_error;
    if (current_error != null) throw current_error;
    throw UnimplementedError();
  }

  @override
  Future<String?> getAccessToken() async => null;

  @override
  Future<User> getProfile() async {
    final error = profile_error;
    if (error != null) throw error;
    return profile!;
  }

  @override
  Future<AuthResponse> loginWithKakao() => throw UnimplementedError();

  @override
  Future<AuthResponse> loginWithGoogle() async {
    final current_error = google_login_error;
    if (current_error != null) throw current_error;
    return google_login_response!;
  }

  @override
  Future<AuthResponse> loginWithNaver() => throw UnimplementedError();

  @override
  Future<AuthToken> refreshToken() => throw UnimplementedError();

  @override
  Future<void> logout() async {
    logout_count++;
  }

  @override
  Future<void> deleteAccount(User user) async {
    delete_account_count += 1;
    final current_error = delete_account_error;
    if (current_error != null) throw current_error;
  }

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
    if (update_error != null) throw update_error!;
    return updated_profile!;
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
  }) async {
    completed_profile_request = {
      'name': name,
      'timezone': timezone,
      'phone': phone,
      'profile_image': profile_image?.filename,
      'job_type': job_type,
      'workplace': workplace,
    };
    final error = complete_error;
    if (error != null) throw error;
    return completed_profile!;
  }
}

List<Override> _overrides(_FakeAuthRepository repository) => [
  authRepositoryProvider.overrideWithValue(repository),
  shiftTypesProvider.overrideWith((ref) async => const <ShiftTypeInfo>[]),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('일반 수정은 가입 완료 상태를 강제로 바꾸지 않고 서버 응답을 따른다', () async {
    const user = User(
      id: 'user-id',
      email: 'user@example.com',
      name: '기존 이름',
      requires_profile_setup: true,
    );
    final repository = _FakeAuthRepository()
      ..is_logged_in = true
      ..profile = user
      ..updated_profile = user.copyWith(name: '새 이름');
    final container = ProviderContainer(overrides: _overrides(repository));
    addTearDown(container.dispose);
    final notifier = container.read(authProvider.notifier);
    await notifier.checkAuthStatus();
    expect(await notifier.updateProfile(name: '새 이름'), isTrue);
    expect(container.read(authProvider).user?.name, '새 이름');
    expect(container.read(authProvider).requires_profile_setup, isTrue);
    expect(container.read(authProvider).status, AuthStatus.authenticated);
  });

  test('사진 변경 성공은 같은 URL의 이미지 캐시를 다시 조회하고 실패는 이전 프로필을 유지한다', () async {
    const user = User(
      id: 'user-id',
      email: 'user@example.com',
      name: '기존 이름',
      requires_profile_setup: false,
    );
    final repository = _FakeAuthRepository()
      ..is_logged_in = true
      ..profile = user
      ..updated_profile = user.copyWith(name: '새 이름');
    var load_count = 0;
    final container = ProviderContainer(
      overrides: [
        ..._overrides(repository),
        profileImageBytesProvider.overrideWith((ref, url) async {
          load_count += 1;
          return Uint8List(0);
        }),
      ],
    );
    addTearDown(container.dispose);
    final subscription = container.listen(
      profileImageBytesProvider('same-url'),
      (_, _) {},
    );
    addTearDown(subscription.close);
    await container.read(profileImageBytesProvider('same-url').future);
    final notifier = container.read(authProvider.notifier);
    await notifier.checkAuthStatus();
    final image = ProfileImageUpload(
      bytes: Uint8List(1),
      filename: 'profile.png',
    );
    expect(await notifier.updateProfile(profile_image: image), isTrue);
    await container.read(profileImageBytesProvider('same-url').future);
    expect(load_count, 2);
    repository.update_error = ApiException(
      code: 'PROFILE_IMAGE_STORAGE_UNAVAILABLE',
      message: '잠시 후 다시 시도해주세요.',
      statusCode: 503,
    );
    expect(await notifier.updateProfile(profile_image: image), isFalse);
    expect(container.read(authProvider).user?.name, '새 이름');
    expect(container.read(authProvider).error, '잠시 후 다시 시도해주세요.');
    expect(container.read(authProvider).is_loading, isFalse);
    expect(load_count, 2);
  });

  test('Apple 사용자 취소는 로그인 오류로 노출하지 않는다', () async {
    final repository = _FakeAuthRepository()
      ..apple_login_error = const AppleLoginCanceledException();
    final container = ProviderContainer(overrides: _overrides(repository));
    addTearDown(container.dispose);

    final notifier = container.read(authProvider.notifier);
    await notifier.checkAuthStatus();
    final success = await notifier.loginWithApple();

    expect(success, isFalse);
    expect(container.read(authProvider).status, AuthStatus.unauthenticated);
    expect(container.read(authProvider).is_loading, isFalse);
    expect(container.read(authProvider).error, isNull);
  });

  test('Google 사용자 취소는 로그인 오류로 노출하지 않는다', () async {
    final repository = _FakeAuthRepository()
      ..google_login_error = const GoogleLoginCanceledException();
    final container = ProviderContainer(overrides: _overrides(repository));
    addTearDown(container.dispose);

    final notifier = container.read(authProvider.notifier);
    await notifier.checkAuthStatus();
    final success = await notifier.loginWithGoogle();

    expect(success, isFalse);
    expect(container.read(authProvider).status, AuthStatus.unauthenticated);
    expect(container.read(authProvider).is_loading, isFalse);
    expect(container.read(authProvider).error, isNull);
  });

  test('Google 성공 응답의 requires_profile_setup을 인증 상태에 유지한다', () async {
    final repository = _FakeAuthRepository()
      ..google_login_response = AuthResponse(
        user: const User(
          id: 'google-user-id',
          email: 'google@example.com',
          name: 'Google 사용자',
          google_id: 'google-subject',
        ),
        access_token: 'access-token',
        refresh_token: 'refresh-token',
        expires_at: DateTime.utc(2026, 8, 11),
        requires_profile_setup: true,
      );
    final container = ProviderContainer(overrides: _overrides(repository));
    addTearDown(container.dispose);

    final success = await container
        .read(authProvider.notifier)
        .loginWithGoogle();
    final state = container.read(authProvider);

    expect(success, isTrue);
    expect(state.status, AuthStatus.authenticated);
    expect(state.user?.google_id, 'google-subject');
    expect(state.requires_profile_setup, isTrue);
    expect(state.error, isNull);
  });

  test('저장된 프로필이 미완료이면 앱 재시작 인증에서도 설정 화면 상태를 유지한다', () async {
    const user = User(
      id: 'user-id',
      email: 'user@example.com',
      name: '사용자',
      timezone: 'Asia/Seoul',
      phone: null,
      requires_profile_setup: true,
    );
    final repository = _FakeAuthRepository()
      ..is_logged_in = true
      ..profile = user;
    final container = ProviderContainer(overrides: _overrides(repository));
    addTearDown(container.dispose);

    await container.read(authProvider.notifier).checkAuthStatus();

    expect(container.read(authProvider).status, AuthStatus.authenticated);
    expect(container.read(authProvider).requires_profile_setup, isTrue);
  });

  test('가입 완료 성공 시 선택 정보를 전달하고 설정 필요 상태를 해제한다', () async {
    const completed_user = User(
      id: 'user-id',
      email: 'user@example.com',
      name: '김간호',
      timezone: 'Asia/Seoul',
      phone: '010-1234-5678',
      job_type: 'NURSE',
      workplace: '제일병원 중환자실',
      requires_profile_setup: false,
    );
    final repository = _FakeAuthRepository()
      ..completed_profile = completed_user;
    final container = ProviderContainer(overrides: _overrides(repository));
    addTearDown(container.dispose);

    final success = await container
        .read(authProvider.notifier)
        .completeProfileSetup(
          phone_verification_token: 'phone-proof',
          idempotency_key: 'save-key',
          name: '김간호',
          timezone: 'Asia/Seoul',
          phone: '01012345678',
          job_type: 'NURSE',
          workplace: '제일병원 중환자실',
        );

    expect(success, isTrue);
    expect(repository.completed_profile_request, {
      'name': '김간호',
      'timezone': 'Asia/Seoul',
      'phone': '01012345678',
      'profile_image': null,
      'job_type': 'NURSE',
      'workplace': '제일병원 중환자실',
    });
    expect(container.read(authProvider).user, completed_user);
    expect(container.read(authProvider).requires_profile_setup, isFalse);
    expect(container.read(authProvider).is_loading, isFalse);
  });

  test('인증 증명이 없으면 가입·변경번호 저장을 repository 호출 전에 거부한다', () async {
    final repository = _FakeAuthRepository();
    final container = ProviderContainer(overrides: _overrides(repository));
    addTearDown(container.dispose);
    final notifier = container.read(authProvider.notifier);
    expect(
      await notifier.completeProfileSetup(
        name: '사용자',
        timezone: 'Asia/Seoul',
        phone: '01012345678',
        phone_verification_token: '',
        idempotency_key: 'save-key',
      ),
      isFalse,
    );
    expect(repository.completed_profile_request, isNull);
    expect(
      container.read(authProvider).api_error?.code,
      'PHONE_VERIFICATION_REQUIRED',
    );
    expect(await notifier.updateProfile(phone: '01012345678'), isFalse);
    expect(
      container.read(authProvider).api_error?.code,
      'PHONE_VERIFICATION_REQUIRED',
    );
  });

  test('서버가 가입 미완료 또는 완료 여부 누락을 반환하면 앱 가입을 완료하지 않는다', () async {
    for (final requires_setup in [true, null]) {
      final repository = _FakeAuthRepository()
        ..completed_profile = User(
          id: 'user-id',
          email: 'user@example.com',
          name: '사용자',
          requires_profile_setup: requires_setup,
        );
      final container = ProviderContainer(overrides: _overrides(repository));
      final result = await container
          .read(authProvider.notifier)
          .completeProfileSetup(
            name: '사용자',
            timezone: 'Asia/Seoul',
            phone: '01012345678',
            phone_verification_token: 'phone-proof',
            idempotency_key: 'save-key',
          );
      expect(result, isFalse);
      expect(container.read(authProvider).user, isNull);
      expect(
        container.read(authProvider).api_error?.code,
        'PROFILE_SETUP_INCOMPLETE',
      );
      container.dispose();
    }
  });

  test('다른 기기에서 완료한 가입은 동일 계정의 완료 프로필을 조회해야 복구된다', () async {
    const initial = User(
      id: 'user-id',
      email: 'user@example.com',
      name: '사용자',
      requires_profile_setup: true,
    );
    final repository = _FakeAuthRepository()
      ..is_logged_in = true
      ..profile = initial
      ..complete_error = ApiException(
        code: 'PROFILE_ALREADY_COMPLETED',
        message: '이미 가입 프로필을 완료했습니다.',
        statusCode: 409,
      );
    final container = ProviderContainer(overrides: _overrides(repository));
    addTearDown(container.dispose);
    final notifier = container.read(authProvider.notifier);
    await notifier.checkAuthStatus();

    var notices = 0;
    Future<bool> submit() => notifier.completeProfileSetup(
      name: '사용자',
      timezone: 'Asia/Seoul',
      phone: '01012345678',
      phone_verification_token: 'phone-proof',
      idempotency_key: 'save-key',
      on_already_completed: () async => notices++,
    );

    expect(await submit(), isFalse);
    expect(
      container.read(authProvider).api_error?.code,
      'PROFILE_SETUP_INCOMPLETE',
    );

    repository.profile = initial.copyWith(
      id: 'other-id',
      requires_profile_setup: false,
    );
    expect(await submit(), isFalse);
    expect(
      container.read(authProvider).api_error?.code,
      'PROFILE_SETUP_INCOMPLETE',
    );

    repository.profile_error = ApiException(
      code: 'SERVICE_UNAVAILABLE',
      message: '프로필 조회에 실패했습니다.',
      statusCode: 503,
    );
    expect(await submit(), isFalse);
    expect(container.read(authProvider).api_error?.code, 'SERVICE_UNAVAILABLE');
    expect(container.read(authProvider).user, initial);
    expect(container.read(authProvider).requires_profile_setup, isTrue);
    expect(container.read(authProvider).is_loading, isFalse);
    expect(notices, 0);

    repository
      ..profile_error = null
      ..profile = initial.copyWith(requires_profile_setup: false);
    expect(await submit(), isTrue);
    expect(container.read(authProvider).user, repository.profile);
    expect(container.read(authProvider).requires_profile_setup, isFalse);
    expect(notices, 1);
  });

  test('푸시 설정을 사용 중인 완료 계정도 정상 로그아웃한다', () async {
    final repository = _FakeAuthRepository()
      ..is_logged_in = true
      ..profile = const User(
        id: 'user-id',
        email: 'user@example.com',
        name: '사용자',
        requires_profile_setup: false,
      );
    final container = ProviderContainer(
      overrides: [
        ..._overrides(repository),
        pushPreferencesEnabledProvider.overrideWithValue(true),
      ],
    );
    addTearDown(container.dispose);
    final notifier = container.read(authProvider.notifier);
    await notifier.checkAuthStatus();
    container.read(pushCoordinatorProvider);

    expect(await notifier.logout(), isTrue);
    expect(repository.logout_count, 1);
    expect(container.read(authProvider).status, AuthStatus.unauthenticated);
    expect(container.read(authProvider).error, isNull);
  });

  test('탈퇴 접수 성공 시 계정 상태를 비인증으로 전환한다', () async {
    const user = User(id: 'user-id', email: 'user@example.com', name: '사용자');
    final repository = _FakeAuthRepository()
      ..is_logged_in = true
      ..profile = user;
    final container = ProviderContainer(overrides: _overrides(repository));
    addTearDown(container.dispose);

    final notifier = container.read(authProvider.notifier);
    await notifier.checkAuthStatus();
    final result = await notifier.deleteAccount();

    expect(result, AccountDeletionResult.accepted);
    expect(repository.delete_account_count, 1);
    expect(container.read(authProvider).status, AuthStatus.unauthenticated);
  });

  for (final operation in [
    'logout',
    'accepted',
    'unauthorized',
    'in_progress',
    'reauthentication',
  ]) {
    test('$operation 경로는 세션 종료 여부에 맞춰 위젯 데이터를 정리한다', () async {
      const user = User(id: 'user-id', email: 'user@example.com', name: '사용자');
      final repository = _FakeAuthRepository()
        ..is_logged_in = true
        ..profile = user;
      if (operation == 'unauthorized' ||
          operation == 'in_progress' ||
          operation == 'reauthentication') {
        repository.delete_account_error = ApiException(
          code: operation == 'in_progress'
              ? 'ACCOUNT_DELETION_IN_PROGRESS'
              : (operation == 'reauthentication'
                    ? 'REAUTHENTICATION_REQUIRED'
                    : 'UNAUTHORIZED'),
          message: '',
          statusCode: operation == 'unauthorized' ? 401 : 403,
        );
      }
      final probe = _WidgetCleanupProbe();
      final container = ProviderContainer(
        overrides: [
          ..._overrides(repository),
          widgetSyncCoordinatorProvider.overrideWithValue(probe),
        ],
      );
      addTearDown(container.dispose);
      final notifier = container.read(authProvider.notifier);
      await notifier.checkAuthStatus();
      if (operation == 'logout') {
        await notifier.logout();
      } else {
        await notifier.deleteAccount();
      }
      expect(probe.cleanups, operation == 'reauthentication' ? 0 : 1);
      expect(
        container.read(authProvider).status,
        operation == 'reauthentication'
            ? AuthStatus.authenticated
            : AuthStatus.unauthenticated,
      );
    });
  }

  test('Google 연결 재인증은 로그인 상태를 보존하고 재로그인을 안내한다', () async {
    const user = User(id: 'user-id', email: 'user@example.com', name: '사용자');
    final repository = _FakeAuthRepository()
      ..is_logged_in = true
      ..profile = user
      ..delete_account_error =
          const GoogleAccountDeletionReauthenticationRequiredException();
    final container = ProviderContainer(overrides: _overrides(repository));
    addTearDown(container.dispose);
    final notifier = container.read(authProvider.notifier);
    await notifier.checkAuthStatus();
    expect(
      await notifier.deleteAccount(),
      AccountDeletionResult.reauthentication_required,
    );
    expect(container.read(authProvider).status, AuthStatus.authenticated);
    expect(container.read(authProvider).user, same(user));
    expect(container.read(authProvider).is_loading, isFalse);
    expect(container.read(authProvider).error, isNull);
  });

  for (final error in <Object>[
    const GoogleLoginUnavailableException('Google 연결을 확인하지 못했습니다.'),
    Exception('private-native-message'),
  ]) {
    test('탈퇴 오류 $error 는 SDK 원문을 노출하지 않는다', () async {
      const user = User(id: 'user-id', email: 'user@example.com', name: '사용자');
      final repository = _FakeAuthRepository()
        ..is_logged_in = true
        ..profile = user
        ..delete_account_error = error;
      final container = ProviderContainer(overrides: _overrides(repository));
      addTearDown(container.dispose);
      final notifier = container.read(authProvider.notifier);
      await notifier.checkAuthStatus();
      expect(await notifier.deleteAccount(), AccountDeletionResult.failed);
      expect(container.read(authProvider).status, AuthStatus.authenticated);
      expect(container.read(authProvider).is_loading, isFalse);
      expect(
        container.read(authProvider).error,
        isNot(contains('private-native-message')),
      );
      if (error is GoogleLoginUnavailableException) {
        expect(container.read(authProvider).error, error.message);
      }
    });
  }

  test('재인증 필요 시 인증 상태를 유지하고 별도 결과를 반환한다', () async {
    const user = User(id: 'user-id', email: 'user@example.com', name: '사용자');
    final repository = _FakeAuthRepository()
      ..is_logged_in = true
      ..profile = user
      ..delete_account_error = ApiException(
        code: 'REAUTHENTICATION_REQUIRED',
        message: '다시 로그인해주세요.',
        statusCode: 403,
        request_id: 'request-id',
      );
    final container = ProviderContainer(overrides: _overrides(repository));
    addTearDown(container.dispose);

    final notifier = container.read(authProvider.notifier);
    await notifier.checkAuthStatus();
    final result = await notifier.deleteAccount();

    expect(result, AccountDeletionResult.reauthentication_required);
    expect(container.read(authProvider).status, AuthStatus.authenticated);
    expect(container.read(authProvider).is_loading, isFalse);
    expect(container.read(authProvider).error, isNull);
  });
}

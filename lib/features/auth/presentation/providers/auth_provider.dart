// ignore_for_file: constant_identifier_names, non_constant_identifier_names

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/push/push_providers.dart';
import '../../../../core/widgets/profile_image.dart';
import '../../../calendar/presentation/providers/calendar_range_provider.dart';
import '../../../calendar/presentation/providers/shift_template_settings_provider.dart';
import '../../../calendar/presentation/providers/shift_types_provider.dart';
import '../../../friend/presentation/providers/friend_calendar_range_provider.dart';
import '../../../friend/presentation/providers/friend_provider.dart';
import '../../../friend/presentation/providers/notification_provider.dart';
import '../../../group/application/group_calendar_provider.dart';
import '../../../group/application/group_providers.dart';
import '../../../home_widget/application/widget_sync_coordinator.dart';
import '../../../shift_alarm/application/shift_alarm_coordinator.dart';
import '../../data/models/apple_auth_models.dart';
import '../../data/services/firebase_phone_auth_service.dart';
import '../../application/phone_verification_controller.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../data/services/google_login_service.dart';
import '../../domain/entities/user.dart';
import '../../domain/entities/profile_image_upload.dart';

/// 인증 상태
enum AuthStatus {
  /// 초기 상태 (로딩 중)
  initial,

  /// 인증됨 (로그인 상태)
  authenticated,

  /// 인증 안됨 (로그아웃 상태)
  unauthenticated,
}

enum AccountDeletionResult {
  accepted,
  reauthentication_required,
  session_ended,
  failed,
}

/// 인증 상태 모델
class AuthState {
  final AuthStatus status;
  final User? user;
  final bool requires_profile_setup;
  final String? error;
  final ApiException? api_error;
  final bool is_loading;

  const AuthState({
    this.status = AuthStatus.initial,
    this.user,
    this.requires_profile_setup = false,
    this.error,
    this.api_error,
    this.is_loading = false,
  });

  AuthState copyWith({
    AuthStatus? status,
    User? user,
    bool? requires_profile_setup,
    String? error,
    ApiException? api_error,
    bool? is_loading,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: user ?? this.user,
      requires_profile_setup:
          requires_profile_setup ?? this.requires_profile_setup,
      error: error,
      api_error: api_error,
      is_loading: is_loading ?? this.is_loading,
    );
  }
}

/// 인증 상태 Provider
final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final repository = ref.watch(authRepositoryProvider);
  return AuthNotifier(repository, ref);
});

/// 인증 상태 Notifier
class AuthNotifier extends StateNotifier<AuthState> {
  final AuthRepository _repository;
  final Ref _ref;

  AuthNotifier(this._repository, this._ref) : super(const AuthState());

  void _cancelPhoneVerification() {
    _ref.invalidate(phone_verification_controller_provider);
    unawaited(
      _ref
          .read(firebase_phone_auth_service_provider)
          .clearSessions()
          .catchError((Object _) {}),
    );
  }

  void _invalidateAccountScopedProviders() {
    _cancelPhoneVerification();
    _ref.invalidate(profileImageBytesProvider);
    _ref.invalidate(calendarRangeProvider);
    _ref.invalidate(friendCalendarRangeProvider);
    _ref.invalidate(shiftTypeDisplayUpdatesProvider);
    _ref.invalidate(shiftTypesProvider);
    _ref.invalidate(shiftTemplateSettingsProvider);
    _ref.invalidate(friendListProvider);
    _ref.invalidate(searchUserProvider);
    _ref.invalidate(friendRequestsProvider);
    _ref.invalidate(notificationProvider);
    _ref.invalidate(groupListProvider);
    _ref.invalidate(groupDetailProvider);
    _ref.invalidate(groupCalendarRangeProvider);
    _ref.invalidate(receivedGroupInvitationsProvider);
  }

  /// 초기 인증 상태 확인
  Future<void> checkAuthStatus() async {
    state = state.copyWith(is_loading: true);

    try {
      final isLoggedIn = await _repository.isLoggedIn();

      if (isLoggedIn) {
        final user = await _repository.getProfile();
        state = AuthState(
          status: AuthStatus.authenticated,
          user: user,
          requires_profile_setup:
              user.requires_profile_setup ??
              (user.phone == null || user.phone!.trim().isEmpty),
        );
      } else {
        state = const AuthState(status: AuthStatus.unauthenticated);
      }
    } catch (e) {
      state = const AuthState(status: AuthStatus.unauthenticated);
    }
  }

  /// 카카오 로그인
  Future<bool> loginWithKakao() async {
    state = state.copyWith(is_loading: true, error: null);

    try {
      final authResponse = await _repository.loginWithKakao();

      _invalidateAccountScopedProviders();

      state = AuthState(
        status: AuthStatus.authenticated,
        user: authResponse.user,
        requires_profile_setup: authResponse.requires_profile_setup,
      );

      return true;
    } catch (e) {
      final errorMessage = e is ApiException
          ? e.message
          : e.toString().replaceAll('Exception: ', '');
      state = state.copyWith(
        is_loading: false,
        error: errorMessage,
        api_error: e is ApiException ? e : null,
      );
      return false;
    }
  }

  /// 네이버 로그인
  Future<bool> loginWithNaver() async {
    state = state.copyWith(is_loading: true, error: null);

    try {
      final authResponse = await _repository.loginWithNaver();

      _invalidateAccountScopedProviders();

      state = AuthState(
        status: AuthStatus.authenticated,
        user: authResponse.user,
        requires_profile_setup: authResponse.requires_profile_setup,
      );

      return true;
    } catch (e) {
      final errorMessage = e is ApiException
          ? e.message
          : e.toString().replaceAll('Exception: ', '');
      state = state.copyWith(
        is_loading: false,
        error: errorMessage,
        api_error: e is ApiException ? e : null,
      );
      return false;
    }
  }

  /// Google 로그인
  Future<bool> loginWithGoogle() async {
    state = state.copyWith(is_loading: true, error: null);

    try {
      final authResponse = await _repository.loginWithGoogle();

      _invalidateAccountScopedProviders();

      state = AuthState(
        status: AuthStatus.authenticated,
        user: authResponse.user,
        requires_profile_setup: authResponse.requires_profile_setup,
      );

      return true;
    } on GoogleLoginCanceledException {
      state = state.copyWith(is_loading: false, error: null);
      return false;
    } catch (e) {
      final errorMessage = e is ApiException
          ? e.message
          : e.toString().replaceAll('Exception: ', '');
      state = state.copyWith(
        is_loading: false,
        error: errorMessage,
        api_error: e is ApiException ? e : null,
      );
      return false;
    }
  }

  /// Apple 로그인
  Future<bool> loginWithApple() async {
    state = state.copyWith(is_loading: true, error: null);

    try {
      final authResponse = await _repository.loginWithApple();

      _invalidateAccountScopedProviders();

      state = AuthState(
        status: AuthStatus.authenticated,
        user: authResponse.user,
        requires_profile_setup: authResponse.requires_profile_setup,
      );

      return true;
    } on AppleLoginCanceledException {
      state = state.copyWith(is_loading: false, error: null);
      return false;
    } catch (e) {
      final errorMessage = e is ApiException
          ? e.message
          : e.toString().replaceAll('Exception: ', '');
      state = state.copyWith(
        is_loading: false,
        error: errorMessage,
        api_error: e is ApiException ? e : null,
      );
      return false;
    }
  }

  /// 프로필 수정
  Future<bool> updateProfile({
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
    state = state.copyWith(is_loading: true, error: null);

    try {
      if (phone != null &&
          (phone_verification_token == null ||
              phone_verification_token.trim().isEmpty)) {
        throw ApiException(
          code: 'PHONE_VERIFICATION_REQUIRED',
          message: '휴대폰 인증을 완료해주세요.',
        );
      }
      final updatedUser = await _repository.updateProfile(
        name: name,
        timezone: timezone,
        profile_image_url: profile_image_url,
        profile_image: profile_image,
        phone: phone,
        phone_verification_token: phone_verification_token,
        idempotency_key: idempotency_key,
        job_type: job_type,
        workplace: workplace,
      );

      if (profile_image != null) _ref.invalidate(profileImageBytesProvider);
      state = state.copyWith(
        user: updatedUser,
        requires_profile_setup:
            updatedUser.requires_profile_setup ?? state.requires_profile_setup,
        is_loading: false,
      );

      return true;
    } catch (e) {
      final errorMessage = e is ApiException
          ? e.message
          : e.toString().replaceAll('Exception: ', '');
      state = state.copyWith(
        is_loading: false,
        error: errorMessage,
        api_error: e is ApiException ? e : null,
      );
      return false;
    }
  }

  /// 신규 가입 필수·선택 프로필 저장 및 완료 처리
  Future<bool> completeProfileSetup({
    required String name,
    required String timezone,
    required String phone,
    required String phone_verification_token,
    required String idempotency_key,
    ProfileImageUpload? profile_image,
    String? job_type,
    String? workplace,
    Future<void> Function()? on_already_completed,
  }) async {
    final submitting_state = state.copyWith(is_loading: true);
    state = submitting_state;

    try {
      if (phone_verification_token.trim().isEmpty) {
        throw ApiException(
          code: 'PHONE_VERIFICATION_REQUIRED',
          message: '휴대폰 인증을 완료해주세요.',
        );
      }
      User updated_user;
      var already_completed = false;
      try {
        updated_user = await _repository.completeProfile(
          name: name,
          timezone: timezone,
          phone: phone,
          phone_verification_token: phone_verification_token,
          idempotency_key: idempotency_key,
          profile_image: profile_image,
          job_type: job_type,
          workplace: workplace,
        );
      } on ApiException catch (error) {
        if (error.code != 'PROFILE_ALREADY_COMPLETED' ||
            submitting_state.status != AuthStatus.authenticated ||
            !submitting_state.requires_profile_setup ||
            submitting_state.user == null) {
          rethrow;
        }
        if (!mounted || !identical(state, submitting_state)) return false;
        updated_user = await _repository.getProfile();
        already_completed = true;
      }

      if (!mounted || !identical(state, submitting_state)) return false;
      if (updated_user.requires_profile_setup != false ||
          (already_completed && updated_user.id != submitting_state.user?.id)) {
        throw ApiException(
          code: 'PROFILE_SETUP_INCOMPLETE',
          message: '가입 완료 결과를 확인하지 못했어요. 다시 시도해주세요.',
        );
      }
      if (already_completed && on_already_completed != null) {
        await on_already_completed();
        if (!mounted || !identical(state, submitting_state)) return false;
      }
      state = state.copyWith(
        user: updated_user,
        requires_profile_setup: false,
        is_loading: false,
      );
      return true;
    } catch (error) {
      if (!mounted || !identical(state, submitting_state)) return false;
      final error_message = error is ApiException
          ? error.message
          : error.toString().replaceAll('Exception: ', '');
      state = state.copyWith(
        is_loading: false,
        error: error_message,
        api_error: error is ApiException ? error : null,
      );
      return false;
    }
  }

  /// 미완료 가입은 현재 기기 로그아웃으로 종료한다.
  Future<bool> cancelProfileSetup() async {
    if (!state.requires_profile_setup) return false;
    return logout();
  }

  /// 현재 기기의 로그인 세션을 종료한다.
  Future<bool> logout() async {
    if (state.status != AuthStatus.authenticated || state.is_loading) {
      return false;
    }
    state = state.copyWith(is_loading: true);
    if (!state.requires_profile_setup) _cancelPhoneVerification();

    try {
      if (_ref.exists(pushCoordinatorProvider)) {
        await _ref.read(pushCoordinatorProvider).stopAuthenticated();
      }
      await _ref.read(shiftAlarmProvider.notifier).endSession();
      await _ref.read(widgetSyncCoordinatorProvider).setSession();
      await _repository.logout();
    } catch (_) {
      if (mounted) {
        state = state.copyWith(
          is_loading: false,
          error: '기기 로그인 정보를 정리하지 못했어요. 다시 시도해주세요.',
        );
      }
      return false;
    }

    if (!mounted) return false;
    _invalidateAccountScopedProviders();
    state = const AuthState(status: AuthStatus.unauthenticated);
    return true;
  }

  /// 소셜 연결 해제와 서버 탈퇴 접수를 순차적으로 실행한다.
  Future<AccountDeletionResult> deleteAccount() async {
    _cancelPhoneVerification();
    final user = state.user;
    if (user == null) {
      await _ref.read(shiftAlarmProvider.notifier).endSession();
      await _ref.read(widgetSyncCoordinatorProvider).setSession();
      state = const AuthState(status: AuthStatus.unauthenticated);
      return AccountDeletionResult.session_ended;
    }

    state = state.copyWith(is_loading: true, error: null);

    try {
      await _repository.deleteAccount(user);
      await _ref
          .read(shiftAlarmProvider.notifier)
          .endSession(deleted_owner: user.id);
      await _ref.read(widgetSyncCoordinatorProvider).setSession();
      _invalidateAccountScopedProviders();
      state = const AuthState(status: AuthStatus.unauthenticated);
      return AccountDeletionResult.accepted;
    } on GoogleAccountDeletionReauthenticationRequiredException {
      state = state.copyWith(is_loading: false, error: null);
      return AccountDeletionResult.reauthentication_required;
    } on GoogleLoginUnavailableException catch (error) {
      state = state.copyWith(is_loading: false, error: error.message);
      return AccountDeletionResult.failed;
    } on ApiException catch (error) {
      if (error.request_id != null) {
        debugPrint('회원 탈퇴 실패 request_id=${error.request_id}');
      }

      if (error.code == 'REAUTHENTICATION_REQUIRED') {
        state = state.copyWith(is_loading: false, error: null);
        return AccountDeletionResult.reauthentication_required;
      }

      if (error.statusCode == 401 ||
          error.code == 'ACCOUNT_DELETION_IN_PROGRESS') {
        await _ref
            .read(shiftAlarmProvider.notifier)
            .endSession(
              deleted_owner: error.code == 'ACCOUNT_DELETION_IN_PROGRESS'
                  ? user.id
                  : null,
            );
        await _ref.read(widgetSyncCoordinatorProvider).setSession();
        _invalidateAccountScopedProviders();
        state = const AuthState(status: AuthStatus.unauthenticated);
        return AccountDeletionResult.session_ended;
      }

      state = state.copyWith(is_loading: false, error: error.message);
      return AccountDeletionResult.failed;
    } catch (error) {
      state = state.copyWith(
        is_loading: false,
        error: '회원 탈퇴를 처리하지 못했습니다. 잠시 후 다시 시도해주세요.',
      );
      return AccountDeletionResult.failed;
    }
  }

  /// 에러 초기화
  void clearError() {
    state = state.copyWith(error: null);
  }
}

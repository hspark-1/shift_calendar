// ignore_for_file: non_constant_identifier_names

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../constants/api_constants.dart';
import '../services/token_service.dart';
import 'account_request_scope.dart';

/// Dio 인스턴스 Provider
final dioProvider = Provider<Dio>((ref) {
  return ApiClient.createDio(token_service: ref.watch(tokenServiceProvider));
});

/// API 클라이언트 설정
class ApiClient {
  ApiClient._();

  /// Dio 인스턴스 생성
  static Dio createDio({TokenService? token_service}) {
    final dio = Dio(
      BaseOptions(
        baseUrl: ApiConstants.base_url,
        connectTimeout: Duration(seconds: ApiConstants.connection_timeout),
        receiveTimeout: Duration(seconds: ApiConstants.receive_timeout),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    // 인터셉터 추가
    dio.interceptors.add(_createLogInterceptor());
    dio.interceptors.add(
      _createAuthInterceptor(dio, token_service ?? TokenService()),
    );

    return dio;
  }

  /// 로깅 인터셉터
  static Interceptor _createLogInterceptor() {
    return InterceptorsWrapper(
      onRequest: (options, handler) {
        debugPrint('🚀 REQUEST[${options.method}] => PATH: ${options.path}');
        return handler.next(options);
      },
      onResponse: (response, handler) {
        debugPrint(
          '✅ RESPONSE[${response.statusCode}] => PATH: ${response.requestOptions.path}',
        );
        return handler.next(response);
      },
      onError: (error, handler) {
        debugPrint(
          '❌ ERROR[${error.response?.statusCode}] => PATH: ${error.requestOptions.path}',
        );
        return handler.next(error);
      },
    );
  }

  /// 인증 인터셉터
  static Interceptor _createAuthInterceptor(
    Dio dio,
    TokenService tokenService,
  ) {
    // ignore: constant_identifier_names
    const generation_key = 'auth_session_generation';
    Future<bool>? refresh_future;
    int? refresh_generation;

    Future<String?> readScopedAccessToken(AccountRequestScope scope) async {
      try {
        final token = await tokenService.getAccessToken();
        return scope.accepts(token) ? token : null;
      } catch (_) {
        // Unavailable secure storage must finish this best-effort request.
        return null;
      }
    }

    Future<void> clearCurrentTokens(int generation) async {
      try {
        await tokenService.clearTokensForSession(generation);
      } catch (_) {
        // Preserve the original HTTP error even if secure storage is unavailable.
      }
    }

    Future<bool> performRefresh(
      int generation,
      AccountRequestScope? scope,
    ) async {
      try {
        final refresh_token_value = await tokenService.getRefreshToken();
        if (refresh_token_value == null ||
            !tokenService.isCurrentSession(generation)) {
          return false;
        }
        if (scope != null &&
            (!scope.accepts(refresh_token_value) ||
                !scope.accepts(await tokenService.getAccessToken()))) {
          return false;
        }

        // 토큰 갱신 요청
        final response = await dio.post(
          ApiConstants.auth_refresh,
          data: {'refresh_token': refresh_token_value},
          options: Options(
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
          ),
        );

        if (response.data['success'] == true) {
          final data = response.data['data'] as Map<String, dynamic>;
          final new_access_token = data['access_token'] as String;
          final new_refresh_token = data['refresh_token'] as String;

          // expires_at이 int(milliseconds) 또는 String(ISO 8601)일 수 있음
          final expires_at_raw = data['expires_at'];
          final DateTime expires_at;
          if (expires_at_raw is int) {
            expires_at = DateTime.fromMillisecondsSinceEpoch(
              expires_at_raw,
              isUtc: true,
            );
          } else {
            expires_at = DateTime.parse(expires_at_raw as String);
          }

          // Scoped refresh must not overwrite a new login's tokens.
          if (scope != null &&
              (!scope.accepts(new_access_token) ||
                  !scope.accepts(new_refresh_token) ||
                  !scope.accepts(await tokenService.getAccessToken()))) {
            return false;
          }
          return await tokenService.saveRefreshedTokens(
            generation: generation,
            previous_refresh_token: refresh_token_value,
            access_token: new_access_token,
            refresh_token: new_refresh_token,
            expires_at: expires_at,
            can_save: scope == null
                ? null
                : () => !scope.cancel_token.isCancelled,
          );
        }
        return false;
      } catch (e) {
        return false;
      }
    }

    Future<bool> refreshToken(int generation, AccountRequestScope? scope) {
      if (!tokenService.isCurrentSession(generation)) {
        return Future.value(false);
      }
      final in_flight = refresh_future;
      if (in_flight != null && refresh_generation == generation) {
        return in_flight;
      }

      final future = performRefresh(generation, scope);
      refresh_future = future;
      refresh_generation = generation;
      future.whenComplete(() {
        if (identical(refresh_future, future)) refresh_future = null;
      });
      return future;
    }

    return InterceptorsWrapper(
      onRequest: (options, handler) async {
        // 인증이 필요없는 엔드포인트는 스킵
        if (_isPublicEndpoint(options.path)) {
          return handler.next(options);
        }

        final scope =
            options.extra[AccountRequestScope.extra_key]
                as AccountRequestScope?;
        final generation =
            options.extra.putIfAbsent(
                  generation_key,
                  () => tokenService.session_generation,
                )
                as int;
        if (!tokenService.isCurrentSession(generation)) {
          return handler.reject(_scopeMismatch(options));
        }
        if (scope != null && await readScopedAccessToken(scope) == null) {
          return handler.reject(_scopeMismatch(options));
        }
        // 만료 임박 시 미리 갱신
        final skip_auth_refresh = options.extra['skip_auth_refresh'] == true;
        try {
          if (!skip_auth_refresh && await tokenService.isTokenExpired()) {
            await refreshToken(generation, scope);
          }
          // 저장된 토큰을 헤더에 추가
          final token = scope == null
              ? await tokenService.getAccessToken()
              : await readScopedAccessToken(scope);
          if (!tokenService.isCurrentSession(generation) ||
              (scope != null && !scope.accepts(token))) {
            return handler.reject(_scopeMismatch(options));
          }
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          return handler.next(options);
        } catch (error) {
          return handler.reject(
            DioException(requestOptions: options, error: error),
          );
        }
      },
      onError: (error, handler) async {
        if (_isPublicEndpoint(error.requestOptions.path)) {
          return handler.next(error);
        }

        final scope =
            error.requestOptions.extra[AccountRequestScope.extra_key]
                as AccountRequestScope?;
        final generation = error.requestOptions.extra[generation_key] as int?;
        if (generation == null) return handler.next(error);
        if (!tokenService.isCurrentSession(generation)) {
          return handler.next(_scopeMismatch(error.requestOptions));
        }
        if (scope != null && await readScopedAccessToken(scope) == null) {
          return handler.next(_scopeMismatch(error.requestOptions));
        }
        // 401 에러 시 토큰 갱신 처리
        if (error.response?.statusCode == 401 &&
            error.requestOptions.extra['skip_auth_refresh'] != true) {
          if (error.requestOptions.extra['auth_retry_attempted'] == true) {
            if (scope == null) {
              await clearCurrentTokens(generation);
            }
            return handler.next(error);
          }
          final refreshed = await refreshToken(generation, scope);
          if (!tokenService.isCurrentSession(generation)) {
            return handler.next(_scopeMismatch(error.requestOptions));
          }

          if (refreshed) {
            // 원래 요청 재시도
            final options = error.requestOptions;
            final String? new_token;
            try {
              new_token = scope == null
                  ? await tokenService.getAccessToken()
                  : await readScopedAccessToken(scope);
            } catch (_) {
              return handler.next(error);
            }
            if (!tokenService.isCurrentSession(generation) ||
                (scope != null && !scope.accepts(new_token))) {
              return handler.next(_scopeMismatch(options));
            }
            if (new_token != null) {
              options.headers['Authorization'] = 'Bearer $new_token';
              options.extra['auth_retry_attempted'] = true;
              final request_data = options.data;
              if (request_data is FormData) options.data = request_data.clone();

              try {
                final retryResponse = await dio.fetch(options);
                return handler.resolve(retryResponse);
              } on DioException catch (retry_error) {
                return handler.next(retry_error);
              } catch (_) {
                return handler.next(error);
              }
            }
          } else if (scope == null) {
            // 갱신 실패 → 로그아웃 처리 (토큰 삭제)
            await clearCurrentTokens(generation);
          }
        }
        return handler.next(error);
      },
    );
  }

  static DioException _scopeMismatch(RequestOptions options) => DioException(
    requestOptions: options,
    type: DioExceptionType.cancel,
    error: 'Account session changed',
  );

  /// 인증이 필요없는 엔드포인트인지 확인
  static bool _isPublicEndpoint(String path) {
    const publicEndpoints = [
      ApiConstants.app_version_policy,
      ApiConstants.auth_kakao_token,
      ApiConstants.auth_naver_token,
      ApiConstants.auth_google_token,
      ApiConstants.auth_apple_challenge,
      ApiConstants.auth_apple,
      ApiConstants.auth_apple_callback,
      ApiConstants.auth_login,
      ApiConstants.auth_register,
      ApiConstants.auth_refresh,
      // 전달할 리프레시 토큰은 로그아웃 요청 본문에 이미 들어 있다.
      ApiConstants.auth_logout,
    ];
    return publicEndpoints.contains(path);
  }
}

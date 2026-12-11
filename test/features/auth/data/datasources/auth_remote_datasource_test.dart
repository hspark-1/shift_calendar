// ignore_for_file: non_constant_identifier_names, constant_identifier_names

import 'dart:async';
import 'dart:typed_data';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shift_mate/core/network/api_client.dart';
import 'package:shift_mate/core/services/token_service.dart';
import 'package:shift_mate/core/constants/api_constants.dart';
import 'package:shift_mate/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:shift_mate/features/auth/data/models/apple_auth_models.dart';
import 'package:shift_mate/features/auth/domain/entities/user.dart';
import 'package:shift_mate/features/auth/domain/entities/profile_image_upload.dart';
import 'package:shift_mate/core/network/api_exception.dart';

class _ProfileUploadAdapter implements HttpClientAdapter {
  final bool require_refresh;
  final bool reject_after_refresh;
  final Future<void> Function()? before_refresh_response;
  final requests =
      <
        ({
          String path,
          String? auth,
          String? content_type,
          String? save_key,
          String body,
        })
      >[];
  int profile_request_count = 0;

  _ProfileUploadAdapter({
    this.require_refresh = false,
    this.reject_after_refresh = false,
    this.before_refresh_response,
  });

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final bytes = await requestStream!.fold<List<int>>(
      [],
      (result, chunk) => result..addAll(chunk),
    );
    requests.add((
      path: options.path,
      auth: options.headers['Authorization'] as String?,
      content_type: options.contentType,
      save_key: options.headers['Idempotency-Key'] as String?,
      body: utf8.decode(bytes, allowMalformed: true),
    ));
    if (options.path == ApiConstants.auth_refresh) {
      await before_refresh_response?.call();
      return ResponseBody.fromString(
        jsonEncode({
          'success': true,
          'data': {
            'access_token': 'new-token',
            'refresh_token': 'new-refresh-token',
            'expires_at': DateTime.now()
                .add(const Duration(hours: 1))
                .toIso8601String(),
          },
        }),
        200,
        headers: {
          Headers.contentTypeHeader: ['application/json'],
        },
      );
    }
    profile_request_count += 1;
    if (require_refresh && profile_request_count == 1) {
      return ResponseBody.fromString(
        jsonEncode({'success': false}),
        401,
        headers: {
          Headers.contentTypeHeader: ['application/json'],
        },
      );
    }
    if (reject_after_refresh) {
      return ResponseBody.fromString(
        jsonEncode({
          'success': false,
          'error': {
            'code': 'PHONE_VERIFICATION_EXPIRED',
            'message': '다시 인증해주세요.',
          },
          'request_id': 'proof-expired-request',
        }),
        410,
        headers: {
          Headers.contentTypeHeader: ['application/json'],
        },
      );
    }
    return ResponseBody.fromString(
      jsonEncode({
        'success': true,
        'data': {
          'user_id': 'user-id',
          'email': 'user@example.com',
          'name': '사용자',
          'profile_image_url': '/api/v1/profile-images/user-id',
          'requires_profile_setup': false,
        },
      }),
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final replace_session in [false, true]) {
    test(
      '늦은 일반 요청 갱신이 로컬 종료 후 토큰을 되살리지 않는다 (재로그인: $replace_session)',
      () async {
        FlutterSecureStorage.setMockInitialValues({});
        final tokens = TokenService();
        final expiry = DateTime.now().add(const Duration(hours: 1));
        await tokens.saveTokens(
          access_token: 'old-access',
          refresh_token: 'old-refresh',
          expires_at: expiry,
        );
        final entered = Completer<void>();
        final release = Completer<void>();
        final adapter = _ProfileUploadAdapter(
          require_refresh: true,
          before_refresh_response: () {
            entered.complete();
            return release.future;
          },
        );
        final dio = ApiClient.createDio(token_service: tokens)
          ..httpClientAdapter = adapter;
        addTearDown(dio.close);
        final result = expectLater(
          dio.post<Object?>(ApiConstants.auth_profile, data: {'name': '변경'}),
          throwsA(
            isA<DioException>().having(
              (error) => error.type,
              'type',
              DioExceptionType.cancel,
            ),
          ),
        );
        await entered.future;
        await tokens.clearTokens();
        if (replace_session) {
          await tokens.saveTokens(
            access_token: 'current-access',
            refresh_token: 'current-refresh',
            expires_at: expiry,
          );
        }
        release.complete();
        await result;
        expect(adapter.profile_request_count, 1);
        expect(
          await tokens.getAccessToken(),
          replace_session ? 'current-access' : null,
        );
        expect(
          await tokens.getRefreshToken(),
          replace_session ? 'current-refresh' : null,
        );
        expect(await tokens.getExpiresAt(), replace_session ? expiry : null);
      },
    );
  }

  test('만료된 액세스 토큰이 있어도 서버 로그아웃 요청은 토큰을 갱신하지 않는다', () async {
    FlutterSecureStorage.setMockInitialValues({
      'access_token': 'expired-access',
      'refresh_token': 'current-refresh',
      'expires_at': DateTime.utc(2000).toIso8601String(),
    });
    final adapter = _ProfileUploadAdapter();
    final dio = ApiClient.createDio()..httpClientAdapter = adapter;
    addTearDown(dio.close);
    const installation_id = '00000000-0000-4000-8000-000000000001';

    await AuthRemoteDataSource(dio).logout('current-refresh', installation_id);

    final request = adapter.requests.single;
    expect(request.path, ApiConstants.auth_logout);
    expect(request.auth, isNull);
    expect(jsonDecode(request.body), {
      'refresh_token': 'current-refresh',
      'installation_id': installation_id,
    });
  });

  group('AuthRemoteDataSource.deleteAccount', () {
    test('DELETE /auth/account에 boolean confirmation true를 전송한다', () async {
      final dio = Dio(
        BaseOptions(baseUrl: 'https://stage-api.shiftmate.co.kr/api/v1'),
      );
      RequestOptions? captured_request;
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            captured_request = options;
            handler.resolve(
              Response<Map<String, dynamic>>(
                requestOptions: options,
                statusCode: 202,
                data: {
                  'success': true,
                  'data': {
                    'deletion_request_id': 'deletion-id',
                    'status': 'PENDING',
                    'requested_at': '2026-08-14T02:30:00.000Z',
                  },
                  'request_id': 'request-id',
                },
              ),
            );
          },
        ),
      );

      await AuthRemoteDataSource(dio).deleteAccount();

      expect(captured_request?.method, 'DELETE');
      expect(captured_request?.path, ApiConstants.auth_account);
      expect(captured_request?.data, {'confirmation': true});
      expect(captured_request?.extra['skip_auth_refresh'], isTrue);
    });

    test(
      'REAUTHENTICATION_REQUIRED와 request_id를 ApiException으로 보존한다',
      () async {
        final dio = Dio(
          BaseOptions(baseUrl: 'https://stage-api.shiftmate.co.kr/api/v1'),
        );
        dio.interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              handler.reject(
                DioException(
                  requestOptions: options,
                  response: Response<Map<String, dynamic>>(
                    requestOptions: options,
                    statusCode: 403,
                    data: {
                      'success': false,
                      'error': {
                        'code': 'REAUTHENTICATION_REQUIRED',
                        'message': '회원 탈퇴를 위해 다시 로그인해주세요.',
                      },
                      'request_id': 'server-request-id',
                    },
                  ),
                ),
              );
            },
          ),
        );

        await expectLater(
          AuthRemoteDataSource(dio).deleteAccount(),
          throwsA(
            isA<ApiException>()
                .having(
                  (error) => error.code,
                  'code',
                  'REAUTHENTICATION_REQUIRED',
                )
                .having(
                  (error) => error.request_id,
                  'request_id',
                  'server-request-id',
                ),
          ),
        );
      },
    );
  });

  group('AuthRemoteDataSource.loginWithNaverToken', () {
    test('POST /auth/naver/token으로 네이버 Access Token을 전송한다', () async {
      final dio = Dio(
        BaseOptions(baseUrl: 'https://stage-api.shiftmate.co.kr/api/v1'),
      );
      RequestOptions? captured_request;

      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            captured_request = options;
            handler.resolve(
              Response<Map<String, dynamic>>(
                requestOptions: options,
                statusCode: 200,
                data: {
                  'success': true,
                  'message': '로그인 성공',
                  'data': {
                    'user': {
                      'user_id': 'naver-user-id',
                      'email': 'naver@example.com',
                      'name': '네이버 사용자',
                    },
                    'access_token': 'app-access-token',
                    'refresh_token': 'app-refresh-token',
                    'expires_at': '2026-07-27T00:00:00.000Z',
                  },
                },
              ),
            );
          },
        ),
      );

      final data_source = AuthRemoteDataSource(dio);
      final auth_response = await data_source.loginWithNaverToken(
        'naver-access-token',
      );

      expect(captured_request, isNotNull);
      expect(captured_request!.method, 'POST');
      expect(captured_request!.path, ApiConstants.auth_naver_token);
      expect(captured_request!.data, {'access_token': 'naver-access-token'});
      expect(auth_response.user.id, 'naver-user-id');
      expect(auth_response.access_token, 'app-access-token');
    });
  });

  group('AuthRemoteDataSource.loginWithKakaoToken', () {
    test('POST /auth/kakao/token으로 카카오 Access Token을 전송한다', () async {
      final dio = Dio(
        BaseOptions(baseUrl: 'https://stage-api.shiftmate.co.kr/api/v1'),
      );
      RequestOptions? captured_request;

      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            captured_request = options;
            handler.resolve(
              Response<Map<String, dynamic>>(
                requestOptions: options,
                statusCode: 200,
                data: {
                  'success': true,
                  'message': '로그인 성공',
                  'data': {
                    'user': {
                      'user_id': 'kakao-user-id',
                      'email': 'kakao@example.com',
                      'name': '카카오 사용자',
                      'kakao_id': 'kakao-subject',
                    },
                    'access_token': 'app-access-token',
                    'refresh_token': 'app-refresh-token',
                    'expires_at': '2026-08-17T00:00:00.000Z',
                  },
                },
              ),
            );
          },
        ),
      );

      final data_source = AuthRemoteDataSource(dio);
      final auth_response = await data_source.loginWithKakaoToken(
        'kakao-access-token',
      );

      expect(captured_request, isNotNull);
      expect(captured_request!.method, 'POST');
      expect(captured_request!.path, ApiConstants.auth_kakao_token);
      expect(captured_request!.data, {'access_token': 'kakao-access-token'});
      expect(auth_response.user.id, 'kakao-user-id');
      expect(auth_response.user.kakao_id, 'kakao-subject');
      expect(auth_response.access_token, 'app-access-token');
    });

    test('서버의 Kakao App 불일치 오류 코드와 request_id를 보존한다', () async {
      final dio = Dio(
        BaseOptions(baseUrl: 'https://stage-api.shiftmate.co.kr/api/v1'),
      );
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            handler.reject(
              DioException(
                requestOptions: options,
                response: Response<Map<String, dynamic>>(
                  requestOptions: options,
                  statusCode: 401,
                  data: {
                    'success': false,
                    'error': {
                      'code': 'KAKAO_TOKEN_APP_MISMATCH',
                      'message': '유효하지 않은 카카오 로그인 정보입니다.',
                    },
                    'request_id': 'kakao-request-id',
                  },
                ),
              ),
            );
          },
        ),
      );

      await expectLater(
        AuthRemoteDataSource(dio).loginWithKakaoToken('foreign-app-token'),
        throwsA(
          isA<ApiException>()
              .having((error) => error.code, 'code', 'KAKAO_TOKEN_APP_MISMATCH')
              .having(
                (error) => error.message,
                'message',
                '유효하지 않은 카카오 로그인 정보입니다.',
              )
              .having(
                (error) => error.request_id,
                'request_id',
                'kakao-request-id',
              ),
        ),
      );
    });
  });

  group('AuthRemoteDataSource.loginWithGoogleIdToken', () {
    test('정확한 endpoint/body로 ID Token을 보내고 millisecond 만료 시각을 파싱한다', () async {
      final dio = Dio(
        BaseOptions(baseUrl: 'https://stage-api.shiftmate.co.kr/api/v1'),
      );
      RequestOptions? captured_request;
      final expires_at = DateTime.utc(2026, 8, 11, 12);

      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            captured_request = options;
            handler.resolve(
              Response<Map<String, dynamic>>(
                requestOptions: options,
                statusCode: 200,
                data: {
                  'success': true,
                  'message': 'Google 로그인 성공',
                  'data': {
                    'user': {
                      'user_id': 'google-user-id',
                      'email': 'google@example.com',
                      'name': 'Google 사용자',
                      'google_id': 'google-subject',
                      'phone': '010-1234-5678',
                      'profile_image_url': null,
                    },
                    'access_token': 'app-access-token',
                    'refresh_token': 'app-refresh-token',
                    'expires_at': expires_at.millisecondsSinceEpoch,
                    'requires_profile_setup': true,
                  },
                },
              ),
            );
          },
        ),
      );

      final data_source = AuthRemoteDataSource(dio);
      final auth_response = await data_source.loginWithGoogleIdToken(
        'google-id-token',
      );

      expect(captured_request?.method, 'POST');
      expect(captured_request?.path, ApiConstants.auth_google_token);
      expect(captured_request?.data, {'id_token': 'google-id-token'});
      expect(auth_response.user.id, 'google-user-id');
      expect(auth_response.user.google_id, 'google-subject');
      expect(auth_response.user.phone, '010-1234-5678');
      expect(auth_response.user.profile_image_url, isNull);
      expect(auth_response.expires_at, expires_at);
      expect(auth_response.requires_profile_setup, isTrue);

      await data_source.loginWithGoogleIdToken(
        'google-id-token',
        google_access_token: 'google-phone-access-token',
      );
      expect(captured_request?.data, {
        'id_token': 'google-id-token',
        'access_token': 'google-phone-access-token',
      });
    });

    test('AuthToken JSON의 정수 expires_at도 Unix epoch milliseconds로 파싱한다', () {
      final expires_at = DateTime.utc(2026, 8, 11, 12);

      final auth_token = AuthToken.fromJson({
        'access_token': 'access-token',
        'refresh_token': 'refresh-token',
        'expires_at': expires_at.millisecondsSinceEpoch,
      });

      expect(auth_token.expires_at, expires_at);
    });
  });

  group('AuthRemoteDataSource.updateProfile', () {
    test('이미지만 변경해도 일반 수정 endpoint에 인증된 multipart 파일을 보낸다', () async {
      FlutterSecureStorage.setMockInitialValues({
        'access_token': 'test-token',
        'expires_at': DateTime.now()
            .add(const Duration(hours: 1))
            .toIso8601String(),
      });
      final adapter = _ProfileUploadAdapter();
      final dio = ApiClient.createDio()..httpClientAdapter = adapter;
      addTearDown(dio.close);
      final user = await AuthRemoteDataSource(dio).updateProfile(
        profile_image: ProfileImageUpload(
          bytes: Uint8List.fromList([1, 2, 3]),
          filename: 'profile.png',
          content_type: 'image/png',
        ),
      );
      final request = adapter.requests.single;
      expect(request.path, ApiConstants.auth_profile);
      expect(request.auth, 'Bearer test-token');
      expect(
        request.content_type,
        startsWith('multipart/form-data; boundary='),
      );
      expect(
        request.body,
        contains('name="profile_image"; filename="profile.png"'),
      );
      expect(request.body.toLowerCase(), contains('content-type: image/png'));
      expect(request.body, isNot(contains('name="phone"')));
      expect(request.body, isNot(contains('name="timezone"')));
      expect(user.profile_image_url, '/api/v1/profile-images/user-id');
    });

    test('선택 필드를 지우는 빈 문자열을 JSON과 multipart 모두 유지한다', () async {
      for (final has_image in [false, true]) {
        final dio = Dio();
        RequestOptions? request;
        dio.interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              request = options;
              handler.resolve(
                Response(
                  requestOptions: options,
                  data: {
                    'success': true,
                    'data': {
                      'user_id': 'user-id',
                      'email': 'user@example.com',
                      'name': '사용자',
                    },
                  },
                ),
              );
            },
          ),
        );
        await AuthRemoteDataSource(dio).updateProfile(
          job_type: '',
          workplace: '',
          profile_image: has_image
              ? ProfileImageUpload(
                  bytes: Uint8List.fromList([1]),
                  filename: 'profile.png',
                )
              : null,
        );
        final data = request!.data;
        expect(data is FormData ? Map.fromEntries(data.fields) : data, {
          'job_type': '',
          'workplace': '',
        });
        dio.close();
      }
    });

    test('사진 전송 후 401이면 토큰 갱신 뒤 같은 파일과 필드를 다시 전송한다', () async {
      FlutterSecureStorage.setMockInitialValues({
        'access_token': 'old-token',
        'refresh_token': 'refresh-token',
        'expires_at': DateTime.now()
            .add(const Duration(hours: 1))
            .toIso8601String(),
      });
      final adapter = _ProfileUploadAdapter(require_refresh: true);
      final dio = ApiClient.createDio()..httpClientAdapter = adapter;
      addTearDown(dio.close);
      await AuthRemoteDataSource(dio).updateProfile(
        workplace: '',
        phone: '01012345678',
        phone_verification_token: 'phone-proof',
        idempotency_key: 'save-key',
        profile_image: ProfileImageUpload(
          bytes: Uint8List.fromList([1, 2, 3]),
          filename: 'profile.png',
          content_type: 'image/png',
        ),
      );
      expect(adapter.requests.map((request) => request.path), [
        ApiConstants.auth_profile,
        ApiConstants.auth_refresh,
        ApiConstants.auth_profile,
      ]);
      expect(adapter.requests.first.auth, 'Bearer old-token');
      expect(adapter.requests.last.auth, 'Bearer new-token');
      expect(adapter.requests.last.body, adapter.requests.first.body);
      expect(adapter.requests.first.save_key, 'save-key');
      expect(adapter.requests.last.save_key, 'save-key');
      expect(adapter.requests.last.body, contains('phone-proof'));
      expect(
        adapter.requests.last.body,
        contains('name="workplace"\r\n\r\n\r\n'),
      );
    });

    test('401 갱신 후 증명 만료 응답은 원래 401 대신 410과 오류 코드를 보존한다', () async {
      FlutterSecureStorage.setMockInitialValues({
        'access_token': 'old-token',
        'refresh_token': 'refresh-token',
        'expires_at': DateTime.now()
            .add(const Duration(hours: 1))
            .toIso8601String(),
      });
      final adapter = _ProfileUploadAdapter(
        require_refresh: true,
        reject_after_refresh: true,
      );
      final dio = ApiClient.createDio()..httpClientAdapter = adapter;
      addTearDown(dio.close);
      await expectLater(
        AuthRemoteDataSource(dio).updateProfile(
          phone: '01012345678',
          phone_verification_token: 'phone-proof',
          idempotency_key: 'save-key',
        ),
        throwsA(
          isA<ApiException>()
              .having(
                (error) => error.code,
                'code',
                'PHONE_VERIFICATION_EXPIRED',
              )
              .having((error) => error.statusCode, 'status', 410)
              .having(
                (error) => error.request_id,
                'request',
                'proof-expired-request',
              ),
        ),
      );
    });

    test('POST /auth/profile로 전달된 프로필 필드만 전송한다', () async {
      final dio = Dio(
        BaseOptions(baseUrl: 'https://stage-api.shiftmate.co.kr/api/v1'),
      );
      RequestOptions? captured_request;

      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            captured_request = options;
            handler.resolve(
              Response<Map<String, dynamic>>(
                requestOptions: options,
                statusCode: 200,
                data: {
                  'success': true,
                  'data': {
                    'user_id': 'user-id',
                    'email': 'user@example.com',
                    'name': '변경된 이름',
                    'timezone': 'Asia/Seoul',
                  },
                },
              ),
            );
          },
        ),
      );

      final data_source = AuthRemoteDataSource(dio);
      final user = await data_source.updateProfile(
        name: '변경된 이름',
        timezone: 'Asia/Seoul',
      );

      expect(captured_request, isNotNull);
      expect(captured_request!.method, 'POST');
      expect(captured_request!.path, ApiConstants.auth_profile);
      expect(captured_request!.data, {
        'name': '변경된 이름',
        'timezone': 'Asia/Seoul',
      });
      expect(user.id, 'user-id');
      expect(user.name, '변경된 이름');
      expect(user.timezone, 'Asia/Seoul');
    });

    test('프로필 수정의 구조화 오류 코드와 메시지를 보존한다', () async {
      final dio = Dio(
        BaseOptions(baseUrl: 'https://stage-api.shiftmate.co.kr/api/v1'),
      );
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            handler.reject(
              DioException(
                requestOptions: options,
                response: Response<Map<String, dynamic>>(
                  requestOptions: options,
                  statusCode: 409,
                  data: {
                    'success': false,
                    'error': {
                      'code': 'PHONE_ALREADY_EXISTS',
                      'message': '이미 사용 중인 휴대폰 번호입니다.',
                    },
                    'request_id': 'profile-request-id',
                  },
                ),
              ),
            );
          },
        ),
      );

      await expectLater(
        AuthRemoteDataSource(dio).updateProfile(phone: '01012345678'),
        throwsA(
          isA<ApiException>()
              .having((error) => error.code, 'code', 'PHONE_ALREADY_EXISTS')
              .having(
                (error) => error.message,
                'message',
                '이미 사용 중인 휴대폰 번호입니다.',
              )
              .having(
                (error) => error.request_id,
                'request_id',
                'profile-request-id',
              ),
        ),
      );
    });
  });

  group('AuthRemoteDataSource.completeProfile', () {
    test('필수 기본 정보와 입력한 선택 근무 정보만 완료 endpoint로 전송한다', () async {
      final dio = Dio(
        BaseOptions(baseUrl: 'https://stage-api.shiftmate.co.kr/api/v1'),
      );
      RequestOptions? captured_request;
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            captured_request = options;
            handler.resolve(
              Response<Map<String, dynamic>>(
                requestOptions: options,
                statusCode: 200,
                data: {
                  'success': true,
                  'data': {
                    'user_id': 'user-id',
                    'email': 'user@example.com',
                    'name': '김간호',
                    'timezone': 'Asia/Seoul',
                    'phone': '010-1234-5678',
                    'job_type': 'NURSE',
                    'workplace': '제일병원 중환자실',
                    'requires_profile_setup': false,
                  },
                },
              ),
            );
          },
        ),
      );

      final user = await AuthRemoteDataSource(dio).completeProfile(
        phone_verification_token: 'phone-proof',
        idempotency_key: 'save-key',
        name: '김간호',
        timezone: 'Asia/Seoul',
        phone: '01012345678',
        job_type: 'NURSE',
        workplace: '제일병원 중환자실',
      );

      expect(captured_request?.method, 'POST');
      expect(captured_request?.path, ApiConstants.auth_profile_complete);
      expect(captured_request?.data, {
        'name': '김간호',
        'timezone': 'Asia/Seoul',
        'phone': '01012345678',
        'phone_verification_token': 'phone-proof',
        'job_type': 'NURSE',
        'workplace': '제일병원 중환자실',
      });
      expect(user.phone, '010-1234-5678');
      expect(user.job_type, 'NURSE');
      expect(user.workplace, '제일병원 중환자실');
      expect(user.requires_profile_setup, isFalse);
    });

    test('선택 근무 정보가 없으면 request body에서 제외한다', () async {
      final dio = Dio();
      RequestOptions? captured_request;
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            captured_request = options;
            handler.resolve(
              Response<Map<String, dynamic>>(
                requestOptions: options,
                data: {
                  'success': true,
                  'data': {
                    'user_id': 'user-id',
                    'email': 'user@example.com',
                    'name': '사용자',
                    'timezone': 'Asia/Seoul',
                    'phone': '010-1234-5678',
                  },
                },
              ),
            );
          },
        ),
      );

      await AuthRemoteDataSource(dio).completeProfile(
        phone_verification_token: 'phone-proof',
        idempotency_key: 'save-key',
        name: '사용자',
        timezone: 'Asia/Seoul',
        phone: '01012345678',
      );

      expect(captured_request?.data, {
        'name': '사용자',
        'timezone': 'Asia/Seoul',
        'phone': '01012345678',
        'phone_verification_token': 'phone-proof',
      });
    });

    test('프로필 이미지가 있으면 multipart 파일과 필수 필드를 전송한다', () async {
      final dio = Dio();
      RequestOptions? captured_request;
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            captured_request = options;
            handler.resolve(
              Response<Map<String, dynamic>>(
                requestOptions: options,
                data: {
                  'success': true,
                  'data': {
                    'user_id': 'user-id',
                    'email': 'user@example.com',
                    'name': '사용자',
                    'timezone': 'Asia/Seoul',
                    'phone': '010-1234-5678',
                    'profile_image_url': 'https://cdn.example.com/profile.png',
                  },
                },
              ),
            );
          },
        ),
      );

      final user = await AuthRemoteDataSource(dio).completeProfile(
        phone_verification_token: 'phone-proof',
        idempotency_key: 'save-key',
        name: '사용자',
        timezone: 'Asia/Seoul',
        phone: '01012345678',
        profile_image: ProfileImageUpload(
          bytes: Uint8List.fromList([1, 2, 3]),
          filename: 'profile.png',
          content_type: 'image/png',
        ),
      );

      final form_data = captured_request?.data as FormData;
      expect(Map.fromEntries(form_data.fields), {
        'name': '사용자',
        'timezone': 'Asia/Seoul',
        'phone': '01012345678',
        'phone_verification_token': 'phone-proof',
      });
      expect(form_data.files.single.key, 'profile_image');
      expect(form_data.files.single.value.filename, 'profile.png');
      expect(form_data.files.single.value.contentType?.mimeType, 'image/png');
      expect(user.profile_image_url, 'https://cdn.example.com/profile.png');
    });
  });

  group('AuthRemoteDataSource Apple 로그인', () {
    test('POST /auth/apple/challenge로 플랫폼을 보내고 challenge를 파싱한다', () async {
      final dio = Dio(
        BaseOptions(baseUrl: 'https://stage-api.shiftmate.co.kr/api/v1'),
      );
      RequestOptions? captured_request;

      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            captured_request = options;
            handler.resolve(
              Response<Map<String, dynamic>>(
                requestOptions: options,
                statusCode: 200,
                data: {
                  'success': true,
                  'data': {
                    'nonce': 'server-nonce',
                    'state': 'signed-state',
                    'client_id': 'com.hspark.shiftmate.android',
                    'redirect_uri':
                        'https://stage-api.shiftmate.co.kr/api/v1/auth/apple/callback',
                    'expires_at': '2026-08-06T00:05:00.000Z',
                  },
                },
              ),
            );
          },
        ),
      );

      final data_source = AuthRemoteDataSource(dio);
      final challenge = await data_source.createAppleChallenge(
        AppleLoginPlatform.android,
      );

      expect(captured_request?.method, 'POST');
      expect(captured_request?.path, ApiConstants.auth_apple_challenge);
      expect(captured_request?.data, {'platform': 'android'});
      expect(challenge.nonce, 'server-nonce');
      expect(challenge.state, 'signed-state');
      expect(challenge.client_id, 'com.hspark.shiftmate.android');
      expect(
        challenge.redirect_uri,
        Uri.parse(
          'https://stage-api.shiftmate.co.kr/api/v1/auth/apple/callback',
        ),
      );
    });

    test('POST /auth/apple로 검증용 credential을 보내고 신규 여부를 파싱한다', () async {
      final dio = Dio(
        BaseOptions(baseUrl: 'https://stage-api.shiftmate.co.kr/api/v1'),
      );
      RequestOptions? captured_request;

      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            captured_request = options;
            handler.resolve(
              Response<Map<String, dynamic>>(
                requestOptions: options,
                statusCode: 200,
                data: {
                  'success': true,
                  'message': 'Apple 로그인 성공',
                  'data': {
                    'user': {
                      'user_id': 'apple-user-id',
                      'email': 'relay@privaterelay.appleid.com',
                      'name': 'Apple 사용자',
                      'apple_id': 'apple-subject',
                    },
                    'access_token': 'app-access-token',
                    'refresh_token': 'app-refresh-token',
                    'expires_at': '2026-08-06T01:00:00.000Z',
                    'requires_profile_setup': true,
                  },
                },
              ),
            );
          },
        ),
      );
      const credential = AppleLoginCredential(
        platform: AppleLoginPlatform.ios,
        authorization_code: 'authorization-code',
        identity_token: 'identity-token',
        state: 'signed-state',
        nonce: 'server-nonce',
        given_name: '길동',
        family_name: '홍',
      );

      final data_source = AuthRemoteDataSource(dio);
      final auth_response = await data_source.loginWithApple(credential);

      expect(captured_request?.method, 'POST');
      expect(captured_request?.path, ApiConstants.auth_apple);
      expect(captured_request?.data, {
        'platform': 'ios',
        'authorization_code': 'authorization-code',
        'identity_token': 'identity-token',
        'state': 'signed-state',
        'nonce': 'server-nonce',
        'given_name': '길동',
        'family_name': '홍',
      });
      expect(auth_response.user.apple_id, 'apple-subject');
      expect(auth_response.requires_profile_setup, isTrue);
    });

    test('requires_profile_setup이 가입 화면 분기 정본이다', () {
      final response = AuthResponse.fromJson({
        'success': true,
        'message': '회원가입이 완료되었습니다.',
        'data': {
          'user': {
            'user_id': 'existing-user-id',
            'email': 'existing@example.com',
            'name': '기존 사용자',
          },
          'access_token': 'app-access-token',
          'refresh_token': 'app-refresh-token',
          'expires_at': '2026-08-06T01:00:00.000Z',
          'is_new_user': true,
          'requires_profile_setup': false,
        },
      });

      expect(response.requires_profile_setup, isFalse);
    });
  });
}

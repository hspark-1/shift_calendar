// ignore_for_file: non_constant_identifier_names

import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_mate/core/constants/api_constants.dart';
import 'package:shift_mate/core/network/account_request_scope.dart';
import 'package:shift_mate/core/network/api_client.dart';
import 'package:shift_mate/core/push/push_preference_controller.dart';
import 'package:shift_mate/core/push/push_preference_remote_datasource.dart';
import 'package:shift_mate/core/push/push_preferences.dart';
import 'package:shift_mate/core/services/token_service.dart';

Map<String, Object?> response(bool enabled, {Object? date}) => {
  'success': true,
  'data': {'push_enabled': enabled, 'updated_at': date},
};

void resolve(
  RequestOptions options,
  RequestInterceptorHandler handler,
  Object? body,
) {
  handler.resolve(
    Response(requestOptions: options, data: body, statusCode: 200),
  );
}

void reject(
  RequestOptions options,
  RequestInterceptorHandler handler,
  int status,
) {
  handler.reject(
    DioException(
      requestOptions: options,
      response: Response(requestOptions: options, statusCode: status),
      type: DioExceptionType.badResponse,
    ),
    true,
  );
}

String testJwt(String user_id, String variant) =>
    'header.${base64Url.encode(utf8.encode(jsonEncode({'user_id': user_id, 'jti': variant})))}.signature';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('서버 DTO는 bool과 필수 UTC 날짜/null만 수용한다', () {
    expect(PushPreference.fromResponse(response(true)).push_enabled, isTrue);
    expect(
      PushPreference.fromResponse(
        response(false, date: '2026-12-06T12:00:00.000Z'),
      ).updated_at,
      DateTime.utc(2026, 12, 6, 12),
    );
    for (final invalid in [
      null,
      {'success': false},
      {
        'success': true,
        'data': {'push_enabled': 'true', 'updated_at': null},
      },
      {
        'success': true,
        'data': {'push_enabled': 1, 'updated_at': null},
      },
      {
        'success': true,
        'data': {'push_enabled': true},
      },
      response(true, date: 123),
      response(true, date: '2026-02-30T00:00:00.000Z'),
      response(true, date: '2026-12-06'),
    ]) {
      expect(() => PushPreference.fromResponse(invalid), throwsFormatException);
    }
  });

  test('스위치는 즉시 적용되고 지연 PUT 응답과 무관하게 연속 변경을 순서대로 전송한다', () async {
    final dio = Dio();
    addTearDown(dio.close);
    final requests = <RequestOptions>[];
    final entered = Completer<void>();
    final pending = Completer<void>();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          requests.add(options);
          if (options.method == 'GET') {
            resolve(options, handler, response(true));
            return;
          }
          if (!entered.isCompleted) {
            entered.complete();
            await pending.future;
          }
          // PUT body is deliberately malformed or contradicts the requested value.
          resolve(
            options,
            handler,
            options.data['push_enabled'] == true
                ? 'bad response'
                : response(true),
          );
        },
      ),
    );
    final controller = PushPreferenceController(
      PushPreferenceRemoteDataSource(dio),
      user_id: 'user-a',
    );
    addTearDown(controller.dispose);
    await controller.refresh();
    expect(controller.state.mode, PushPreferenceMode.enabled);
    final off = controller.setEnabled(false);
    expect(controller.state.phase, PushPreferencePhase.ready);
    expect(controller.state.preference?.push_enabled, isFalse);
    expect(controller.state.can_change, isTrue);
    await entered.future;
    await controller.setEnabled(false); // same intent is not sent twice
    final on = controller.setEnabled(true);
    expect(controller.state.preference?.push_enabled, isTrue);
    expect(controller.state.can_change, isTrue);
    final refresh = controller.refresh();
    expect(requests.map((r) => r.method), ['GET', 'PUT']);
    pending.complete();
    await Future.wait([off, on, refresh]);
    expect(requests.map((r) => r.method), ['GET', 'PUT', 'PUT']);
    expect(
      requests.every((r) => r.path == ApiConstants.push_preferences),
      isTrue,
    );
    expect(requests.skip(1).map((r) => r.data), [
      {'push_enabled': false},
      {'push_enabled': true},
    ]);
    expect(
      requests.skip(1).every((r) => r.responseType == ResponseType.plain),
      isTrue,
    );
    expect(
      (requests.last.extra[AccountRequestScope.extra_key]
              as AccountRequestScope)
          .user_id,
      'user-a',
    );
    expect(controller.state.mode, PushPreferenceMode.enabled);
    expect(controller.state.message, isNull);
  });

  test('PUT 시간 초과나 HTTP 오류도 스위치를 복구하거나 추가 GET하지 않는다', () async {
    final dio = Dio();
    addTearDown(dio.close);
    var puts = 0;
    var reads = 0;
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          if (options.method == 'PUT') {
            puts++;
            if (puts == 1) {
              handler.reject(
                DioException(
                  requestOptions: options,
                  type: DioExceptionType.receiveTimeout,
                ),
              );
            } else {
              reject(options, handler, 400);
            }
            return;
          }
          reads++;
          resolve(options, handler, response(true));
        },
      ),
    );
    final controller = PushPreferenceController(
      PushPreferenceRemoteDataSource(dio),
      user_id: 'a',
    );
    addTearDown(controller.dispose);
    await controller.refresh();
    await controller.setEnabled(false);
    expect(controller.state.phase, PushPreferencePhase.ready);
    expect(controller.state.preference?.push_enabled, isFalse);
    expect(controller.state.can_change, isTrue);
    expect(controller.state.message, isNull);
    expect((puts, reads), (1, 1));
    // A later ordinary GET still reads the server's original value.
    await controller.refresh();
    expect(controller.state.preference?.push_enabled, isTrue);
    await controller.setEnabled(false);
    expect(controller.state.phase, PushPreferencePhase.ready);
    expect(controller.state.preference?.push_enabled, isFalse);
    expect(controller.state.message, isNull);
    expect((puts, reads), (2, 2));
    await controller.setEnabled(true);
    expect(controller.state.preference?.push_enabled, isTrue);
    expect((puts, reads), (3, 2));
  });

  test('GET 404/503 조회 오류만 표시하고 PUT 실패는 낙관적 값에 영향이 없다', () async {
    final dio = Dio();
    addTearDown(dio.close);
    var status = 404;
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          if (status == 200) {
            resolve(options, handler, response(true));
          } else {
            reject(options, handler, status);
          }
        },
      ),
    );
    final controller = PushPreferenceController(
      PushPreferenceRemoteDataSource(dio),
      user_id: 'a',
    );
    addTearDown(controller.dispose);
    await controller.refresh();
    expect(controller.state.phase, PushPreferencePhase.unsupported);
    expect(controller.state.preference, isNull);
    status = 200;
    await controller.refresh();
    expect(controller.state.mode, PushPreferenceMode.enabled);
    status = 503;
    await controller.setEnabled(false);
    expect(controller.state.phase, PushPreferencePhase.ready);
    expect(controller.state.can_change, isTrue);
    expect(controller.state.preference?.push_enabled, isFalse);
    await controller.refresh();
    expect(controller.state.phase, PushPreferencePhase.failed);
    expect(controller.state.preference?.push_enabled, isFalse);
    status = 200;
    await controller.refresh();
    expect(controller.state.phase, PushPreferencePhase.ready);
    expect(controller.state.preference?.push_enabled, isTrue);
  });

  test('이미 진행 중인 GET은 그 뒤 탭한 로컬 값을 덮어쓰지 않는다', () async {
    final dio = Dio();
    addTearDown(dio.close);
    final entered = Completer<void>();
    final pending = Completer<void>();
    var reads = 0;
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          if (options.method == 'GET') {
            reads++;
            if (reads == 2) {
              entered.complete();
              await pending.future;
            }
            resolve(options, handler, response(true));
          } else {
            resolve(options, handler, null);
          }
        },
      ),
    );
    final controller = PushPreferenceController(
      PushPreferenceRemoteDataSource(dio),
      user_id: 'a',
    );
    addTearDown(controller.dispose);
    await controller.refresh();
    final stale_get = controller.refresh();
    await entered.future;
    expect(controller.state.phase, PushPreferencePhase.loading);
    expect(controller.state.can_change, isTrue);
    final off = controller.setEnabled(false);
    expect(controller.state.preference?.push_enabled, isFalse);
    await off;
    pending.complete();
    await stale_get;
    expect(controller.state.phase, PushPreferencePhase.ready);
    expect(controller.state.preference?.push_enabled, isFalse);
    await controller.refresh();
    expect(controller.state.preference?.push_enabled, isTrue);
    expect(reads, 3);
  });

  test('세션 종료 후 지연된 GET은 폐기되고 새 계정은 독립 조회한다', () async {
    final dio = Dio();
    addTearDown(dio.close);
    final pending = Completer<void>();
    final entered = Completer<AccountRequestScope>();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final scope =
              options.extra[AccountRequestScope.extra_key]
                  as AccountRequestScope;
          if (scope.user_id == 'a') {
            entered.complete(scope);
            await pending.future;
          }
          resolve(options, handler, response(scope.user_id == 'b'));
        },
      ),
    );
    final old = PushPreferenceController(
      PushPreferenceRemoteDataSource(dio),
      user_id: 'a',
    );
    final loading = old.refresh();
    final old_scope = await entered.future;
    old.dispose();
    expect(old_scope.cancel_token.isCancelled, isTrue);
    final current = PushPreferenceController(
      PushPreferenceRemoteDataSource(dio),
      user_id: 'b',
    );
    addTearDown(current.dispose);
    await current.refresh();
    pending.complete();
    await loading;
    expect(current.state.mode, PushPreferenceMode.enabled);
  });

  group('인증 Dio 계정별 요청 보호', () {
    Future<void> storeTokens(String user_id, String variant) =>
        TokenService().saveTokens(
          access_token: testJwt(user_id, variant),
          refresh_token: testJwt(user_id, 'refresh-$variant'),
          expires_at: DateTime.now().add(const Duration(hours: 1)),
        );

    setUp(() => FlutterSecureStorage.setMockInitialValues({}));

    test('JWT owner가 바뀌면 새 계정에 이전 요청이 전송되지 않는다', () async {
      await storeTokens('b', 'current');
      final dio = ApiClient.createDio();
      addTearDown(dio.close);
      var sent = 0;
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            sent++;
            resolve(options, handler, response(true));
          },
        ),
      );
      final remote = PushPreferenceRemoteDataSource(dio);
      await expectLater(
        remote.setPreference(AccountRequestScope('a'), false),
        throwsA(isA<PushPreferenceFailure>()),
      );
      expect(sent, 0);
      await remote.getPreference(AccountRequestScope('b'));
      expect(sent, 1);
    });

    test('같은 계정 401은 공유 refresh 후 동일 PUT만 재시도', () async {
      await storeTokens('a', 'old');
      final dio = ApiClient.createDio();
      addTearDown(dio.close);
      final calls = <RequestOptions>[];
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            calls.add(options);
            if (options.path == ApiConstants.auth_refresh) {
              resolve(options, handler, {
                'success': true,
                'data': {
                  'access_token': testJwt('a', 'new'),
                  'refresh_token': testJwt('a', 'refresh-new'),
                  'expires_at': DateTime.now()
                      .add(const Duration(hours: 1))
                      .toIso8601String(),
                },
              });
            } else if (options.headers['Authorization'] ==
                'Bearer ${testJwt('a', 'old')}') {
              reject(options, handler, 401);
            } else {
              resolve(options, handler, response(false));
            }
          },
        ),
      );
      await PushPreferenceRemoteDataSource(
        dio,
      ).setPreference(AccountRequestScope('a'), false);
      expect(calls.map((r) => r.path), [
        ApiConstants.push_preferences,
        ApiConstants.auth_refresh,
        ApiConstants.push_preferences,
      ]);
      expect(
        calls.last.headers['Authorization'],
        'Bearer ${testJwt('a', 'new')}',
      );
      expect(calls.last.data, {'push_enabled': false});
    });

    test('토큰 갱신 응답 대기 중 계정 변경 시 이전 토큰 저장/요청 재시도 금지', () async {
      await storeTokens('a', 'old');
      final dio = ApiClient.createDio();
      addTearDown(dio.close);
      final entered = Completer<void>();
      final release = Completer<void>();
      var puts = 0;
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) async {
            if (options.path == ApiConstants.auth_refresh) {
              entered.complete();
              await release.future;
              resolve(options, handler, {
                'success': true,
                'data': {
                  'access_token': testJwt('a', 'new'),
                  'refresh_token': testJwt('a', 'refresh-new'),
                  'expires_at': DateTime.now()
                      .add(const Duration(hours: 1))
                      .toIso8601String(),
                },
              });
            } else {
              puts++;
              reject(options, handler, 401);
            }
          },
        ),
      );
      final future = PushPreferenceRemoteDataSource(
        dio,
      ).setPreference(AccountRequestScope('a'), false);
      final assertion = expectLater(
        future,
        throwsA(isA<PushPreferenceFailure>()),
      );
      await entered.future;
      await storeTokens('b', 'current');
      release.complete();
      await assertion;
      expect(puts, 1);
      expect(await TokenService().getAccessToken(), testJwt('b', 'current'));
      expect(
        await TokenService().getRefreshToken(),
        testJwt('b', 'refresh-current'),
      );
    });
  });
}

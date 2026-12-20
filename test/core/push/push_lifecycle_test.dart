// ignore_for_file: non_constant_identifier_names

import 'dart:async';

import 'package:dio/dio.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shift_mate/core/network/account_request_scope.dart';
import 'package:shift_mate/core/push/device_remote_datasource.dart';
import 'package:shift_mate/core/push/installation_id_service.dart';
import 'package:shift_mate/core/push/push_coordinator.dart';
import 'package:shift_mate/core/push/push_preferences.dart';

class _Messaging implements FirebaseMessaging {
  final tokens = StreamController<String>.broadcast();
  AuthorizationStatus status = AuthorizationStatus.authorized;
  int permission_requests = 0;
  int permission_reads = 0;
  String token = 'device-token';

  NotificationSettings get settings => NotificationSettings(
    authorizationStatus: status,
    alert: AppleNotificationSetting.notSupported,
    announcement: AppleNotificationSetting.notSupported,
    badge: AppleNotificationSetting.notSupported,
    carPlay: AppleNotificationSetting.notSupported,
    lockScreen: AppleNotificationSetting.notSupported,
    notificationCenter: AppleNotificationSetting.notSupported,
    showPreviews: AppleShowPreviewSetting.notSupported,
    timeSensitive: AppleNotificationSetting.notSupported,
    criticalAlert: AppleNotificationSetting.notSupported,
    sound: AppleNotificationSetting.notSupported,
    providesAppNotificationSettings: AppleNotificationSetting.notSupported,
  );

  @override
  Future<NotificationSettings> getNotificationSettings() async {
    permission_reads++;
    return settings;
  }

  @override
  Future<NotificationSettings> requestPermission({
    bool alert = true,
    bool announcement = false,
    bool badge = true,
    bool carPlay = false,
    bool criticalAlert = false,
    bool provisional = false,
    bool sound = true,
    bool providesAppNotificationSettings = false,
  }) async {
    permission_requests++;
    return settings;
  }

  @override
  Stream<String> get onTokenRefresh => tokens.stream;
  @override
  Future<String?> getToken({
    String? vapidKey,
    String? serviceWorkerScriptPath,
  }) async => token;
  @override
  Future<String?> getAPNSToken() async => 'apns';
  @override
  Future<RemoteMessage?> getInitialMessage() async => null;
  @override
  Future<void> setForegroundNotificationPresentationOptions({
    bool alert = false,
    bool badge = false,
    bool sound = false,
  }) async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Notifications implements FlutterLocalNotificationsPlugin {
  final shown = <String?>[];
  @override
  Future<bool?> initialize({
    required InitializationSettings settings,
    DidReceiveNotificationResponseCallback? onDidReceiveNotificationResponse,
    DidReceiveBackgroundNotificationResponseCallback?
    onDidReceiveBackgroundNotificationResponse,
  }) async => true;
  @override
  T? resolvePlatformSpecificImplementation<
    T extends FlutterLocalNotificationsPlatform
  >() => null;
  @override
  Future<void> show({
    required int id,
    String? title,
    String? body,
    NotificationDetails? notificationDetails,
    String? payload,
  }) async {
    shown.add(title);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Harness {
  final messaging = _Messaging();
  final local = _Notifications();
  final foreground = StreamController<RemoteMessage>.broadcast();
  final opened = StreamController<RemoteMessage>.broadcast();
  final dio = Dio();
  final requests = <RequestOptions>[];
  PushPreferenceMode mode = PushPreferenceMode.disabled;
  bool? permission;
  int unread_refreshes = 0;
  int taps = 0;
  Completer<void>? message_handled;
  Future<void> Function(RequestOptions)? before_response;
  late final PushCoordinator coordinator = PushCoordinator(
    firebase_enabled: true,
    device_remote_datasource: DeviceRemoteDataSource(dio),
    installation_id_service: InstallationIdService(),
    on_notification_tap: () async {
      taps++;
    },
    on_foreground_message: () async {
      unread_refreshes++;
      message_handled?.complete();
    },
    preference_mode: () => mode,
    on_permission_changed: (value) => permission = value,
    messaging: messaging,
    local_notifications: local,
    foreground_messages: foreground.stream,
    opened_messages: opened.stream,
  );

  _Harness() {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          requests.add(options);
          await before_response?.call(options);
          handler.resolve(Response(requestOptions: options, statusCode: 200));
        },
      ),
    );
    addTearDown(() async {
      await coordinator.stopAuthenticated();
      await messaging.tokens.close();
      await foreground.close();
      await opened.close();
      dio.close();
    });
  }

  Map<String, dynamic> get last_body =>
      requests.last.data as Map<String, dynamic>;

  Future<void> message(String id) async {
    message_handled = Completer<void>();
    foreground.add(
      RemoteMessage(
        data: {
          'schema_version': '1',
          'notification_id': id,
          'notification_type': 'FRIEND_REQUEST',
          'destination': 'NOTIFICATIONS',
        },
        notification: RemoteNotification(title: id, body: 'body'),
      ),
    );
    await message_handled!.future;
    // Let the continuation after unread count complete.
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    PackageInfo.setMockInitialValues(
      appName: 'ShiftMate',
      packageName: 'test',
      version: '1.2.0',
      buildNumber: '2',
      buildSignature: 'test',
    );
  });
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
  });

  test('OFF는 OS 권한이나 token을 변경하지 않고 foreground banner만 차단한다', () async {
    final h = _Harness();
    await h.coordinator.startAuthenticated(user_id: 'a');
    expect(h.messaging.permission_requests, 0);
    expect(h.last_body['push_permission_enabled'], isTrue);
    expect(h.last_body['provider_target'], 'device-token');
    expect(h.last_body.containsKey('push_enabled'), isFalse);
    expect(h.permission, isTrue);
    await h.message('off');
    expect(h.unread_refreshes, 1);
    expect(h.local.shown, isEmpty);
    h.mode = PushPreferenceMode.enabled;
    await h.coordinator.requestPermissionAndSync();
    expect(h.messaging.permission_requests, 0);
    await h.message('on');
    expect(h.unread_refreshes, 2);
    expect(h.local.shown, ['on']);
  });

  test('OFF/미확인은 최초 OS 요청을 보류하고 ON에서 최초 허용 요청만 시도한다', () async {
    final h = _Harness()..mode = PushPreferenceMode.unknown;
    h.messaging.status = AuthorizationStatus.denied;
    await h.coordinator.startAuthenticated(user_id: 'a');
    expect(h.messaging.permission_requests, 0);
    expect(h.last_body['provider_target'], isNull);
    expect(h.last_body['push_permission_enabled'], isFalse);
    h.mode = PushPreferenceMode.enabled;
    await h.coordinator.requestPermissionAndSync();
    await h.coordinator.requestPermissionAndSync();
    expect(h.messaging.permission_requests, 1);
    expect(h.permission, isFalse);
    h.messaging.status = AuthorizationStatus.authorized;
    await h.coordinator.onAppResumed();
    expect(h.permission, isTrue);
    expect(h.last_body['provider_target'], 'device-token');
    final count = h.requests.length;
    await h.coordinator.onAppResumed();
    expect(h.requests.length, count);
    h.messaging.status = AuthorizationStatus.denied;
    await h.coordinator.onAppResumed();
    expect(h.requests.length, count + 1);
    expect(h.last_body['provider_target'], isNull);
    expect(h.last_body['push_permission_enabled'], isFalse);
    expect(h.mode, PushPreferenceMode.enabled);
  });

  test('문의 답변 푸시 탭은 기존 알림 목적지를 요청한다', () async {
    final h = _Harness()..mode = PushPreferenceMode.enabled;
    await h.coordinator.startAuthenticated(user_id: 'a');
    h.opened.add(
      const RemoteMessage(
        data: {
          'schema_version': '1',
          'notification_id': 'support-reply-1',
          'notification_type': 'SUPPORT_REPLY',
          'destination': 'NOTIFICATIONS',
        },
      ),
    );
    await Future<void>.delayed(Duration.zero);
    expect(h.taps, 1);
  });

  test('token 갱신 중 권한 변경은 후속 동기화에서 최신 실측값이 승리한다', () async {
    final h = _Harness();
    await h.coordinator.startAuthenticated(user_id: 'a');
    final entered = Completer<void>();
    final release = Completer<void>();
    h.before_response = (options) async {
      if (options.data['provider_target'] == 'updated') {
        entered.complete();
        await release.future;
      }
    };
    final first = h.coordinator.syncCurrentDevice(
      force: true,
      provider_target: 'updated',
    );
    await entered.future;
    h.messaging.status = AuthorizationStatus.denied;
    final second = h.coordinator.onAppResumed();
    release.complete();
    await Future.wait([first, second]);
    expect(h.requests.length, 3);
    expect(h.last_body['provider_target'], isNull);
    expect(h.last_body['push_permission_enabled'], isFalse);
  });

  test('지연된 기기 등록은 로그아웃으로 취소되고 새 계정 독립 sync가 유지된다', () async {
    final h = _Harness();
    final entered = Completer<AccountRequestScope>();
    final release = Completer<void>();
    h.before_response = (options) async {
      final scope =
          options.extra[AccountRequestScope.extra_key] as AccountRequestScope;
      if (scope.user_id == 'a') {
        entered.complete(scope);
        await release.future;
      }
    };
    final old = h.coordinator.startAuthenticated(user_id: 'a');
    final old_scope = await entered.future;
    await h.coordinator.stopAuthenticated();
    expect(old_scope.cancel_token.isCancelled, isTrue);
    await h.coordinator.startAuthenticated(user_id: 'b');
    release.complete();
    await old;
    final latest_scope =
        h.requests.last.extra[AccountRequestScope.extra_key]
            as AccountRequestScope;
    expect(latest_scope.user_id, 'b');
    expect(latest_scope.cancel_token.isCancelled, isFalse);
    expect(h.permission, isTrue);
  });
}

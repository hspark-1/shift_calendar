// ignore_for_file: constant_identifier_names, non_constant_identifier_names

import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../network/account_request_scope.dart';
import 'device_remote_datasource.dart';
import 'push_preferences.dart';
import '../firebase/firebase_initializer.dart';
import 'installation_id_service.dart';

const String push_android_channel_id = 'shiftmate_high';

class PushMessageEnvelope {
  final String notification_id;
  final String notification_type;
  final String destination;

  const PushMessageEnvelope({
    required this.notification_id,
    required this.notification_type,
    required this.destination,
  });

  static PushMessageEnvelope? tryParse(Map<String, dynamic> data) {
    if (data['schema_version'] != '1' ||
        data['destination'] != 'NOTIFICATIONS') {
      return null;
    }
    final notification_id = data['notification_id'];
    final notification_type = data['notification_type'];
    if (notification_id is! String ||
        notification_id.isEmpty ||
        notification_type is! String ||
        notification_type.isEmpty) {
      return null;
    }
    return PushMessageEnvelope(
      notification_id: notification_id,
      notification_type: notification_type,
      destination: 'NOTIFICATIONS',
    );
  }
}

class PushDeduplicationStore {
  static const String _key = 'recent_push_notification_ids';
  static const int _limit = 50;

  Future<bool> markIfNew(String notification_id) async {
    final preferences = await SharedPreferences.getInstance();
    final recent_ids = preferences.getStringList(_key) ?? <String>[];
    if (recent_ids.contains(notification_id)) return false;
    final updated_ids = <String>[notification_id, ...recent_ids];
    await preferences.setStringList(
      _key,
      updated_ids.take(_limit).toList(growable: false),
    );
    return true;
  }

  Future<void> clear() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_key);
  }
}

Future<bool> initializePushFirebase() async {
  try {
    await FirebaseInitializer.ensureInitialized();
    return true;
  } catch (error) {
    debugPrint('Firebase 초기화 실패: ${error.runtimeType}');
    return false;
  }
}

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await initializePushFirebase();
}

class PushCoordinator {
  final bool firebase_enabled;
  final DeviceRemoteDataSource _device_remote_datasource;
  final InstallationIdService _installation_id_service;
  final PushDeduplicationStore _deduplication_store;
  final FirebaseMessaging? _messaging;
  final FlutterLocalNotificationsPlugin _local_notifications;
  final Future<void> Function() _on_notification_tap;
  final Future<void> Function() _on_foreground_message;
  final PushPreferenceMode Function() _preference_mode;
  final void Function(bool?) _on_permission_changed;
  final Stream<RemoteMessage>? _foreground_messages;
  final Stream<RemoteMessage>? _opened_messages;

  StreamSubscription<String>? _token_subscription;
  StreamSubscription<RemoteMessage>? _foreground_subscription;
  StreamSubscription<RemoteMessage>? _opened_subscription;
  AccountRequestScope? _session;
  int _lifecycle_revision = 0;
  Future<void>? _stop_future;
  Future<void>? _sync_future;
  Future<void>? _permission_future;
  DateTime? _last_sync_at;
  bool? _last_synced_permission;
  bool _sync_requested = false;
  bool _sync_force = false;
  String? _pending_target;
  bool _local_notifications_initialized = false;
  bool _legacy_permission_checked = false;

  static const _permission_requested_key = 'push_permission_requested';

  PushCoordinator({
    required this.firebase_enabled,
    required DeviceRemoteDataSource device_remote_datasource,
    required InstallationIdService installation_id_service,
    required Future<void> Function() on_notification_tap,
    required Future<void> Function() on_foreground_message,
    PushPreferenceMode Function()? preference_mode,
    void Function(bool?)? on_permission_changed,
    PushDeduplicationStore? deduplication_store,
    FirebaseMessaging? messaging,
    FlutterLocalNotificationsPlugin? local_notifications,
    Stream<RemoteMessage>? foreground_messages,
    Stream<RemoteMessage>? opened_messages,
  }) : _device_remote_datasource = device_remote_datasource,
       _installation_id_service = installation_id_service,
       _on_notification_tap = on_notification_tap,
       _on_foreground_message = on_foreground_message,
       _preference_mode = preference_mode ?? (() => PushPreferenceMode.legacy),
       _on_permission_changed = on_permission_changed ?? ((_) {}),
       _deduplication_store = deduplication_store ?? PushDeduplicationStore(),
       _messaging = firebase_enabled
           ? (messaging ?? FirebaseMessaging.instance)
           : null,
       _local_notifications =
           local_notifications ?? FlutterLocalNotificationsPlugin(),
       _foreground_messages = foreground_messages,
       _opened_messages = opened_messages;

  bool _isCurrent(AccountRequestScope scope) =>
      identical(_session, scope) && !scope.cancel_token.isCancelled;

  bool get _permission_prompt_allowed {
    final mode = _preference_mode();
    return mode == PushPreferenceMode.legacy ||
        mode == PushPreferenceMode.enabled;
  }

  Future<void> startAuthenticated({required String user_id}) async {
    if (!firebase_enabled || _messaging == null) return;
    if (_session?.user_id == user_id) return;
    if (_session != null) unawaited(stopAuthenticated());
    final revision = ++_lifecycle_revision;
    final stopping = _stop_future;
    if (stopping != null) await stopping;
    if (_session != null || revision != _lifecycle_revision) return;
    final scope = _session = AccountRequestScope(user_id);
    try {
      await _initializeLocalNotifications();
      if (!_isCurrent(scope)) return;
      await _messaging.setForegroundNotificationPresentationOptions(
        alert: false,
        badge: false,
        sound: false,
      );
      if (!_isCurrent(scope)) return;

      _token_subscription = _messaging.onTokenRefresh.listen((token) {
        if (_isCurrent(scope)) {
          unawaited(syncCurrentDevice(force: true, provider_target: token));
        }
      });
      _foreground_subscription =
          (_foreground_messages ?? FirebaseMessaging.onMessage).listen((
            message,
          ) {
            if (_isCurrent(scope)) {
              unawaited(_handleForegroundMessage(message, scope));
            }
          });
      _opened_subscription =
          (_opened_messages ?? FirebaseMessaging.onMessageOpenedApp).listen((
            message,
          ) {
            if (_isCurrent(scope)) unawaited(_handleRemoteTap(message));
          });

      // Listener registration and device sync do not depend on a preference API
      // response. Unknown/OFF never triggers an automatic permission prompt.
      if (_permission_prompt_allowed) {
        await requestPermissionAndSync();
      } else {
        await syncCurrentDevice(force: true);
      }
      if (!_isCurrent(scope)) return;
      final initial_message = await _messaging.getInitialMessage();
      if (_isCurrent(scope) && initial_message != null) {
        await _handleRemoteTap(initial_message);
      }
    } catch (error) {
      debugPrint('푸시 인증 lifecycle 시작 실패: ${error.runtimeType}');
      if (_isCurrent(scope)) await stopAuthenticated();
    }
  }

  Future<void> stopAuthenticated({bool notify_permission = true}) {
    _lifecycle_revision++;
    final scope = _session;
    if (scope == null) return _stop_future ?? Future.value();
    _session = null;
    scope.cancel();
    final subscriptions = [
      _token_subscription,
      _foreground_subscription,
      _opened_subscription,
    ];
    _token_subscription = null;
    _foreground_subscription = null;
    _opened_subscription = null;
    _sync_future = null;
    _permission_future = null;
    _legacy_permission_checked = false;
    _sync_requested = false;
    _sync_force = false;
    _pending_target = null;
    _last_sync_at = null;
    _last_synced_permission = null;
    if (notify_permission) _on_permission_changed(null);
    final future = () async {
      try {
        await Future.wait(
          subscriptions.whereType<StreamSubscription>().map(
            (subscription) => subscription.cancel(),
          ),
        );
        await _deduplication_store.clear();
      } catch (error) {
        debugPrint('푸시 lifecycle 종료 실패: ${error.runtimeType}');
      }
    }();
    _stop_future = future;
    return future.whenComplete(() {
      if (identical(_stop_future, future)) _stop_future = null;
    });
  }

  Future<void> requestPermissionAndSync() {
    final scope = _session;
    if (scope == null ||
        !_permission_prompt_allowed ||
        (_preference_mode() == PushPreferenceMode.legacy &&
            _legacy_permission_checked)) {
      return Future.value();
    }
    final in_flight = _permission_future;
    if (in_flight != null) return in_flight;
    final future = _requestPermissionAndSync(scope);
    _permission_future = future;
    return future.whenComplete(() {
      if (identical(_permission_future, future)) _permission_future = null;
    });
  }

  Future<void> _requestPermissionAndSync(AccountRequestScope scope) async {
    final messaging = _messaging!;
    try {
      final mode = _preference_mode();
      if (mode == PushPreferenceMode.legacy) {
        _legacy_permission_checked = true;
        await messaging.requestPermission(
          alert: true,
          badge: true,
          sound: true,
        );
      } else if (mode == PushPreferenceMode.enabled) {
        final settings = await messaging.getNotificationSettings();
        if (!_isCurrent(scope) || !_permission_prompt_allowed) return;
        final preferences = await SharedPreferences.getInstance();
        final first_request =
            preferences.getBool(_permission_requested_key) != true;
        final can_request =
            settings.authorizationStatus == AuthorizationStatus.notDetermined ||
            (defaultTargetPlatform == TargetPlatform.android &&
                settings.authorizationStatus == AuthorizationStatus.denied);
        if (first_request &&
            can_request &&
            _isCurrent(scope) &&
            _permission_prompt_allowed) {
          // Android's denied state may also mean never requested. Record the
          // attempt before opening the OS prompt to avoid repeated requests.
          await preferences.setBool(_permission_requested_key, true);
          if (_isCurrent(scope) && _permission_prompt_allowed) {
            await messaging.requestPermission(
              alert: true,
              badge: true,
              sound: true,
            );
          }
        }
      }
    } catch (error) {
      debugPrint('푸시 권한 요청 실패: ${error.runtimeType}');
    }
    if (_isCurrent(scope)) await syncCurrentDevice(force: true);
  }

  Future<void> onAppResumed() => syncCurrentDevice();

  /// Serialize syncs and coalesce additional requests to the latest observation.
  /// A changed permission bypasses the normal five-minute heartbeat debounce.
  Future<void> syncCurrentDevice({
    bool force = false,
    String? provider_target,
  }) {
    final scope = _session;
    if (scope == null || _messaging == null) return Future.value();
    _sync_requested = true;
    _sync_force = _sync_force || force;
    if (provider_target != null) _pending_target = provider_target;
    final in_flight = _sync_future;
    if (in_flight != null) return in_flight;
    late final Future<void> future;
    future = _drainSync(scope).whenComplete(() async {
      if (identical(_sync_future, future)) {
        _sync_future = null;
        // A request may arrive between the last drain iteration and completion.
        if (_isCurrent(scope) && _sync_requested) await syncCurrentDevice();
      }
    });
    _sync_future = future;
    return future;
  }

  Future<void> _drainSync(AccountRequestScope scope) async {
    while (_isCurrent(scope) && _sync_requested) {
      final force = _sync_force;
      final target = _pending_target;
      _sync_requested = false;
      _sync_force = false;
      _pending_target = null;
      await _syncOnce(scope, force: force, provider_target: target);
    }
  }

  Future<void> _syncOnce(
    AccountRequestScope scope, {
    required bool force,
    String? provider_target,
  }) async {
    final messaging = _messaging!;
    var permission_observed = false;
    try {
      final settings = await messaging.getNotificationSettings();
      if (!_isCurrent(scope)) return;
      permission_observed = true;
      final enabled =
          settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional;
      _on_permission_changed(enabled);
      final now = DateTime.now();
      if (!force &&
          _last_synced_permission == enabled &&
          _last_sync_at != null &&
          now.difference(_last_sync_at!) < const Duration(minutes: 5)) {
        return;
      }
      String? target;
      if (enabled) {
        var apns_ready = true;
        if (defaultTargetPlatform == TargetPlatform.iOS) {
          apns_ready = await messaging.getAPNSToken() != null;
          for (
            var attempt = 0;
            force && !apns_ready && attempt < 10 && _isCurrent(scope);
            attempt++
          ) {
            await Future<void>.delayed(const Duration(milliseconds: 500));
            if (!_isCurrent(scope)) return;
            apns_ready = await messaging.getAPNSToken() != null;
          }
        }
        if (!_isCurrent(scope)) return;
        if (apns_ready) target = provider_target ?? await messaging.getToken();
      }
      final package_info = await PackageInfo.fromPlatform();
      final installation_id = await _installation_id_service.getOrCreate();
      if (!_isCurrent(scope)) return;
      await _device_remote_datasource.syncCurrentDevice(
        installation_id: installation_id,
        platform: defaultTargetPlatform == TargetPlatform.iOS
            ? 'IOS'
            : 'ANDROID',
        provider_target: target,
        push_permission_enabled: enabled,
        app_version: '${package_info.version}+${package_info.buildNumber}',
        account_scope: scope,
      );
      if (_isCurrent(scope)) {
        _last_sync_at = !enabled || target != null ? now : null;
        _last_synced_permission = enabled;
      }
    } catch (error) {
      if (_isCurrent(scope)) {
        if (!permission_observed) _on_permission_changed(null);
        debugPrint('푸시 기기 동기화 실패: ${error.runtimeType}');
      }
    }
  }

  Future<void> _initializeLocalNotifications() async {
    if (_local_notifications_initialized) return;
    const initialization_settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );
    await _local_notifications.initialize(
      settings: initialization_settings,
      onDidReceiveNotificationResponse: (response) {
        if (response.payload == 'NOTIFICATIONS') {
          unawaited(_on_notification_tap());
        }
      },
    );
    const channel = AndroidNotificationChannel(
      push_android_channel_id,
      'ShiftMate 알림',
      description: '친구 요청과 그룹 초대 알림',
      importance: Importance.high,
      playSound: true,
    );
    await _local_notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(channel);
    _local_notifications_initialized = true;
  }

  Future<void> _handleForegroundMessage(
    RemoteMessage message,
    AccountRequestScope scope,
  ) async {
    final envelope = PushMessageEnvelope.tryParse(message.data);
    if (envelope == null ||
        !await _deduplication_store.markIfNew(envelope.notification_id)) {
      return;
    }
    if (!_isCurrent(scope)) return;
    await _on_foreground_message();
    if (!_isCurrent(scope) ||
        _preference_mode() == PushPreferenceMode.disabled) {
      return;
    }
    final notification = message.notification;
    if (notification == null) return;
    await _local_notifications.show(
      id: _stableNotificationId(envelope.notification_id),
      title: notification.title,
      body: notification.body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          push_android_channel_id,
          'ShiftMate 알림',
          channelDescription: '친구 요청과 그룹 초대 알림',
          importance: Importance.high,
          priority: Priority.high,
          playSound: true,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: false,
          presentSound: true,
        ),
      ),
      payload: 'NOTIFICATIONS',
    );
  }

  Future<void> _handleRemoteTap(RemoteMessage message) async {
    if (PushMessageEnvelope.tryParse(message.data) == null) return;
    await _on_notification_tap();
  }

  int _stableNotificationId(String value) {
    var hash = 0x811c9dc5;
    for (final code_unit in value.codeUnits) {
      hash ^= code_unit;
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return hash;
  }
}

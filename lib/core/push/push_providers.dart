// ignore_for_file: non_constant_identifier_names

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../features/friend/presentation/providers/notification_provider.dart';
import '../constants/app_constants.dart';
import 'device_remote_datasource.dart';
import 'installation_id_service.dart';
import 'push_coordinator.dart';
import 'push_preference_controller.dart';
import 'push_preference_remote_datasource.dart';
import 'push_preferences.dart';

final pushFirebaseEnabledProvider = Provider<bool>((ref) => false);
final pendingPushNotificationNavigationProvider = StateProvider<bool>(
  (ref) => false,
);
final pushPreferencesEnabledProvider = Provider<bool>(
  (ref) => AppConstants.push_preferences_ui_enabled,
);

/// Account identity is not a route lifetime. A new session replaces and cancels
/// the previous controller, even if an old settings route is still mounted.
final pushPreferenceControllerProvider =
    StateNotifierProvider<PushPreferenceController, PushPreferenceState>((ref) {
      final enabled = ref.watch(pushPreferencesEnabledProvider);
      final user_id = enabled
          ? ref.watch(
              authProvider.select(
                (auth) =>
                    auth.status == AuthStatus.authenticated &&
                        !auth.requires_profile_setup
                    ? auth.user?.id
                    : null,
              ),
            )
          : null;
      return PushPreferenceController(
        ref.watch(pushPreferenceRemoteDataSourceProvider),
        user_id: user_id,
      );
    });

/// OS state is not exposed as an independent setting. It only controls a
/// conditional permission hint under the single account switch.
final pushPermissionAllowedProvider = StateProvider<bool?>((ref) => null);

final pushCoordinatorProvider = Provider<PushCoordinator>((ref) {
  final preferences_enabled = ref.watch(pushPreferencesEnabledProvider);
  final coordinator = PushCoordinator(
    firebase_enabled: ref.watch(pushFirebaseEnabledProvider),
    device_remote_datasource: ref.watch(deviceRemoteDataSourceProvider),
    installation_id_service: ref.watch(installationIdServiceProvider),
    preference_mode: () => preferences_enabled
        ? ref.read(pushPreferenceControllerProvider).mode
        : PushPreferenceMode.legacy,
    on_permission_changed: (allowed) {
      if (preferences_enabled) {
        ref.read(pushPermissionAllowedProvider.notifier).state = allowed;
      }
    },
    on_notification_tap: () async {
      ref.read(pendingPushNotificationNavigationProvider.notifier).state = true;
    },
    on_foreground_message: () async {
      await ref.read(notificationProvider.notifier).fetchUnreadCount();
    },
  );
  if (preferences_enabled) {
    ref.listen(pushPreferenceControllerProvider, (previous, next) {
      // A refresh of the same ON value must not repeat a permission prompt.
      if ((next.mode == PushPreferenceMode.enabled &&
              previous?.preference?.push_enabled != true) ||
          (next.mode == PushPreferenceMode.legacy &&
              previous?.mode != PushPreferenceMode.legacy)) {
        unawaited(coordinator.requestPermissionAndSync());
      }
    });
  }
  ref.onDispose(
    () => unawaited(coordinator.stopAuthenticated(notify_permission: false)),
  );
  return coordinator;
});

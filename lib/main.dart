// ignore_for_file: non_constant_identifier_names

import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kakao_flutter_sdk_user/kakao_flutter_sdk_user.dart';
import 'package:timezone/data/latest.dart' as timezone_data;

import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/app_appearance.dart';
import 'core/theme/app_appearance_provider.dart';
import 'core/theme/app_appearance_store.dart';
import 'core/utils/korean_holidays.dart';
import 'core/widgets/app_display_viewport.dart';
import 'features/auth/presentation/pages/login_page.dart';
import 'features/auth/presentation/pages/profile_setup_page.dart';
import 'features/auth/presentation/providers/auth_provider.dart';
import 'core/navigation/main_tab_page.dart';
import 'core/navigation/app_navigation.dart';
import 'core/push/push_coordinator.dart';
import 'core/push/push_preferences.dart';
import 'core/push/push_providers.dart';
import 'features/app_update/presentation/app_update_gate.dart';
import 'features/auth/data/services/firebase_phone_auth_service.dart';
import 'features/friend/presentation/providers/notification_provider.dart';
import 'features/home_widget/application/widget_sync_coordinator.dart';
import 'features/invitation/application/invitation_inbox.dart';
import 'features/invitation/presentation/invitation_overlay.dart';
import 'features/shift_alarm/application/shift_alarm_coordinator.dart';

final rootNavigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // .env 파일 로드
  await dotenv.load(fileName: '.env');

  // 카카오 SDK 초기화
  final kakao_key = AppConstants.kakao_native_app_key;
  if (kakao_key.isEmpty) {
    final kakao_key_define_name = AppConstants.kakao_native_app_key_define_name;
    throw StateError(
      '$kakao_key_define_name가 Dart define에 설정되지 않았습니다.\n'
      '실행 방법: flutter run --dart-define-from-file=.env\n'
      'Debug(Stage)는 KAKAO_NATIVE_APP_KEY_STAGE, Profile/Release는 '
      'KAKAO_NATIVE_APP_KEY를 사용합니다. 네이티브 URL Scheme을 위해 '
      'ios/Flutter/Secrets.xcconfig와 android/secrets.properties에도 '
      '환경별 키가 별도로 필요합니다.',
    );
  }
  KakaoSdk.init(nativeAppKey: kakao_key);

  // 한국어 로케일 데이터 초기화
  await initializeDateFormatting('ko_KR', null);

  // 그룹 캘린더 이벤트를 서버의 IANA timezone 기준 날짜로 배치한다.
  timezone_data.initializeTimeZones();

  // 이전 실행에서 저장한 공휴일을 모든 캘린더가 즉시 사용할 수 있게 복원
  await KoreanHolidays.initialize();

  final firebase_enabled = await initializePushFirebase();
  if (firebase_enabled) {
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  }

  final phone_auth = NativeFirebasePhoneAuthService();
  if (firebase_enabled) {
    try {
      await phone_auth.clearSessions();
    } catch (_) {
      /* 다음 인증 시작 때도 정리한다. */
    }
  }
  final appearance_store = AppAppearanceStore();
  final initial_appearance = await appearance_store.load();
  final initial_display_metrics = await readAppDisplayMetrics();
  runApp(
    ProviderScope(
      overrides: [
        appAppearanceStoreProvider.overrideWithValue(appearance_store),
        initialAppearanceProvider.overrideWithValue(initial_appearance),
        pushFirebaseEnabledProvider.overrideWithValue(firebase_enabled),
        firebase_phone_auth_service_provider.overrideWithValue(phone_auth),
      ],
      child: ShiftMateApp(initial_display_metrics: initial_display_metrics),
    ),
  );
}

/// 메인 앱 위젯
class ShiftMateApp extends ConsumerStatefulWidget {
  const ShiftMateApp({super.key, this.initial_display_metrics});

  final AppDisplayMetrics? initial_display_metrics;

  @override
  ConsumerState<ShiftMateApp> createState() => _ShiftMateAppState();
}

class _ShiftMateAppState extends ConsumerState<ShiftMateApp>
    with WidgetsBindingObserver {
  final _invitation_overlay_key = GlobalKey<InvitationOverlayState>();
  StreamSubscription<String>? _invitation_links;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (ref.read(invitationRepositoryProvider) != null) {
      final inbox = ref.read(invitationInboxProvider.notifier);
      final parser = ref.read(invitationLinkParserProvider);
      _invitation_links = ref.read(invitationLinkStreamProvider).listen((link) {
        final token = parser.parse(link);
        if (token != null) unawaited(inbox.receive(token));
      }, onError: (Object _) {});
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted &&
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
        _requestInitialAlarmAuthorization();
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _requestInitialAlarmAuthorization();
  }

  @override
  Future<bool> didPopRoute() async =>
      await _invitation_overlay_key.currentState?.handleBack() ?? false;

  void _requestInitialAlarmAuthorization() {
    unawaited(
      ref.read(shiftAlarmProvider.notifier).requestInitialAuthorization(),
    );
  }

  @override
  void dispose() {
    unawaited(_invitation_links?.cancel());
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final has_invitation_overlay = ref.watch(
      invitationRepositoryProvider.select((repository) => repository != null),
    );
    final appearance = AppConstants.dark_mode_enabled
        ? ref.watch(appearanceProvider)
        : AppAppearance.light;
    final brightness = appearance.resolve(
      MediaQuery.platformBrightnessOf(context),
    );
    return CupertinoApp(
      navigatorKey: rootNavigatorKey,
      navigatorObservers: [rootNavigationObserver],
      title: AppConstants.app_name,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.themeFor(
        brightness,
        high_contrast: MediaQuery.highContrastOf(context),
      ),
      builder: (context, child) => AppDisplayViewport(
        initial_metrics: widget.initial_display_metrics,
        child: AppUpdateGate(
          child: has_invitation_overlay
              ? InvitationOverlay(key: _invitation_overlay_key, child: child!)
              : child!,
        ),
      ),
      home: const AuthWrapper(),
    );
  }
}

/// 인증 상태에 따른 화면 분기 위젯
class AuthWrapper extends ConsumerStatefulWidget {
  const AuthWrapper({super.key});

  @override
  ConsumerState<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends ConsumerState<AuthWrapper>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // 앱 시작 시 인증 상태 확인
    Future.microtask(() {
      ref.read(authProvider.notifier).checkAuthStatus();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final auth_state = ref.read(authProvider);
      if (auth_state.status == AuthStatus.authenticated &&
          !auth_state.requires_profile_setup &&
          auth_state.user != null) {
        unawaited(ref.read(notificationProvider.notifier).fetchUnreadCount());
      }
      unawaited(ref.read(pushCoordinatorProvider).onAppResumed());
      if (ref.read(pushPreferencesEnabledProvider)) {
        unawaited(
          ref.read(pushPreferenceControllerProvider.notifier).refresh(),
        );
      }
      unawaited(ref.read(widgetSyncCoordinatorProvider).sync());
      unawaited(ref.read(shiftAlarmProvider.notifier).sync());
    }
  }

  Future<void> _startAuthenticatedPush(String? user_id) async {
    if (user_id == null) return;
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    await ref.read(shiftAlarmProvider.notifier).initial_authorization;
    if (!mounted) return;
    final current = ref.read(authProvider);
    if (current.status == AuthStatus.authenticated &&
        !current.requires_profile_setup &&
        current.user?.id == user_id) {
      await ref
          .read(pushCoordinatorProvider)
          .startAuthenticated(user_id: user_id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final push_preferences_enabled = ref.watch(pushPreferencesEnabledProvider);
    if (push_preferences_enabled) {
      ref.listen(pushPreferenceControllerProvider, (previous, next) {
        // Keep the subscription here so logout can read the coordinator
        // without a dependency back to authProvider.
        if ((next.mode == PushPreferenceMode.enabled &&
                previous?.preference?.push_enabled != true) ||
            (next.mode == PushPreferenceMode.legacy &&
                previous?.mode != PushPreferenceMode.legacy)) {
          unawaited(
            ref.read(pushCoordinatorProvider).requestPermissionAndSync(),
          );
        }
      });
    }
    ref.listen<AuthState>(authProvider, (previous, next) {
      if (next.status != previous?.status ||
          next.user?.id != previous?.user?.id ||
          next.user?.timezone != previous?.user?.timezone ||
          next.requires_profile_setup != previous?.requires_profile_setup) {
        final is_ready =
            next.status == AuthStatus.authenticated &&
            !next.requires_profile_setup;
        final alarm_coordinator = ref.read(shiftAlarmProvider.notifier);
        if (is_ready && next.user != null) {
          alarm_coordinator.setSession(next.user!.id, next.user!.timezone);
        } else {
          alarm_coordinator.pauseSession();
          unawaited(alarm_coordinator.sync());
        }
        unawaited(
          ref
              .read(widgetSyncCoordinatorProvider)
              .setSession(
                owner_id: is_ready ? next.user?.id : null,
                timezone: is_ready ? next.user?.timezone : null,
              ),
        );
      }
      final coordinator = ref.read(pushCoordinatorProvider);
      final previous_id = previous?.status == AuthStatus.authenticated
          ? previous?.user?.id
          : null;
      final next_id = next.status == AuthStatus.authenticated
          ? next.user?.id
          : null;
      final previous_ready_id = previous?.requires_profile_setup == false
          ? previous_id
          : null;
      final next_ready_id = next.requires_profile_setup ? null : next_id;
      if (previous_id != null &&
          (previous_id != next_id ||
              (previous_ready_id != null && next_ready_id == null))) {
        ref.read(pendingPushNotificationNavigationProvider.notifier).state =
            false;
        unawaited(coordinator.stopAuthenticated());
      }
      if (next_ready_id != null && previous_ready_id != next_ready_id) {
        unawaited(_startAuthenticatedPush(next_ready_id));
      }
      if (push_preferences_enabled &&
          next_id != null &&
          !next.requires_profile_setup &&
          (previous_id != next_id ||
              previous?.requires_profile_setup == true)) {
        unawaited(
          ref.read(pushPreferenceControllerProvider.notifier).refresh(),
        );
      }
      if (next.status == AuthStatus.unauthenticated &&
          previous?.status == AuthStatus.authenticated) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            rootNavigatorKey.currentState?.popUntil((route) => route.isFirst);
          }
        });
      }
    });

    switch (authState.status) {
      case AuthStatus.initial:
        // 로딩 중
        return const _SplashScreen();

      case AuthStatus.authenticated:
        // 인증됨
        if (authState.requires_profile_setup && authState.user != null) {
          // 서버가 가입 프로필 미완료로 판정한 사용자
          return ProfileSetupPage(user: authState.user!);
        }
        // 기존 회원: 캘린더 페이지
        return MainTabPage(key: ValueKey(authState.user?.id));

      case AuthStatus.unauthenticated:
        // 인증 안됨: 로그인 페이지
        return const LoginPage();
    }
  }
}

/// 스플래시 화면
class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: AppTheme.of(context).background_color,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // 앱 아이콘
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: AppTheme.of(context).primary_color,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.of(
                      context,
                    ).primary_color.withValues(alpha: 0.12),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Icon(
                CupertinoIcons.calendar,
                size: 50,
                color: AppTheme.of(context).on_primary_color,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              AppConstants.app_name,
              style: AppTheme.of(context).heading_medium,
            ),
            const SizedBox(height: 40),
            const CupertinoActivityIndicator(),
          ],
        ),
      ),
    );
  }
}

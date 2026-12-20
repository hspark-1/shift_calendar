// ignore_for_file: non_constant_identifier_names

import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:shift_mate/main.dart' as app_main;
import 'package:shift_mate/features/auth/presentation/pages/login_page.dart';
import 'package:shift_mate/features/auth/presentation/pages/profile_setup_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shift_mate/core/services/token_service.dart';
import 'package:shift_mate/features/auth/data/models/phone_verification_models.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:shift_mate/core/constants/api_constants.dart';
import 'package:shift_mate/core/constants/app_constants.dart';
import 'package:shift_mate/features/friend/data/models/notification_model.dart';
import 'package:shift_mate/features/friend/presentation/pages/friend_calendar_page.dart';
import 'package:shift_mate/features/friend/presentation/pages/friend_list_page.dart';
import 'package:shift_mate/features/friend/presentation/pages/notification_page.dart';
import 'package:shift_mate/features/group/application/group_providers.dart';
import 'package:shift_mate/features/group/domain/entities/group_models.dart';
import 'package:shift_mate/features/group/domain/repositories/group_repository.dart';
import 'package:shift_mate/features/group/presentation/pages/group_calendar_page.dart';
import 'package:shift_mate/core/navigation/app_navigation.dart';
import 'package:shift_mate/core/navigation/main_tab_page.dart';
import 'package:shift_mate/core/push/push_providers.dart';
import 'package:shift_mate/core/push/device_remote_datasource.dart';
import 'package:shift_mate/core/push/installation_id_service.dart';
import 'package:shift_mate/core/push/push_coordinator.dart';
import 'package:shift_mate/core/push/push_preference_remote_datasource.dart';
import 'package:shift_mate/core/network/account_request_scope.dart';
import 'package:shift_mate/core/network/api_exception.dart';
import 'package:shift_mate/core/theme/app_theme.dart';
import 'package:shift_mate/core/theme/app_appearance.dart';
import 'package:shift_mate/core/theme/app_appearance_provider.dart';
import 'package:shift_mate/core/theme/app_appearance_store.dart';
import 'package:shift_mate/features/app_update/application/app_update_controller.dart';
import 'package:shift_mate/features/auth/presentation/pages/settings_page.dart';
import 'package:shift_mate/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:shift_mate/features/auth/domain/entities/profile_image_upload.dart';
import 'package:shift_mate/features/auth/domain/entities/user.dart';
import 'package:shift_mate/features/auth/presentation/providers/auth_provider.dart';
import 'package:shift_mate/features/calendar/data/models/event_api_model.dart';
import 'package:shift_mate/features/calendar/data/models/work_shift_api_model.dart';
import 'package:shift_mate/features/calendar/data/services/calendar_service.dart';
import 'package:shift_mate/features/calendar/presentation/pages/calendar_page.dart';
import 'package:shift_mate/features/calendar/presentation/providers/shift_types_provider.dart';
import 'package:shift_mate/features/friend/data/services/friend_service.dart';
import 'package:shift_mate/features/friend/data/models/friend_model.dart';
import 'package:shift_mate/features/friend/data/services/notification_service.dart';
import 'package:shift_mate/features/friend/presentation/providers/friend_provider.dart';
import 'package:shift_mate/features/friend/presentation/providers/notification_provider.dart';
import 'package:shift_mate/features/friend/presentation/widgets/add_friend_modal.dart';
import 'package:shift_mate/features/invitation/application/invitation_inbox.dart';
import 'package:shift_mate/features/invitation/data/api_invitation_repository.dart';
import 'package:shift_mate/features/invitation/data/invitation_links.dart';
import 'package:shift_mate/features/invitation/data/mock_invitation_repository.dart';
import 'package:shift_mate/features/invitation/domain/invitation.dart';
import 'package:shift_mate/features/invitation/presentation/invitation_overlay.dart';
import 'package:shift_mate/features/invitation/presentation/invitation_review_page.dart';

import '../../helpers/phone_auth_fakes.dart';

class _AuthRepository implements AuthRepository {
  @override
  Future<bool> isLoggedIn() async => true;
  @override
  Future<User> getProfile() async => const User(
    id: 'tab-user',
    email: 'test@example.com',
    name: '테스트',
    phone: '01012345678',
    requires_profile_setup: false,
  );
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _LoginRepository extends _AuthRepository {
  bool logged_in = false;
  User user = const User(
    id: 'first',
    email: 'test@example.com',
    name: '테스트',
    phone: '01012345678',
    requires_profile_setup: false,
  );
  @override
  Future<bool> isLoggedIn() async => logged_in;
  @override
  Future<User> getProfile() async => user;
  @override
  Future<AuthResponse> loginWithGoogle() async {
    logged_in = true;
    return AuthResponse(
      user: user,
      access_token: 'test-token',
      refresh_token: 'test-refresh',
      expires_at: DateTime(2030),
      requires_profile_setup: user.requires_profile_setup ?? false,
    );
  }

  @override
  Future<void> logout() async {
    logged_in = false;
  }
}

class _FailingClearTokenService extends TokenService {
  @override
  Future<void> clearTokens() async => throw StateError('test storage failure');
}

class _TrackingPushCoordinator extends PushCoordinator {
  final started_owners = <String>[];
  int permission_sync_requests = 0;

  _TrackingPushCoordinator()
    : super(
        firebase_enabled: false,
        device_remote_datasource: DeviceRemoteDataSource(Dio()),
        installation_id_service: InstallationIdService(),
        on_notification_tap: () async {},
        on_foreground_message: () async {},
      );

  @override
  Future<void> startAuthenticated({required String user_id}) async {
    started_owners.add(user_id);
  }

  @override
  Future<void> requestPermissionAndSync() async {
    permission_sync_requests++;
  }
}

class _SignupConflictRepository extends _LoginRepository {
  TokenService? logout_token_service;
  int logout_count = 0;
  int profile_reads = 0;
  int signup_requests = 0;

  @override
  Future<void> logout() async {
    logout_count++;
    await logout_token_service?.clearTokens();
    await super.logout();
  }

  @override
  Future<User> getProfile() async {
    profile_reads++;
    return user;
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
    signup_requests++;
    throw ApiException(
      code: 'PROFILE_ALREADY_COMPLETED',
      message: '이미 가입 프로필을 완료했습니다.',
      statusCode: 409,
    );
  }
}

class _CalendarService extends CalendarService {
  _CalendarService({this.work_shifts = const [], this.events = const []})
    : super(Dio());
  final List<WorkShiftApiModel> work_shifts;
  final List<EventApiModel> events;
  int reads = 0;
  @override
  Future<CalendarRangeResponse> getCalendarRange({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    reads++;
    return CalendarRangeResponse(
      success: true,
      data: CalendarRangeData(
        workShifts: work_shifts
            .where(
              (shift) =>
                  !shift.workDate.isBefore(startDate) &&
                  !shift.workDate.isAfter(endDate),
            )
            .toList(),
        events: events
            .where(
              (event) =>
                  !event.endAt.isBefore(startDate) &&
                  !event.startAt.isAfter(endDate),
            )
            .toList(),
      ),
    );
  }
}

class _FriendService extends FriendService {
  _FriendService() : super(Dio());

  @override
  Future<SearchUserResponse> searchUser(String query) async =>
      SearchUserResponse(
        success: true,
        user: SearchUserModel(
          userId: 'requester-1',
          name: '요청한 친구',
          email: query,
          isFriend: false,
          hasPendingRequest: true,
          pendingRequestDirection: 'received',
        ),
      );

  @override
  Future<CalendarRangeResponse> getFriendCalendarRange({
    required String friendUserId,
    required DateTime startDate,
    required DateTime endDate,
  }) async => CalendarRangeResponse(
    success: true,
    data: CalendarRangeData(workShifts: [], events: []),
  );
}

class _GroupRepository implements GroupRepository {
  @override
  Future<PaginatedGroups> getGroups({int page = 1, int limit = 20}) async => (
    groups: [
      GroupSummary(
        group_id: 'group-1',
        name: '초대 그룹',
        timezone: 'Asia/Seoul',
        my_role: GroupRole.member,
        member_count: 0,
        members_preview: const [],
        created_at: DateTime(2026),
        updated_at: DateTime(2026),
      ),
    ],
    pagination: const GroupPagination(
      page: 1,
      limit: 20,
      total: 1,
      total_pages: 1,
    ),
  );

  @override
  Future<PaginatedGroupInvitations> getReceivedInvitations({
    GroupInvitationStatus? status,
    int page = 1,
    int limit = 20,
  }) async => (
    invitations: [
      GroupInvitation(
        invitation_id: 'invitation-1',
        group: const GroupInvitationGroup(
          group_id: 'group-1',
          name: '초대 그룹',
          member_count: 1,
        ),
        inviter: const GroupUserSummary(user_id: 'inviter', name: '초대자'),
        invitee_user_id: 'tab-user',
        status: GroupInvitationStatus.pending,
        expires_at: DateTime(2030),
        created_at: DateTime(2026),
      ),
    ],
    pagination: const GroupPagination(
      page: 1,
      limit: 20,
      total: 1,
      total_pages: 1,
    ),
  );

  @override
  Future<GroupDetail> getGroupDetail(String group_id) async => GroupDetail(
    group_id: group_id,
    name: '초대 그룹',
    timezone: 'Asia/Seoul',
    my_role: GroupRole.member,
    member_count: 0,
    members: const [],
    created_by_user_id: 'owner',
    created_at: DateTime(2026),
    updated_at: DateTime(2026),
  );

  @override
  Future<GroupCalendarRange> getGroupCalendarRange({
    required String group_id,
    required DateTime start_date,
    required DateTime end_date,
  }) async => GroupCalendarRange(
    group: GroupCalendarHeader(
      group_id: group_id,
      name: '초대 그룹',
      timezone: 'Asia/Seoul',
    ),
    start_date: start_date.toIso8601String(),
    end_date: end_date.toIso8601String(),
    members: const [],
    work_shifts: const [],
    events: const [],
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FriendNotifier extends FriendListNotifier {
  _FriendNotifier({bool with_friends = false}) : super(FriendService(Dio())) {
    if (with_friends) {
      state = FriendListState(
        friends: [
          FriendModel(
            userId: 'friend-1',
            name: '친구',
            email: 'friend@example.com',
            friendLevel: 1,
            canView: true,
            createdAt: DateTime.utc(2026, 11, 12),
          ),
        ],
      );
    }
  }
  @override
  Future<void> loadFriends({int page = 1, int limit = 20}) async {}
}

class _NotificationNotifier extends NotificationNotifier {
  _NotificationNotifier({List<NotificationModel> notifications = const []})
    : super(NotificationService(Dio()), FriendService(Dio())) {
    state = NotificationState(notifications: notifications);
  }
  void setNotification(NotificationModel notification) {
    state = state.copyWith(notifications: [notification]);
  }

  Completer<bool>? response;
  @override
  Future<bool> handleNotificationAction({
    required NotificationModel notification,
    required NotificationAction action,
  }) async => response == null ? true : await response!.future;
  int load_count = 0;
  @override
  Future<void> fetchUnreadCount() async {}
  @override
  Future<void> loadNotifications({int page = 1, int limit = 20}) async {
    load_count++;
  }
}

Future<
  ({
    ProviderContainer container,
    GlobalKey<NavigatorState> root_key,
    _NotificationNotifier notifications,
  })
>
_pumpTabs(
  WidgetTester tester, {
  bool pending = false,
  Size screen_size = const Size(390, 844),
  bool reduce_motion = false,
  bool dark_mode = false,
  bool high_contrast = false,
  double text_scale = 1,
  bool with_friends = false,
  EdgeInsets safe_padding = EdgeInsets.zero,
  List<NotificationModel> initial_notifications = const [],
  InvitationRepository? invitation_repository,
}) async {
  await tester.binding.setSurfaceSize(screen_size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final notifications = _NotificationNotifier(
    notifications: initial_notifications,
  );
  final container = ProviderContainer(
    overrides: [
      authRepositoryProvider.overrideWithValue(_AuthRepository()),
      calendarServiceProvider.overrideWithValue(_CalendarService()),
      friendServiceProvider.overrideWithValue(_FriendService()),
      groupRepositoryProvider.overrideWithValue(_GroupRepository()),
      shiftTypesProvider.overrideWith((ref) async => []),
      friendListProvider.overrideWith(
        (ref) => _FriendNotifier(with_friends: with_friends),
      ),
      notificationProvider.overrideWith((ref) => notifications),
      if (invitation_repository != null) ...[
        invitationRepositoryProvider.overrideWithValue(invitation_repository),
        appUpdateControllerProvider.overrideWith(
          (ref) => AppUpdateController(repository: null),
        ),
      ],
    ],
  );
  addTearDown(container.dispose);
  await container.read(authProvider.notifier).checkAuthStatus();
  if (invitation_repository != null) {
    await container.read(appUpdateControllerProvider.notifier).check();
  }
  container.read(pendingPushNotificationNavigationProvider.notifier).state =
      pending;
  final root_key = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: CupertinoApp(
        navigatorKey: root_key,
        navigatorObservers: [rootNavigationObserver],
        theme: dark_mode ? AppTheme.darkTheme : AppTheme.lightTheme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            size: screen_size,
            padding: safe_padding,
            viewPadding: safe_padding,
            highContrast: high_contrast,
            disableAnimations: reduce_motion,
            textScaler: TextScaler.linear(text_scale),
          ),
          child: RepaintBoundary(
            key: const ValueKey('main-tabs-capture'),
            child: invitation_repository == null
                ? child!
                : InvitationOverlay(child: child!),
          ),
        ),
        home: const MainTabPage(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return (
    container: container,
    root_key: root_key,
    notifications: notifications,
  );
}

Future<void> _expectContinuousTabBackground(
  WidgetTester tester,
  Rect bar_rect,
  Rect page_rect,
) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(const ValueKey('main-tabs-capture')),
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage();
    try {
      final pixels = (await image.toByteData())!;
      // 같은 세로 전환 음영이 바 위와 홈 인디케이터 영역까지 이어져야 한다.
      final sample_x = (page_rect.left - 6).floor();
      final upper_pixel =
          ((bar_rect.top - 24).floor() * image.width + sample_x) * 4;
      final lower_pixel = ((image.height - 2) * image.width + sample_x) * 4;
      for (var channel = 0; channel < 3; channel++) {
        expect(
          pixels.getUint8(lower_pixel + channel),
          closeTo(pixels.getUint8(upper_pixel + channel), 2),
        );
      }
    } finally {
      image.dispose();
    }
  });
}

Future<void> _captureTabFrame(WidgetTester tester, String name) async {
  final output_path = Platform.environment['NAV_RENDER_OUTPUT'];
  if (output_path == null) return;
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(const ValueKey('main-tabs-capture')),
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage();
    try {
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final output_dir = Directory(output_path);
      await output_dir.create(recursive: true);
      await File(
        '${output_dir.path}/$name.png',
      ).writeAsBytes(bytes!.buffer.asUint8List());
    } finally {
      image.dispose();
    }
  });
}

Color _tabIconColor(WidgetTester tester, int index) {
  return tester
      .widget<Icon>(
        find.descendant(
          of: find.byKey(ValueKey('main-tab-$index')),
          matching: find.byType(Icon),
        ),
      )
      .color!;
}

NotificationModel _notification({
  NotificationActionType action = NotificationActionType.navigate,
  bool group = false,
  String friend_id = 'friend-1',
}) => NotificationModel(
  notificationId: 'notification-1',
  notificationType: group && action == NotificationActionType.accept
      ? NotificationType.groupInvitation
      : NotificationType.friendRequest,
  title: '경로 테스트',
  body: '바로가기',
  payload: NotificationPayload.fromJson({
    'related_user_id': friend_id,
    'request_id': 'request-1',
    if (group) ...{
      'group_id': 'group-1',
      'invitation_id': 'invitation-1',
      'invitation_status': 'PENDING',
    },
  }),
  actions: [
    NotificationAction(
      type: action,
      label: switch (action) {
        NotificationActionType.accept => '수락',
        NotificationActionType.reject => '거절',
        _ => '친구 목록 보기',
      },
      route: '/friends',
    ),
    if (group && action == NotificationActionType.accept)
      NotificationAction(type: NotificationActionType.reject, label: '거절'),
  ],
  isRead: true,
  createdAt: DateTime(2026, 11, 12),
);

void _expectFriendTabSelected(WidgetTester tester) {
  final semantics = tester.widget<Semantics>(
    find
        .ancestor(
          of: find.byKey(const ValueKey('main-tab-1')),
          matching: find.byType(Semantics),
        )
        .first,
  );
  expect(semantics.properties.selected, isTrue);
}

void main() {
  setUpAll(() async {
    dotenv.testLoad(fileInput: '');
    await initializeDateFormatting('ko_KR');
    for (final entry in {
      'Cafe24SsurroundAir': 'assets/fonts/Cafe24SsurroundAir-v1.1.ttf',
      'Cafe24Ssurround': 'assets/fonts/Cafe24Ssurround-v2.0.ttf',
      'packages/cupertino_icons/CupertinoIcons':
          'packages/cupertino_icons/assets/CupertinoIcons.ttf',
    }.entries) {
      await (FontLoader(
        entry.key,
      )..addFont(rootBundle.load(entry.value))).load();
    }
  });
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('로그인·가입 뒤 초대를 한 번 열고 친구 요청과 그룹 승인 대기를 처리한다', (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    await tester.binding.setSurfaceSize(const Size(375, 667));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repository = _LoginRepository();
    repository.user = repository.user.copyWith(requires_profile_setup: true);
    final links = StreamController<String>();
    addTearDown(links.close);
    final container = ProviderContainer(
      overrides: [
        appUpdateControllerProvider.overrideWith(
          (ref) => AppUpdateController(repository: null),
        ),
        authRepositoryProvider.overrideWithValue(repository),
        pushPreferencesEnabledProvider.overrideWithValue(false),
        initialAppearanceProvider.overrideWithValue(AppAppearance.dark),
        calendarServiceProvider.overrideWithValue(_CalendarService()),
        friendServiceProvider.overrideWithValue(_FriendService()),
        groupRepositoryProvider.overrideWithValue(_GroupRepository()),
        shiftTypesProvider.overrideWith((ref) async => []),
        friendListProvider.overrideWith((ref) => _FriendNotifier()),
        notificationProvider.overrideWith((ref) => _NotificationNotifier()),
        invitationRepositoryProvider.overrideWithValue(
          MockInvitationRepository(),
        ),
        invitationLinkStreamProvider.overrideWithValue(links.stream),
        invitationLinkParserProvider.overrideWithValue(
          const InvitationLinkParser(
            https_host: 'www.shiftmate.co.kr',
            kakao_app_key: 'test-key',
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const RepaintBoundary(
          key: ValueKey('main-tabs-capture'),
          child: app_main.ShiftMateApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);

    links.add('https://www.shiftmate.co.kr/invite/sm-mock-friend');
    await tester.pumpAndSettle();
    expect(find.byType(InvitationReviewPage), findsNothing);
    await tester.tap(find.byKey(const Key('google_login_button')));
    await tester.pumpAndSettle();
    expect(find.byType(ProfileSetupPage), findsOneWidget);
    expect(find.byType(InvitationReviewPage), findsNothing);

    links.add(
      'kakaotest-key://kakaolink?action=invite&invite_token=sm-mock-friend',
    );
    repository.user = repository.user.copyWith(requires_profile_setup: false);
    await container.read(authProvider.notifier).checkAuthStatus();
    await tester.pumpAndSettle();
    expect(find.byType(InvitationReviewPage), findsOneWidget);
    expect(find.text('친구 추가'), findsOneWidget);
    final inviter_name = find.text('테스트 사용자');
    final phone_last4 = find.text('•••• 0000');
    expect(
      tester.getTopLeft(phone_last4).dy,
      greaterThan(tester.getBottomLeft(inviter_name).dy),
    );
    expect(
      tester.widget<Text>(phone_last4).style!.fontSize,
      lessThan(tester.widget<Text>(inviter_name).style!.fontSize!),
    );
    expect(find.bySemanticsLabel('전화번호 끝 네 자리 0000'), findsOneWidget);
    await tester.tap(find.text('친구 요청 보내기'));
    await tester.pumpAndSettle();
    expect(find.text('친구 요청을 보냈어요.'), findsOneWidget);
    expect(phone_last4, findsOneWidget);
    expect(container.read(invitationInboxProvider), isNull);
    links.add('https://www.shiftmate.co.kr/invite/sm-mock-friend');
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('친구 추가 닫기'));
    await tester.pumpAndSettle();
    expect(find.byType(InvitationReviewPage), findsNothing);
    expect(app_main.rootNavigatorKey.currentState!.canPop(), isFalse);

    final root = app_main.rootNavigatorKey.currentState!;
    final draft_field = find.byKey(
      const ValueKey('invitation-background-draft'),
    );
    final form = root.push<bool>(
      CupertinoPageRoute<bool>(
        builder: (_) => const CupertinoPageScaffold(
          child: SafeArea(
            child: CupertinoTextField(
              key: ValueKey('invitation-background-draft'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(draft_field, '작성 중인 내용');
    final draft_focus = tester
        .widget<EditableText>(
          find.descendant(of: draft_field, matching: find.byType(EditableText)),
        )
        .focusNode;
    links.add('https://www.shiftmate.co.kr/invite/sm-mock-group-approval');
    await tester.pumpAndSettle();
    expect(draft_field, findsOneWidget);
    expect(draft_focus.hasFocus, isFalse);
    expect(find.text('그룹 초대'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('그룹 초대 닫기'));
    await tester.pumpAndSettle();
    expect(find.byType(InvitationReviewPage), findsNothing);
    expect(find.text('작성 중인 내용'), findsOneWidget);
    expect(draft_focus.hasFocus, isTrue);

    links.add('https://www.shiftmate.co.kr/invite/sm-mock-friend');
    await tester.pumpAndSettle();
    expect(find.text('친구 추가'), findsOneWidget);
    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();
    expect(find.byType(InvitationReviewPage), findsNothing);
    expect(find.text('작성 중인 내용'), findsOneWidget);

    final loading = root.push<void>(
      CupertinoDialogRoute<void>(
        context: tester.element(draft_field),
        builder: (_) => const CupertinoAlertDialog(content: Text('저장 중')),
      ),
    );
    await tester.pumpAndSettle();
    links.add('https://www.shiftmate.co.kr/invite/sm-mock-group-approval');
    await tester.pumpAndSettle();
    expect(find.text('저장 중'), findsOneWidget);
    expect(find.text('그룹 초대'), findsOneWidget);
    root.pop();
    await tester.pumpAndSettle();
    await loading;
    expect(find.text('저장 중'), findsNothing);
    expect(find.text('그룹 초대'), findsOneWidget);
    root.pop(true);
    await tester.pumpAndSettle();
    expect(await form, isTrue);
    final card = find.byKey(const ValueKey('invitation-review-card'));
    final join_button = find.text('그룹 참여하기');
    expect(find.byType(CalendarPage), findsOneWidget);
    expect(find.text('그룹 초대'), findsOneWidget);
    expect(find.text('테스트 그룹'), findsOneWidget);
    expect(find.text('초대한 사람 테스트 사용자'), findsOneWidget);
    expect(find.text('구성원 4명'), findsOneWidget);
    expect(find.descendant(of: card, matching: join_button), findsOneWidget);
    expect(tester.getRect(card).center, const Offset(187.5, 333.5));
    await _captureTabFrame(tester, 'group-invitation-portrait');

    await tester.binding.setSurfaceSize(const Size(667, 375));
    await tester.pumpAndSettle();
    expect(tester.getRect(card).center, const Offset(333.5, 187.5));
    await _captureTabFrame(tester, 'group-invitation-landscape');
    await tester.tap(join_button);
    await tester.pumpAndSettle();
    expect(find.text('그룹 가입 승인을 기다리고 있어요.'), findsOneWidget);
    expect(card, findsOneWidget);
    await tester.tap(find.bySemanticsLabel('그룹 초대 닫기'));
    await tester.pumpAndSettle();
    expect(card, findsNothing);

    links.add('https://www.shiftmate.co.kr/invite/sm-mock-expired');
    await tester.pumpAndSettle();
    expect(find.text('초대가 만료됐어요. 새 링크를 요청해주세요.'), findsOneWidget);
    expect(container.read(invitationInboxProvider), isNull);
    await tester.tap(find.bySemanticsLabel('초대 확인 닫기'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('main-tab-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('add-friend-button')));
    await tester.pumpAndSettle();
    expect(find.text('전화번호로 친구 찾기'), findsOneWidget);
    await tester.tap(find.text('카카오톡으로 친구 초대'));
    await tester.pumpAndSettle();
    expect(find.text('모의 공유를 확인했어요.'), findsOneWidget);
    await tester.tap(find.text('닫기'));
    await tester.pumpAndSettle();

    links.add('https://www.shiftmate.co.kr/invite/sm-mock-friend');
    await tester.pumpAndSettle();
    expect(find.byType(InvitationReviewPage), findsOneWidget);
    expect(await container.read(authProvider.notifier).logout(), isTrue);
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.byType(InvitationReviewPage), findsNothing);
    expect(container.read(invitationInboxProvider), isNull);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('그룹 정보 위에서 친구·그룹 초대를 열고 닫아도 같은 화면이 유지된다', (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    final app = await _pumpTabs(
      tester,
      invitation_repository: MockInvitationRepository(),
    );
    await tester.tap(find.byKey(const ValueKey('main-tab-1')));
    await tester.pumpAndSettle();
    final tabs = AppTabNavigation.maybeOf(
      tester.element(find.byType(FriendListPage)),
    )!;
    tabs.openFriends(
      section: FriendTabSection.groups,
      detail_builder: (_) => const GroupCalendarPage(group_id: 'group-1'),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('group-calendar-management-button')),
    );
    await tester.pumpAndSettle();
    final group_info = find.text('그룹 정보');
    final group_info_element = tester.element(group_info);
    final inbox = app.container.read(invitationInboxProvider.notifier);
    for (final (token, title) in [
      ('sm-mock-group', '그룹 초대'),
      ('sm-mock-friend', '친구 추가'),
    ]) {
      await inbox.receive(token);
      await tester.pumpAndSettle();
      expect(find.text(title), findsOneWidget);
      expect(find.byType(InvitationReviewPage), findsOneWidget);
      expect(app.root_key.currentState!.canPop(), isFalse);
      await inbox.receive(token);
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('$title 닫기'));
      await tester.pumpAndSettle();
      expect(find.byType(InvitationReviewPage), findsNothing);
      expect(tester.element(group_info), same(group_info_element));
    }
  });

  for (final scenario in [
    (size: const Size(320, 568), dark_mode: false, root_form: false),
    (size: const Size(667, 375), dark_mode: true, root_form: true),
  ]) {
    final size = scenario.size;
    testWidgets('이미 친구인 초대는 중앙 카드에서 친구 캘린더로 연결한다 $size', (tester) async {
      FlutterSecureStorage.setMockInitialValues({});
      final paths = <String>[];
      final dio = Dio()
        ..interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              paths.add(options.path);
              handler.resolve(
                Response<Object?>(
                  requestOptions: options,
                  data: <String, dynamic>{
                    'success': true,
                    'data': <String, dynamic>{
                      'invite_type': 'FRIEND_INVITE',
                      'status': 'ALREADY_FRIENDS',
                      'friend': <String, dynamic>{
                        'addressee_user_id': 'friend-1',
                        'name': '초대 보낸 친구',
                        'profile_image_url': null,
                      },
                    },
                  },
                ),
              );
            },
          ),
        );
      addTearDown(() => dio.close(force: true));
      final app = await _pumpTabs(
        tester,
        screen_size: size,
        dark_mode: scenario.dark_mode,
        with_friends: true,
        invitation_repository: ApiInvitationRepository(dio),
      );
      if (scenario.root_form) {
        unawaited(
          app.root_key.currentState!.push(
            CupertinoPageRoute<void>(builder: (_) => const Text('열려 있는 폼')),
          ),
        );
        await tester.pumpAndSettle();
      }
      await app.container
          .read(invitationInboxProvider.notifier)
          .receive('AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA');
      await tester.pumpAndSettle();

      final card = find.byKey(const ValueKey('invitation-review-card'));
      final rect = tester.getRect(card);
      expect(rect.center.dx, closeTo(size.width / 2, 1));
      expect(rect.center.dy, closeTo(size.height / 2, 1));
      expect(rect.left, greaterThanOrEqualTo(AppTheme.spacing_md));
      expect(rect.top, greaterThanOrEqualTo(AppTheme.spacing_md));
      expect(rect.width, lessThanOrEqualTo(360));
      expect(
        scenario.root_form ? find.text('열려 있는 폼') : find.byType(CalendarPage),
        findsOneWidget,
      );
      expect(find.byType(FriendModalProfile), findsOneWidget);
      expect(find.text('초대 보낸 친구'), findsOneWidget);
      expect(find.textContaining('••••'), findsNothing);
      expect(find.text('이미 친구입니다'), findsOneWidget);
      expect(find.text('친구 요청 보내기'), findsNothing);
      await _captureTabFrame(tester, 'friend-invitation-${size.width.toInt()}');

      await tester.tap(find.text('친구 캘린더 열기'));
      await tester.pumpAndSettle();
      expect(card, findsNothing);
      if (scenario.root_form) {
        expect(find.text('열려 있는 폼'), findsOneWidget);
        expect(
          find.byType(FriendCalendarPage, skipOffstage: false),
          findsNothing,
        );
        app.root_key.currentState!.pop();
        await tester.pumpAndSettle();
      }
      expect(find.byType(FriendCalendarPage), findsOneWidget);
      expect(paths, ['/invitations/resolve']);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    '실제 앱 외관 설정·OS 변경·재실행용 저장과 탭/달력/route 상태를 보존한다',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final dispatcher = tester.binding.platformDispatcher;
      dispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(dispatcher.clearPlatformBrightnessTestValue);
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final service = _CalendarService(
        work_shifts: [
          for (var index = -6; index < 9; index++)
            WorkShiftApiModel(
              workShiftId: 'appearance-shift-$index',
              workDate: today.add(Duration(days: index)),
              shiftTypeCode: ['D', 'E', 'N', 'OFF'][index.abs() % 4],
              shiftTypeName: ['데이', '이브닝', '나이트', '휴무'][index.abs() % 4],
              shiftTypeColor: [
                0xFF0061A4,
                0xFFE8A87C,
                0xFF352B70,
                0xFFB9D8B4,
              ][index.abs() % 4],
              startTime: '07:00:00',
              endTime: '15:00:00',
              createdAt: now,
              updatedAt: now,
            ),
        ],
        events: [
          EventApiModel(
            eventId: 'appearance-event',
            title: '친구와 저녁 약속',
            allDay: false,
            startAt: today.add(const Duration(hours: 18)),
            endAt: today.add(const Duration(hours: 20)),
            visibilityLevel: 1,
          ),
          EventApiModel(
            eventId: 'appearance-event-range',
            title: '교육 일정',
            allDay: true,
            startAt: today.subtract(const Duration(days: 3)),
            endAt: today.subtract(const Duration(days: 1)),
            visibilityLevel: 1,
          ),
        ],
      );
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(_AuthRepository()),
          appUpdateControllerProvider.overrideWith(
            (_) => AppUpdateController(repository: null),
          ),
          pushPreferencesEnabledProvider.overrideWithValue(false),
          calendarServiceProvider.overrideWithValue(service),
          friendServiceProvider.overrideWithValue(_FriendService()),
          groupRepositoryProvider.overrideWithValue(_GroupRepository()),
          shiftTypesProvider.overrideWith((_) async => []),
          friendListProvider.overrideWith(
            (_) => _FriendNotifier(with_friends: true),
          ),
          notificationProvider.overrideWith((_) => _NotificationNotifier()),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const RepaintBoundary(
            key: ValueKey('main-tabs-capture'),
            child: app_main.ShiftMateApp(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      CupertinoThemeData effectiveTheme() => CupertinoTheme.of(
        tester.element(find.byType(CalendarPage, skipOffstage: false)),
      );
      expect(effectiveTheme().brightness, Brightness.dark);
      expect(
        effectiveTheme().scaffoldBackgroundColor,
        AppTheme.dark.background_color,
      );
      final calendar_state = tester.state<CalendarPageState>(
        find.byType(CalendarPage),
      );
      final tab_state = tester.state(find.byType(MainTabPage));
      await _captureTabFrame(tester, 'appearance-calendar-dark');
      tester.widget<TableCalendar>(find.byType(TableCalendar)).onDaySelected!(
        today,
        today,
      );
      await tester.pumpAndSettle();
      expect(find.text('친구와 저녁 약속'), findsOneWidget);
      expect(find.text('데이'), findsOneWidget);
      await _captureTabFrame(tester, 'appearance-calendar-detail-dark');
      final add_event = find.text('일정 추가하기...');
      await tester.ensureVisible(add_event);
      await tester.tap(add_event);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('personal-event-sheet')), findsOneWidget);
      await _captureTabFrame(tester, 'appearance-event-form-dark');
      final title_field = find.byKey(const Key('personal-event-title-field'));
      await tester.enterText(title_field, '작성 중인 일정');
      final draft = tester.widget<CupertinoTextField>(title_field).controller!;
      draft.selection = TextSelection.collapsed(offset: draft.text.length);
      tester.widget<CupertinoTextField>(title_field).focusNode?.unfocus();
      dispatcher.platformBrightnessTestValue = Brightness.light;
      await tester.pumpAndSettle();
      expect(
        tester.widget<CupertinoTextField>(title_field).controller,
        same(draft),
      );
      expect(draft.text, '작성 중인 일정');
      expect(
        CupertinoTheme.brightnessOf(tester.element(title_field)),
        Brightness.light,
      );
      await _captureTabFrame(tester, 'appearance-event-form-light');
      dispatcher.platformBrightnessTestValue = Brightness.dark;
      await tester.pumpAndSettle();
      expect(draft.text, '작성 중인 일정');
      expect(
        CupertinoTheme.brightnessOf(tester.element(title_field)),
        Brightness.dark,
      );
      await _captureTabFrame(tester, 'appearance-event-form-dark');
      app_main.rootNavigatorKey.currentState!.pop();
      await tester.pumpAndSettle();
      final initial_month = tester
          .widget<TableCalendar>(find.byType(TableCalendar))
          .focusedDay;
      final api_reads = service.reads;
      await tester.tap(find.byIcon(CupertinoIcons.gear));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsPage), findsOneWidget);
      void expectAppearanceRow() {
        expect(find.text('화면'), findsOneWidget);
        expect(find.text('다크 모드 설정'), findsOneWidget);
        expect(find.text('화면 표시'), findsNothing);
        expect(find.text('화면 모드'), findsNothing);
        for (final mode in AppAppearance.values) {
          expect(find.text(mode.label), findsNothing);
        }
      }

      expectAppearanceRow();
      await _captureTabFrame(tester, 'appearance-settings-dark');

      Future<void> choose(AppAppearance appearance) async {
        await tester.ensureVisible(find.text('다크 모드 설정'));
        await tester.tap(find.text('다크 모드 설정'));
        await tester.pumpAndSettle();
        final sheet = find.byType(CupertinoActionSheet);
        expect(sheet, findsOneWidget);
        expect(
          find.descendant(of: sheet, matching: find.text('다크 모드 설정')),
          findsOneWidget,
        );
        for (final mode in AppAppearance.values) {
          expect(
            find.descendant(of: sheet, matching: find.text(mode.label)),
            findsOneWidget,
          );
        }
        await tester.tap(find.byKey(ValueKey('appearance-${appearance.name}')));
        await tester.pumpAndSettle();
        expect(find.byType(SettingsPage), findsOneWidget);
        expectAppearanceRow();
        expect(container.read(appearanceProvider), appearance);
        expect(await AppAppearanceStore().load(), appearance);
        expect(app_main.rootNavigatorKey.currentState!.canPop(), isTrue);
        expect(tester.takeException(), isNull);
      }

      await choose(AppAppearance.light);
      expect(effectiveTheme().brightness, Brightness.light);
      expect(
        effectiveTheme().scaffoldBackgroundColor,
        AppTheme.light.background_color,
      );
      await _captureTabFrame(tester, 'appearance-settings-light');
      await choose(AppAppearance.dark);
      dispatcher.platformBrightnessTestValue = Brightness.light;
      await tester.pumpAndSettle();
      expect(effectiveTheme().brightness, Brightness.dark);
      await choose(AppAppearance.system);
      expect(effectiveTheme().brightness, Brightness.light);
      dispatcher.platformBrightnessTestValue = Brightness.dark;
      await tester.pumpAndSettle();
      expect(effectiveTheme().brightness, Brightness.dark);
      dispatcher.platformBrightnessTestValue = Brightness.light;
      await tester.pumpAndSettle();
      expect(effectiveTheme().brightness, Brightness.light);
      app_main.rootNavigatorKey.currentState!.pop();
      await tester.pumpAndSettle();
      expect(tester.state(find.byType(MainTabPage)), same(tab_state));
      expect(
        tester.state<CalendarPageState>(find.byType(CalendarPage)),
        same(calendar_state),
      );
      expect(
        tester.widget<TableCalendar>(find.byType(TableCalendar)).focusedDay,
        initial_month,
      );
      expect(service.reads, api_reads);
      expect(find.text('친구와 저녁 약속'), findsOneWidget);
      expect(find.text('데이'), findsOneWidget);
      await _captureTabFrame(tester, 'appearance-calendar-detail-light');
      final calendar = tester.widget<TableCalendar>(find.byType(TableCalendar));
      expect(calendar.selectedDayPredicate?.call(today), isTrue);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    },
    skip: !AppConstants.dark_mode_enabled,
  );

  for (final screen_size in [
    const Size(375, 667),
    const Size(844, 390),
    const Size(768, 1024),
  ]) {
    testWidgets('하단 선택 배경과 색상은 연속 탭에서도 현재 위치부터 부드럽게 전환한다: $screen_size', (
      tester,
    ) async {
      await _pumpTabs(
        tester,
        screen_size: screen_size,
        dark_mode: screen_size.width == 768,
        text_scale: screen_size.width == 768 ? 2 : 1,
        with_friends: true,
      );
      final indicator = find.byKey(const ValueKey('main-tab-indicator'));
      final bar = find.byKey(const ValueKey('main-glass-tab-bar'));
      final tab_rects = List.generate(
        3,
        (index) => tester.getRect(find.byKey(ValueKey('main-tab-$index'))),
      );
      final bar_rect = tester.getRect(bar);
      final selected_color = _tabIconColor(tester, 0);
      final unselected_color = _tabIconColor(tester, 1);
      final initial_rect = tester.getRect(indicator);
      expect(initial_rect.center.dx, closeTo(tab_rects[0].center.dx, 0.01));
      expect(initial_rect.width, closeTo(tab_rects[0].width, 0.01));
      expect(tab_rects[0].height, greaterThanOrEqualTo(44));

      await tester.tap(find.byKey(const ValueKey('main-tab-1')));
      await tester.pump();
      expect(tester.getRect(indicator), initial_rect);
      await tester.pump(const Duration(milliseconds: 70));
      final moving_x = tester.getCenter(indicator).dx;
      expect(moving_x, greaterThan(tab_rects[0].center.dx));
      expect(moving_x, lessThan(tab_rects[1].center.dx));
      final progress = Curves.easeOutCubic.transform(70 / 280);
      expect(
        _tabIconColor(tester, 0),
        Color.lerp(selected_color, unselected_color, progress),
      );
      expect(
        _tabIconColor(tester, 1),
        Color.lerp(unselected_color, selected_color, progress),
      );

      await tester.tap(find.byKey(const ValueKey('main-tab-2')));
      await tester.pump();
      expect(tester.getCenter(indicator).dx, closeTo(moving_x, 0.01));
      await tester.pump(const Duration(milliseconds: 70));
      expect(tester.getCenter(indicator).dx, greaterThan(moving_x));
      await tester.pumpAndSettle();
      expect(
        tester.getCenter(indicator).dx,
        closeTo(tab_rects[2].center.dx, 0.01),
      );
      expect(_tabIconColor(tester, 2), selected_color);
      expect(_tabIconColor(tester, 0), unselected_color);

      await tester.tap(find.byKey(const ValueKey('main-tab-0')));
      await tester.pumpAndSettle();
      expect(tester.getRect(indicator), initial_rect);
      expect(tester.getRect(bar), bar_rect);
      for (var index = 0; index < 3; index++) {
        expect(
          tester.getRect(find.byKey(ValueKey('main-tab-$index'))),
          tab_rects[index],
        );
      }
      expect(tester.takeException(), isNull);
    });
  }

  for (final scenario in [
    (
      size: const Size(375, 667),
      scale: 1.0,
      dark: false,
      contrast: false,
      reduced: false,
      safe: const EdgeInsets.only(top: 47, bottom: 34),
    ),
    (
      size: const Size(844, 390),
      scale: 1.0,
      dark: false,
      contrast: false,
      reduced: false,
      safe: const EdgeInsets.only(bottom: 21),
    ),
    (
      size: const Size(768, 1024),
      scale: 2.0,
      dark: true,
      contrast: false,
      reduced: false,
      safe: const EdgeInsets.only(top: 24, bottom: 20),
    ),
    (
      size: const Size(768, 1240),
      scale: 3.2,
      dark: false,
      contrast: true,
      reduced: true,
      safe: const EdgeInsets.only(top: 47, bottom: 34),
    ),
  ]) {
    testWidgets('친구 뒤로가기 전환은 하단 탭 뒤까지 전체 화면을 사용한다: ${scenario.size}', (
      tester,
    ) async {
      final screen_size = scenario.size;
      await _pumpTabs(
        tester,
        screen_size: screen_size,
        with_friends: true,
        safe_padding: scenario.safe,
        text_scale: scenario.scale,
        dark_mode: scenario.dark,
        high_contrast: scenario.contrast,
        reduce_motion: scenario.reduced,
      );
      final bar = find.byKey(const ValueKey('main-glass-tab-bar'));
      final bar_rect = tester.getRect(bar);
      final main_body = tester.getRect(
        find.byKey(const ValueKey('main-calendar-layout')),
      );
      expect(main_body.bottom, closeTo(bar_rect.top, 0.01));
      expect(screen_size.height - bar_rect.bottom, scenario.safe.bottom);
      await _captureTabFrame(
        tester,
        'calendar-${screen_size.width.toInt()}-${screen_size.height.toInt()}',
      );
      await tester.tap(find.byKey(const ValueKey('main-tab-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('friend@example.com'));
      await tester.pumpAndSettle();
      final page = find.byType(FriendCalendarPage);
      final navigator = find
          .ancestor(of: page, matching: find.byType(Navigator))
          .first;
      expect(tester.getRect(navigator).bottom, screen_size.height);
      expect(tester.getRect(page).bottom, screen_size.height);
      expect(
        tester
            .getRect(find.byKey(const ValueKey('friend-calendar-layout')))
            .bottom,
        closeTo(bar_rect.top, 0.01),
      );
      await _captureTabFrame(
        tester,
        'friend-${screen_size.width.toInt()}-${screen_size.height.toInt()}',
      );
      final gesture_origin = Offset(1, screen_size.height * 0.7);
      final drag_distance = screen_size.width * 0.4;
      final gesture = await tester.startGesture(gesture_origin);
      await gesture.moveBy(const Offset(20, 0));
      await tester.pump();
      await gesture.moveBy(Offset(drag_distance - 20, 0));
      await tester.pump();
      expect(tester.getTopLeft(page).dx, greaterThan(0));
      expect(tester.getRect(page).bottom, screen_size.height);
      expect(tester.getRect(bar), bar_rect);
      await _captureTabFrame(
        tester,
        'swipe-${screen_size.width.toInt()}-${screen_size.height.toInt()}',
      );
      await _expectContinuousTabBackground(
        tester,
        bar_rect,
        tester.getRect(page),
      );
      await gesture.moveBy(Offset(-drag_distance, 0));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(find.byType(FriendCalendarPage), findsOneWidget);
      await tester.dragFrom(
        gesture_origin,
        Offset(screen_size.width * 0.95, 0),
      );
      await tester.pumpAndSettle();
      expect(find.byType(FriendCalendarPage), findsNothing);
      expect(find.byType(FriendListPage), findsOneWidget);
      expect(tester.getRect(bar), bar_rect);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('동작 줄이기에서는 하단 선택 배경과 아이콘 색상이 즉시 확정된다', (tester) async {
    await _pumpTabs(tester, reduce_motion: true);
    final indicator = find.byKey(const ValueKey('main-tab-indicator'));
    final selected_color = _tabIconColor(tester, 0);
    for (final index in [2, 1, 0]) {
      final tab = find.byKey(ValueKey('main-tab-$index'));
      await tester.tap(tab);
      await tester.pump();
      expect(
        tester.getCenter(indicator).dx,
        closeTo(tester.getCenter(tab).dx, 0.01),
      );
      expect(_tabIconColor(tester, index), selected_color);
      await tester.pumpAndSettle();
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('탭 복귀는 달을 보존하고 캘린더 재선택은 오늘로 이동한다', (tester) async {
    final fixture = await _pumpTabs(tester);
    final calendar = find.byKey(const ValueKey('main-calendar'));
    final today = DateTime.now();
    final target = DateTime(today.year, today.month - 1, 12);
    tester.widget<TableCalendar>(calendar).onDaySelected!(target, target);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('main-tab-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('group-room-footer-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('main-tab-2')));
    await tester.pumpAndSettle();
    expect(fixture.notifications.load_count, 1);
    await tester.tap(find.byKey(const ValueKey('main-tab-1')));
    await tester.pumpAndSettle();
    expect(
      find.text(AppConstants.group_api_enabled ? '초대 그룹' : '우리 병동'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('main-tab-0')));
    await tester.pumpAndSettle();
    expect(
      isSameDay(tester.widget<TableCalendar>(calendar).focusedDay, target),
      isTrue,
    );
    expect(
      tester.widget<TableCalendar>(calendar).selectedDayPredicate!(target),
      isTrue,
    );
    final page_state = tester.state(find.byType(CalendarPage));
    await tester.tap(find.byKey(const ValueKey('main-tab-0')));
    await tester.pumpAndSettle();
    expect(
      isSameDay(tester.widget<TableCalendar>(calendar).focusedDay, today),
      isTrue,
    );
    expect(find.byKey(const ValueKey('calendar-schedule-card')), findsNothing);
    expect(tester.state(find.byType(CalendarPage)), same(page_state));
    await tester.tap(find.byKey(const ValueKey('calendar-today-button')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('calendar-schedule-card')),
      findsOneWidget,
    );
    expect(
      isSameDay(tester.widget<TableCalendar>(calendar).focusedDay, today),
      isTrue,
    );
    expect(fixture.root_key.currentState!.canPop(), isFalse);
    expect(tester.takeException(), isNull);
  });

  for (final size in [const Size(320, 568), const Size(390, 844)]) {
    testWidgets('캘린더 연속 재선택은 오늘 위치를 드러내고 페이지를 중복 생성하지 않는다 $size', (
      tester,
    ) async {
      await _pumpTabs(
        tester,
        screen_size: size,
        reduce_motion: size.width == 320,
      );
      final calendar = find.byKey(const ValueKey('main-calendar'));
      final today = DateTime.now();
      final other_day = DateTime(today.year, today.month - 2, 15);
      tester.widget<TableCalendar>(calendar).onDaySelected!(
        other_day,
        other_day,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('main-tab-0')));
      await tester.pumpAndSettle();
      final today_cell = find.byKey(
        ValueKey('CellContent-${today.year}-${today.month}-${today.day}'),
      );
      expect(today_cell.hitTestable(), findsOneWidget);
      final scrollable = Scrollable.maybeOf(
        tester.element(today_cell),
        axis: Axis.vertical,
      )!;
      scrollable.position.jumpTo(0);
      await tester.pumpAndSettle();
      for (var index = 0; index < 3; index++) {
        await tester.tap(find.byKey(const ValueKey('main-tab-0')));
      }
      await tester.pumpAndSettle();
      expect(
        isSameDay(tester.widget<TableCalendar>(calendar).focusedDay, today),
        isTrue,
      );
      expect(today_cell.hitTestable(), findsOneWidget);
      expect(find.byType(CalendarPage), findsOneWidget);
      expect(
        find.byKey(const ValueKey('calendar-schedule-card')),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('근무 입력 중 캘린더 재선택은 입력 모드를 유지하고 오늘로 이동한다', (tester) async {
    await _pumpTabs(tester);
    final calendar = find.byKey(const ValueKey('main-calendar'));
    final today = DateTime.now();
    final other_day = DateTime(today.year, today.month - 1, 12);
    tester.widget<TableCalendar>(calendar).onDaySelected!(other_day, other_day);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(CupertinoIcons.add));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('shift-add-card')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('main-tab-0')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('shift-add-card')), findsOneWidget);
    expect(
      isSameDay(tester.widget<TableCalendar>(calendar).focusedDay, today),
      isTrue,
    );
    expect(
      tester.widget<TableCalendar>(calendar).selectedDayPredicate!(today),
      isTrue,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('이미 보류된 푸시는 알림 탭을 열고 루트 페이지를 중복 생성하지 않는다', (tester) async {
    final fixture = await _pumpTabs(tester, pending: true);
    expect(find.text('알림이 없습니다'), findsOneWidget);
    expect(fixture.notifications.load_count, 1);
    expect(
      fixture.container.read(pendingPushNotificationNavigationProvider),
      isFalse,
    );
    expect(fixture.root_key.currentState!.canPop(), isFalse);
  });

  testWidgets('친구 추가의 받은 요청 확인은 시트를 닫고 기존 알림 탭으로 이동한다', (tester) async {
    final fixture = await _pumpTabs(tester, with_friends: true);
    await tester.tap(find.byKey(const ValueKey('main-tab-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('add-friend-button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('add-friend-search-input')),
      'requester@example.com',
    );
    await tester.tap(find.byKey(const ValueKey('add-friend-search-button')));
    await tester.pumpAndSettle();
    final action = find.byKey(
      const ValueKey('add-friend-received-request-button'),
    );
    await tester.ensureVisible(action);
    await tester.tap(action);
    await tester.pumpAndSettle();
    expect(find.byType(AddFriendModal), findsNothing);
    expect(find.byType(NotificationPage), findsOneWidget);
    expect(fixture.notifications.load_count, 1);
    expect(fixture.root_key.currentState!.canPop(), isFalse);
    final selected = tester.widget<Semantics>(
      find
          .ancestor(
            of: find.byKey(const ValueKey('main-tab-2')),
            matching: find.byType(Semantics),
          )
          .first,
    );
    expect(selected.properties.selected, isTrue);
    await tester.tap(find.byKey(const ValueKey('main-tab-1')));
    await tester.pumpAndSettle();
    expect(find.byType(FriendListPage), findsOneWidget);
    expect(fixture.root_key.currentState!.canPop(), isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('폼이 열려 있으면 푸시 이동을 보류하고 닫힌 뒤 알림 탭을 연다', (tester) async {
    final fixture = await _pumpTabs(tester);
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    fixture.root_key.currentState!.push(
      CupertinoPageRoute<void>(
        builder: (_) => CupertinoPageScaffold(
          navigationBar: const CupertinoNavigationBar(middle: Text('편집')),
          child: Center(child: CupertinoTextField(controller: controller)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(CupertinoTextField), '보존할 입력');
    fixture.container
            .read(pendingPushNotificationNavigationProvider.notifier)
            .state =
        true;
    await tester.pumpAndSettle();
    expect(controller.text, '보존할 입력');
    expect(fixture.notifications.load_count, 0);
    expect(
      fixture.container.read(pendingPushNotificationNavigationProvider),
      isTrue,
    );
    fixture.root_key.currentState!.pop();
    await tester.pumpAndSettle();
    expect(find.text('알림이 없습니다'), findsOneWidget);
    expect(fixture.notifications.load_count, 1);
    expect(
      fixture.container.read(pendingPushNotificationNavigationProvider),
      isFalse,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('탭 내부 상세 화면은 뒤로가기로 같은 그룹 목록에 복귀한다', (tester) async {
    final fixture = await _pumpTabs(tester);
    await tester.tap(find.byKey(const ValueKey('main-tab-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('group-room-footer-button')));
    await tester.pumpAndSettle();
    final group_card = find.byKey(
      ValueKey(
        AppConstants.group_api_enabled
            ? 'group-room-card-group-1'
            : 'group-room-preview-card',
      ),
    );
    await tester.tap(group_card);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('main-tab-1')), findsOneWidget);
    expect(fixture.root_key.currentState!.canPop(), isFalse);
    await tester.tap(find.byType(CupertinoNavigationBarBackButton));
    await tester.pumpAndSettle();
    expect(group_card, findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  for (final size in [const Size(375, 667), const Size(768, 1024)]) {
    testWidgets('하단 재선택은 친구 상세에서 홈으로 복귀하고 목록끼리 전환한다: $size', (tester) async {
      final fixture = await _pumpTabs(
        tester,
        with_friends: true,
        screen_size: size,
        reduce_motion: size.width == 768,
        dark_mode: size.width == 768,
      );
      await tester.tap(find.byKey(const ValueKey('main-tab-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('friend@example.com'));
      await tester.pumpAndSettle();
      final calendar = find.byKey(const ValueKey('friend-calendar'));
      final target = DateTime(2026, 10, 12);
      tester.widget<TableCalendar>(calendar).onDaySelected!(target, target);
      await tester.pumpAndSettle();
      final calendar_state = tester.state(find.byType(FriendCalendarPage));
      await tester.tap(find.byKey(const ValueKey('main-tab-0')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('main-tab-1')));
      await tester.pumpAndSettle();
      expect(
        tester.state(find.byType(FriendCalendarPage)),
        same(calendar_state),
      );
      expect(
        tester.widget<TableCalendar>(calendar).selectedDayPredicate!(target),
        isTrue,
      );
      await tester.tap(find.byIcon(CupertinoIcons.gear));
      await tester.pumpAndSettle();
      expect(find.text('친구 정보'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('main-tab-1')));
      await tester.pumpAndSettle();
      expect(find.byType(FriendCalendarPage), findsNothing);
      expect(find.byType(FriendListPage), findsOneWidget);
      expect(
        tester
            .widget<PageView>(
              find.byKey(const ValueKey('friend-group-page-view')),
            )
            .controller!
            .page,
        0,
      );
      await tester.tap(find.byKey(const ValueKey('main-tab-1')));
      await tester.pumpAndSettle();
      expect(find.text('그룹 방'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('main-tab-1')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('add-friend-button')), findsOneWidget);
      expect(fixture.root_key.currentState!.canPop(), isFalse);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('하단 재선택은 가로 화면·동작 줄이기에서도 친구와 그룹을 즉시 전환한다', (tester) async {
    await _pumpTabs(
      tester,
      with_friends: true,
      screen_size: const Size(844, 390),
      reduce_motion: true,
      dark_mode: true,
    );
    await tester.tap(find.byKey(const ValueKey('main-tab-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('main-tab-1')));
    await tester.pump();
    expect(
      tester
          .widget<PageView>(
            find.byKey(const ValueKey('friend-group-page-view')),
          )
          .controller!
          .page,
      1,
    );
    await tester.tap(find.byKey(const ValueKey('main-tab-1')));
    await tester.pump();
    expect(
      tester
          .widget<PageView>(
            find.byKey(const ValueKey('friend-group-page-view')),
          )
          .controller!
          .page,
      0,
    );
    expect(tester.takeException(), isNull);
  });

  for (final visited in [false, true]) {
    testWidgets('알림 친구 목록 경로는 기존 상세·그룹 선택을 정리한다: visited=$visited', (
      tester,
    ) async {
      final fixture = await _pumpTabs(
        tester,
        with_friends: true,
        initial_notifications: [_notification()],
      );
      if (visited) {
        await tester.tap(find.byKey(const ValueKey('main-tab-1')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('friend@example.com'));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.byKey(const ValueKey('main-tab-2')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('친구 목록 보기'));
      await tester.pumpAndSettle();
      _expectFriendTabSelected(tester);
      expect(find.byType(FriendListPage), findsOneWidget);
      expect(find.byType(FriendCalendarPage), findsNothing);
      expect(find.byType(CupertinoNavigationBarBackButton), findsNothing);
      // 목록에서 그룹을 선택한 뒤 같은 바로가기를 눌러도 친구 목록이 목적지다.
      await tester.tap(find.byKey(const ValueKey('main-tab-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('main-tab-2')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('친구 목록 보기'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('add-friend-button')), findsOneWidget);
      expect(fixture.root_key.currentState!.canPop(), isFalse);
      expect(tester.takeException(), isNull);
    });
  }

  for (final group in [false, true]) {
    for (final action in [
      NotificationActionType.accept,
      NotificationActionType.navigate,
    ]) {
      if (!group && action == NotificationActionType.navigate) continue;
      if (group &&
          action == NotificationActionType.accept &&
          !AppConstants.group_api_enabled) {
        continue;
      }
      testWidgets(
        '알림 수락·바로가기 경로는 친구 탭 목록 아래에 상세를 연결한다: group=$group action=$action',
        (tester) async {
          final fixture = await _pumpTabs(
            tester,
            with_friends: true,
            initial_notifications: [
              _notification(group: group, action: action),
            ],
          );
          // 친구 수락은 첫 방문, 그룹 이동은 기존 친구 상세가 있는 탭을 사용한다.
          if (group) {
            await tester.tap(find.byKey(const ValueKey('main-tab-1')));
            await tester.pumpAndSettle();
            await tester.tap(find.text('friend@example.com'));
            await tester.pumpAndSettle();
          }
          await tester.tap(find.byKey(const ValueKey('main-tab-2')));
          await tester.pumpAndSettle();
          await tester.tap(
            find.text(
              action == NotificationActionType.accept ? '수락' : '친구 목록 보기',
            ),
          );
          await tester.pumpAndSettle();
          _expectFriendTabSelected(tester);
          expect(
            group
                ? find.byType(GroupCalendarPage)
                : find.byType(FriendCalendarPage),
            findsOneWidget,
          );
          expect(fixture.root_key.currentState!.canPop(), isFalse);
          await tester.tap(
            group && action == NotificationActionType.accept
                ? find.byKey(const ValueKey('main-tab-1'))
                : find.byType(CupertinoNavigationBarBackButton),
          );
          await tester.pumpAndSettle();
          expect(find.byType(FriendListPage), findsOneWidget);
          expect(find.byType(CupertinoNavigationBarBackButton), findsNothing);
          expect(
            tester
                .widget<PageView>(
                  find.byKey(const ValueKey('friend-group-page-view')),
                )
                .controller!
                .page,
            group ? 1 : 0,
          );
          await tester.tap(find.byKey(const ValueKey('main-tab-2')));
          await tester.pumpAndSettle();
          expect(find.byType(NotificationPage), findsOneWidget);
          expect(find.byType(CupertinoNavigationBarBackButton), findsNothing);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets('알림 수락 실패·친구 누락·거절은 목적지로 이동하지 않는다', (tester) async {
    final fixture = await _pumpTabs(
      tester,
      initial_notifications: [
        _notification(action: NotificationActionType.accept),
      ],
    );
    fixture.notifications.response = Completer<bool>();
    await tester.tap(find.byKey(const ValueKey('main-tab-2')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('수락'));
    await tester.pump();
    fixture.notifications.response!.complete(false);
    await tester.pumpAndSettle();
    expect(find.text('오류'), findsOneWidget);
    await tester.tap(find.text('확인'));
    await tester.pumpAndSettle();
    fixture.notifications.response = null;
    await tester.tap(find.text('수락'));
    await tester.pumpAndSettle();
    expect(find.text('친구 정보를 불러오지 못했습니다.'), findsOneWidget);
    expect(find.byType(FriendCalendarPage), findsNothing);
    expect(find.byType(NotificationPage), findsOneWidget);
    await tester.tap(find.text('확인'));
    await tester.pumpAndSettle();
    final item = fixture.notifications;
    // 거절은 성공하더라도 기존 알림 탭에 머문다.
    item.setNotification(_notification(action: NotificationActionType.reject));
    await tester.pumpAndSettle();
    await tester.tap(find.text('거절'));
    await tester.pumpAndSettle();
    expect(find.byType(NotificationPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('회원가입 나가기는 공통 로그아웃으로 세션과 입력을 폐기한다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(375, 812));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    FlutterSecureStorage.setMockInitialValues({
      'access_token': 'test-access',
      'refresh_token': 'test-refresh',
      'expires_at': DateTime(2030).toIso8601String(),
    });
    final tokens = TokenService();
    final repository = _SignupConflictRepository()
      ..logged_in = true
      ..logout_token_service = tokens;
    repository.user = repository.user.copyWith(requires_profile_setup: true);
    final phone_repository = FakePhoneRepository()
      ..pending_challenge = Completer<PhoneChallenge>();
    final firebase = FakeFirebasePhoneService();
    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(repository),
        tokenServiceProvider.overrideWithValue(tokens),
        ...phoneAuthOverrides(repository: phone_repository, firebase: firebase),
        pushPreferencesEnabledProvider.overrideWithValue(false),
        shiftTypesProvider.overrideWith((ref) async => []),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: CupertinoApp(
          navigatorKey: app_main.rootNavigatorKey,
          theme: AppTheme.lightTheme,
          home: const app_main.AuthWrapper(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ProfileSetupPage), findsOneWidget);
    final name = find.descendant(
      of: find.byKey(const Key('profile_name_field')),
      matching: find.byType(CupertinoTextField),
    );
    await tester.enterText(name, '저장하지 않은 이름');
    final cancel = find.byKey(const Key('profile_setup_cancel_button'));
    await tester.tap(cancel);
    await tester.pumpAndSettle();
    expect(find.text('회원가입을 중단할까요?'), findsOneWidget);
    await tester.tap(find.text('계속 가입하기'));
    await tester.pumpAndSettle();
    expect(repository.logout_count, 0);
    expect(
      tester.widget<CupertinoTextField>(name).controller!.text,
      '저장하지 않은 이름',
    );
    final send = find.byKey(const Key('phone_send_button'));
    await tester.ensureVisible(send);
    await tester.tap(send);
    await tester.pump();
    expect(phone_repository.create_count, 1);
    await tester.tap(cancel);
    // A pending checking spinner intentionally does not settle until the dialog is confirmed.
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.widgetWithText(CupertinoDialogAction, '나가기'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.byType(ProfileSetupPage), findsNothing);
    expect(repository.logged_in, isFalse);
    expect(repository.logout_count, 1);
    expect(repository.profile_reads, 1);
    expect(repository.signup_requests, 0);
    expect(await tokens.getAccessToken(), isNull);
    expect(await tokens.getRefreshToken(), isNull);
    expect(await tokens.getExpiresAt(), isNull);
    phone_repository.pending_challenge!.complete(
      PhoneChallenge(
        challenge_id: 'late',
        phone: '01012345678',
        phone_e164: '+821012345678',
        purpose: PhoneVerificationPurpose.signup,
        server_now: DateTime.utc(2000),
        expires_at: DateTime.utc(2000, 1, 1, 0, 10),
      ),
    );
    await tester.pumpAndSettle();
    expect(firebase.request_count, 0);
    expect(phone_repository.create_count, 1);
    expect(tester.takeException(), isNull);
    await container.read(authProvider.notifier).loginWithGoogle();
    await tester.pumpAndSettle();
    expect(find.byType(ProfileSetupPage), findsOneWidget);
    expect(
      tester.widget<CupertinoTextField>(name).controller!.text,
      repository.user.name,
    );
  });

  testWidgets('가입 중단 실패 후에는 입력에 표시된 번호로만 인증을 요청한다', (tester) async {
    final tokens = _FailingClearTokenService();
    final repository = _SignupConflictRepository()
      ..logged_in = true
      ..logout_token_service = tokens;
    repository.user = repository.user.copyWith(requires_profile_setup: true);
    final phone_repository = FakePhoneRepository();
    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(repository),
        tokenServiceProvider.overrideWithValue(tokens),
        ...phoneAuthOverrides(repository: phone_repository),
        pushPreferencesEnabledProvider.overrideWithValue(false),
      ],
    );
    var disposed = false;
    addTearDown(() {
      if (!disposed) container.dispose();
    });
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: CupertinoApp(
          navigatorKey: app_main.rootNavigatorKey,
          theme: AppTheme.lightTheme,
          home: const app_main.AuthWrapper(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final phone = find.descendant(
      of: find.byKey(const Key('profile_phone_field')),
      matching: find.byType(CupertinoTextField),
    );
    await tester.enterText(phone, '01099998888');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile_setup_cancel_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CupertinoDialogAction, '나가기'));
    await tester.pumpAndSettle();
    expect(find.text('회원가입을 중단하지 못했어요'), findsOneWidget);
    await tester.tap(find.widgetWithText(CupertinoDialogAction, '확인'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<CupertinoTextField>(phone).controller!.text,
      '010-9999-8888',
    );
    final send = find.byKey(const Key('phone_send_button'));
    await tester.ensureVisible(send);
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(phone_repository.last_phone, '01099998888');
    expect(phone_repository.create_count, 1);
    await tester.pumpWidget(const SizedBox.shrink());
    container.dispose();
    disposed = true;
  });

  testWidgets('다른 기기에서 완료한 가입은 안내 확인 후 메인 캘린더를 연다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(375, 812));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    // ignore: constant_identifier_names
    const timezone_channel = MethodChannel('flutter_timezone');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      timezone_channel,
      (_) async => 'Asia/Seoul',
    );
    addTearDown(
      () => messenger.setMockMethodCallHandler(timezone_channel, null),
    );
    final repository = _SignupConflictRepository()..logged_in = true;
    repository.user = repository.user.copyWith(requires_profile_setup: true);
    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(repository),
        ...phoneAuthOverrides(),
        pushPreferencesEnabledProvider.overrideWithValue(false),
        calendarServiceProvider.overrideWithValue(_CalendarService()),
        shiftTypesProvider.overrideWith((ref) async => []),
        notificationProvider.overrideWith((ref) => _NotificationNotifier()),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: CupertinoApp(
          navigatorKey: app_main.rootNavigatorKey,
          theme: AppTheme.lightTheme,
          home: const app_main.AuthWrapper(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ProfileSetupPage), findsOneWidget);

    final send = find.byKey(const Key('phone_send_button'));
    await tester.ensureVisible(send);
    await tester.pumpAndSettle();
    await tester.tap(send);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('phone_code_field')), '000123');
    final verify = find.byKey(const Key('phone_verify_button'));
    await tester.ensureVisible(verify);
    await tester.pumpAndSettle();
    await tester.tap(verify);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('phone_verification_success')), findsOneWidget);

    // 첫 기기의 가입 완료가 서버에 반영됐지만 두 번째 기기는 가입 폼을 보고 있다.
    repository.user = repository.user.copyWith(
      name: '첫 기기에서 저장한 이름',
      requires_profile_setup: false,
    );
    await tester.tap(find.byKey(const Key('profile_setup_submit_button')));
    await tester.pump();
    // 가입 화면의 저장 스피너는 안내를 닫기 전까지 동작한다.
    await tester.pump(const Duration(milliseconds: 300));
    expect(repository.signup_requests, 1);
    expect(repository.profile_reads, 2);
    expect(find.text('이미 가입이 완료됐어요'), findsOneWidget);
    expect(find.byType(MainTabPage), findsNothing);
    expect(container.read(authProvider).requires_profile_setup, isTrue);

    await tester.tap(find.text('확인'));
    await tester.pumpAndSettle();
    expect(find.byType(ProfileSetupPage), findsNothing);
    expect(find.byType(MainTabPage), findsOneWidget);
    expect(container.read(authProvider).user, repository.user);
    expect(app_main.rootNavigatorKey.currentState!.canPop(), isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('푸시 없이 받은 문의 답변은 앱 복귀 배지와 알림 목록에 표시된다', (tester) async {
    const title = '문의에 답변이 등록됐어요';
    const body = '문의 게시판의 ‘내 문의’에서 확인해 주세요.';
    var unread_count = 0;
    var unread_requests = 0;
    Completer<void>? delay_unread;
    final dio = Dio();
    addTearDown(dio.close);
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final Map<String, Object?> data;
          switch (options.path) {
            case ApiConstants.push_preferences:
              data = {'push_enabled': false, 'updated_at': null};
            case ApiConstants.notifications_unread_count:
              unread_requests++;
              data = {'unread_count': unread_count};
              await delay_unread?.future;
            case ApiConstants.notifications:
              unread_count = 0;
              data = {
                'notifications': [
                  {
                    'notification_id': 'support-reply-1',
                    'notification_type': 'SUPPORT_REPLY',
                    'title': title,
                    'body': body,
                    'payload': <String, Object?>{},
                    'actions': [],
                    'is_read': true,
                    'read_at': '2026-12-20T03:12:00Z',
                    'created_at': '2026-12-20T03:00:00Z',
                  },
                ],
                'pagination': {
                  'page': 1,
                  'limit': 20,
                  'total': 1,
                  'total_pages': 1,
                },
              };
            default:
              fail('예상하지 못한 요청 ${options.path}');
          }
          handler.resolve(
            Response(
              requestOptions: options,
              statusCode: 200,
              data: {'success': true, 'data': data},
            ),
          );
        },
      ),
    );
    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(_AuthRepository()),
        calendarServiceProvider.overrideWithValue(_CalendarService()),
        friendServiceProvider.overrideWithValue(_FriendService()),
        groupRepositoryProvider.overrideWithValue(_GroupRepository()),
        shiftTypesProvider.overrideWith((ref) async => []),
        notificationServiceProvider.overrideWithValue(NotificationService(dio)),
        pushFirebaseEnabledProvider.overrideWithValue(false),
        pushPreferencesEnabledProvider.overrideWithValue(true),
        pushPreferenceRemoteDataSourceProvider.overrideWithValue(
          PushPreferenceRemoteDataSource(dio),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const CupertinoApp(home: app_main.AuthWrapper()),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      container.read(pushPreferenceControllerProvider).preference?.push_enabled,
      isFalse,
    );
    expect(unread_requests, 1);
    final tab = find.byKey(const ValueKey('main-tab-2'));
    final badge = find.descendant(of: tab, matching: find.text('1'));
    expect(badge, findsNothing);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    unread_count = 1;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(unread_requests, 2);
    expect(badge, findsOneWidget);

    delay_unread = Completer<void>();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(unread_requests, 3);
    await tester.tap(tab);
    await tester.pumpAndSettle();
    expect(find.text(title), findsOneWidget);
    expect(find.text(body), findsOneWidget);
    expect(
      container.read(notificationProvider).notifications.single.hasActions,
      isFalse,
    );
    expect(badge, findsNothing);
    delay_unread.complete();
    await tester.pumpAndSettle();
    expect(badge, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('로그인·가입·로그아웃과 resume에서 탭 컨테이너 및 계정 푸시 설정을 유지한다', (tester) async {
    final repository = _LoginRepository();
    final push_coordinator = _TrackingPushCoordinator();
    final dio = Dio();
    final preference_owners = <String>[];
    addTearDown(dio.close);
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final scope =
              options.extra[AccountRequestScope.extra_key]
                  as AccountRequestScope;
          preference_owners.add(scope.user_id);
          handler.resolve(
            Response(
              requestOptions: options,
              statusCode: 200,
              data: {
                'success': true,
                'data': {
                  'push_enabled': scope.user_id == 'first',
                  'updated_at': null,
                },
              },
            ),
          );
        },
      ),
    );
    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(repository),
        pushCoordinatorProvider.overrideWithValue(push_coordinator),
        pushPreferencesEnabledProvider.overrideWithValue(true),
        pushPreferenceRemoteDataSourceProvider.overrideWithValue(
          PushPreferenceRemoteDataSource(dio),
        ),
        calendarServiceProvider.overrideWithValue(_CalendarService()),
        friendServiceProvider.overrideWithValue(_FriendService()),
        groupRepositoryProvider.overrideWithValue(_GroupRepository()),
        shiftTypesProvider.overrideWith((ref) async => []),
        friendListProvider.overrideWith((ref) => _FriendNotifier()),
        notificationProvider.overrideWith((ref) => _NotificationNotifier()),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: CupertinoApp(
          navigatorKey: app_main.rootNavigatorKey,
          navigatorObservers: [rootNavigationObserver],
          theme: AppTheme.lightTheme,
          home: const app_main.AuthWrapper(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
    await tester.tap(find.byKey(const Key('google_login_button')));
    await tester.pumpAndSettle();
    expect(find.byType(MainTabPage), findsOneWidget);
    expect(find.byType(app_main.AuthWrapper), findsOneWidget);
    expect(preference_owners, ['first']);
    expect(push_coordinator.started_owners, ['first']);
    expect(push_coordinator.permission_sync_requests, 1);
    expect(
      container.read(pushPreferenceControllerProvider).preference?.push_enabled,
      isTrue,
    );
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(preference_owners, ['first', 'first']);
    expect(push_coordinator.permission_sync_requests, 1);
    expect(app_main.rootNavigatorKey.currentState!.canPop(), isFalse);
    app_main.rootNavigatorKey.currentState!.push(
      CupertinoPageRoute<void>(
        builder: (_) => const CupertinoPageScaffold(child: Text('열린 설정')),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      await container
          .read(appearanceProvider.notifier)
          .setAppearance(AppAppearance.dark),
      isTrue,
    );
    await container.read(authProvider.notifier).logout();
    await tester.pumpAndSettle();
    expect(container.read(appearanceProvider), AppAppearance.dark);
    expect(await AppAppearanceStore().load(), AppAppearance.dark);
    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.byType(MainTabPage), findsNothing);
    expect(find.text('열린 설정'), findsNothing);
    expect(container.read(pushPreferenceControllerProvider).preference, isNull);
    repository.user = repository.user.copyWith(
      id: 'second',
      requires_profile_setup: true,
    );
    await tester.tap(find.byKey(const Key('google_login_button')));
    await tester.pumpAndSettle();
    expect(find.byType(ProfileSetupPage), findsOneWidget);
    expect(find.byType(MainTabPage), findsNothing);
    expect(preference_owners, ['first', 'first']);
    expect(push_coordinator.started_owners, ['first']);
    repository.user = repository.user.copyWith(requires_profile_setup: false);
    await container.read(authProvider.notifier).checkAuthStatus();
    await tester.pumpAndSettle();
    expect(find.byType(MainTabPage), findsOneWidget);
    expect(find.byType(ProfileSetupPage), findsNothing);
    expect(preference_owners, ['first', 'first', 'second']);
    expect(push_coordinator.started_owners, ['first', 'second']);
    expect(push_coordinator.permission_sync_requests, 1);
    expect(
      container.read(pushPreferenceControllerProvider).preference?.push_enabled,
      isFalse,
    );
    expect(app_main.rootNavigatorKey.currentState!.canPop(), isFalse);
    expect(tester.takeException(), isNull);
  });
}

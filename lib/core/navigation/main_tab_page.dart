// ignore_for_file: non_constant_identifier_names

import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Scaffold;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../constants/app_constants.dart';
import '../network/account_request_scope.dart';
import '../push/push_providers.dart';
import '../theme/app_theme.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../features/app_update/application/app_update_controller.dart';
import '../../features/calendar/presentation/pages/calendar_page.dart';
import '../../features/friend/presentation/pages/friend_calendar_page.dart';
import '../../features/friend/presentation/pages/friend_list_page.dart';
import '../../features/friend/presentation/pages/notification_page.dart';
import '../../features/friend/presentation/providers/friend_provider.dart';
import '../../features/friend/presentation/providers/notification_provider.dart';
import '../../features/group/application/group_providers.dart';
import '../../features/group/presentation/pages/group_calendar_page.dart';
import '../../features/group/presentation/pages/received_group_invitations_page.dart';
import '../../features/invitation/application/invitation_inbox.dart';
import '../../features/invitation/application/invitation_review_controller.dart';
import '../../features/invitation/domain/invitation.dart';
import '../../features/invitation/presentation/invitation_overlay.dart';
import '../../features/invitation/presentation/invitation_review_page.dart';
import 'app_navigation.dart';

/// 인증 후 세 영역의 UI state와 각각의 탐색 이력을 보존한다.
class MainTabPage extends ConsumerStatefulWidget {
  const MainTabPage({super.key});

  @override
  ConsumerState<MainTabPage> createState() => _MainTabPageState();
}

class _MainTabPageState extends ConsumerState<MainTabPage>
    with WidgetsBindingObserver {
  final _navigator_keys = List.generate(3, (_) => GlobalKey<NavigatorState>());
  final _friend_list_key = GlobalKey<FriendListPageState>();
  final _calendar_page_key = GlobalKey<CalendarPageState>();
  final _visited_tabs = <int>{0};
  int _selected_tab = 0;
  bool _pending_check_scheduled = false;
  int _friend_navigation_revision = 0;
  InvitationOverlayState? _invitation_overlay;
  Route<InvitationDetails>? _invitation_route;
  AccountRequestScope? _invitation_scope;
  InvitationDetails? _invitation_destination;

  @override
  void initState() {
    super.initState();
    rootNavigationObserver.addListener(_schedulePendingNavigation);
    if (ref.read(invitationRepositoryProvider) != null) {
      WidgetsBinding.instance.addObserver(this);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _invitation_overlay = InvitationOverlay.maybeOf(context);
    _schedulePendingNavigation();
  }

  @override
  void dispose() {
    rootNavigationObserver.removeListener(_schedulePendingNavigation);
    WidgetsBinding.instance.removeObserver(this);
    _invitation_scope?.cancel();
    final route = _invitation_route;
    if (route != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (route.isActive) route.navigator?.removeRoute(route);
      });
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _schedulePendingNavigation();
  }

  void _schedulePendingNavigation() {
    if (!mounted || _pending_check_scheduled) return;
    _pending_check_scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _pending_check_scheduled = false;
      if (!mounted) return;
      final auth_state = ref.read(authProvider);
      if (auth_state.status != AuthStatus.authenticated ||
          auth_state.requires_profile_setup) {
        return;
      }
      // App destinations still wait until existing root screens have closed.
      if (_invitation_route == null &&
          ModalRoute.of(context)?.isCurrent == true) {
        final destination = _invitation_destination;
        if (destination != null) {
          _invitation_destination = null;
          _navigateFromInvitation(destination);
          _schedulePendingNavigation();
          return;
        }
        if (ref.read(pendingPushNotificationNavigationProvider)) {
          ref.read(pendingPushNotificationNavigationProvider.notifier).state =
              false;
          _selectTab(2);
          _navigator_keys[2].currentState?.popUntil((route) => route.isFirst);
          return;
        }
      }
      final user_id = auth_state.user?.id;
      if (user_id != null && ref.read(invitationRepositoryProvider) != null) {
        unawaited(_openPendingInvitation(user_id));
      }
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  Future<void> _openPendingInvitation(String user_id) async {
    final overlay = _invitation_overlay;
    final update = ref.read(appUpdateControllerProvider);
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (!update.initialized ||
        update.update_required ||
        update.checking ||
        lifecycle != null && lifecycle != AppLifecycleState.resumed ||
        _invitation_route != null ||
        overlay == null ||
        !overlay.canShow) {
      return;
    }
    final inbox = ref.read(invitationInboxProvider.notifier);
    final invitation = inbox.claim(user_id);
    if (invitation == null) return;

    final scope = AccountRequestScope(user_id);
    final review = InvitationReview(token: invitation.token, scope: scope);
    final route = CupertinoDialogRoute<InvitationDetails>(
      context: context,
      builder: (_) => InvitationReviewPage(
        review: review,
        onResolved: () => unawaited(inbox.clearStored(invitation)),
      ),
    );
    _invitation_route = route;
    _invitation_scope = scope;
    InvitationDetails? destination;
    try {
      destination = await overlay.show(route);
    } finally {
      scope.cancel();
      await inbox.discard(invitation);
      _invitation_route = null;
      _invitation_scope = null;
      _schedulePendingNavigation();
    }
    if (mounted &&
        ref.read(authProvider).user?.id == user_id &&
        destination != null) {
      _invitation_destination = destination;
    }
  }

  void _navigateFromInvitation(InvitationDetails details) {
    switch (details.status) {
      case InvitationStatus.friendRequestReceived:
        _selectTab(2);
        _navigator_keys[2].currentState?.popUntil((route) => route.isFirst);
      case InvitationStatus.alreadyFriends:
        final matches = ref
            .read(friendListProvider)
            .friends
            .where((friend) => friend.userId == details.target_id);
        final friend = matches.firstOrNull;
        _openFriends(
          FriendTabSection.friends,
          friend == null ? null : (_) => FriendCalendarPage(friend: friend),
        );
      case InvitationStatus.groupJoined when AppConstants.group_api_enabled:
        unawaited(ref.read(groupListProvider.notifier).loadGroups());
        ref.invalidate(groupDetailProvider(details.target_id));
        _openFriends(
          FriendTabSection.groups,
          (_) => GroupCalendarPage(group_id: details.target_id),
        );
      case InvitationStatus.groupDirectInvitationPending
          when AppConstants.group_api_enabled:
        _openFriends(
          FriendTabSection.groups,
          (_) => const ReceivedGroupInvitationsPage(),
        );
      default:
        break;
    }
  }

  void _selectTab(int index) {
    final was_visited = _visited_tabs.contains(index);
    final previous_tab = _selected_tab;
    setState(() {
      _selected_tab = index;
      _visited_tabs.add(index);
    });
    if (index == 2 && was_visited) {
      ref.read(notificationProvider.notifier).loadNotifications();
      if (AppConstants.group_api_enabled) {
        ref.read(receivedGroupInvitationsProvider.notifier).load(limit: 100);
      }
    } else if (previous_tab == 2 && index != 2) {
      ref.read(notificationProvider.notifier).fetchUnreadCount();
    }
    if (ref.read(invitationRepositoryProvider) != null) {
      _schedulePendingNavigation();
    }
  }

  void _onTabPressed(int index) {
    _friend_navigation_revision++;
    if (index == _selected_tab) {
      final navigator = _navigator_keys[index].currentState;
      if (navigator?.canPop() == true) {
        navigator!.popUntil((route) => route.isFirst);
      } else if (index == 0) {
        _calendar_page_key.currentState?.goToToday();
      } else if (index == 1) {
        _friend_list_key.currentState?.toggleSection();
      }
    }
    _selectTab(index);
  }

  void _openFriends(FriendTabSection section, WidgetBuilder? detail_builder) {
    final revision = ++_friend_navigation_revision;
    _selectTab(1);
    // 처음 방문하는 탭도 목록 route가 생성된 뒤 목적지를 적용한다.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || revision != _friend_navigation_revision) return;
      final navigator = _navigator_keys[1].currentState!;
      navigator.popUntil((route) => route.isFirst);
      _friend_list_key.currentState!.showSection(section);
      if (detail_builder != null) {
        navigator.push(CupertinoPageRoute<void>(builder: detail_builder));
      }
    });
  }

  Widget _buildTab(int index) {
    if (!_visited_tabs.contains(index)) return const SizedBox.shrink();
    return TickerMode(
      enabled: index == _selected_tab,
      child: NavigatorPopHandler<void>(
        enabled: index == _selected_tab,
        onPopWithResult: (_) => _navigator_keys[index].currentState?.pop(),
        child: Navigator(
          key: _navigator_keys[index],
          onGenerateRoute: (_) => CupertinoPageRoute<void>(
            builder: (_) => switch (index) {
              0 => CalendarPage(key: _calendar_page_key),
              1 => FriendListPage(key: _friend_list_key),
              _ => const NotificationPage(),
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (ref.watch(invitationRepositoryProvider) != null) {
      ref.listen(
        invitationInboxProvider,
        (_, _) => _schedulePendingNavigation(),
      );
      ref.listen(
        appUpdateControllerProvider,
        (_, _) => _schedulePendingNavigation(),
      );
    }
    ref.listen<bool>(pendingPushNotificationNavigationProvider, (_, next) {
      if (next) _schedulePendingNavigation();
    });
    final unread_count = ref.watch(unreadNotificationCountProvider);
    return Scaffold(
      backgroundColor: CupertinoTheme.of(context).scaffoldBackgroundColor,
      extendBody: true,
      resizeToAvoidBottomInset: false,
      // Material Scaffold는 배치만 사용하고 기존 Cupertino 글꼴을 보존한다.
      body: DefaultTextStyle(
        style: DefaultTextStyle.of(context).style,
        child: Builder(
          builder: (context) => AppTabNavigation(
            selectTab: _selectTab,
            onOpenFriends: _openFriends,
            // Scaffold가 실제 바 높이와 안전영역을 측정해 전달한다.
            bottom_inset: MediaQuery.paddingOf(context).bottom,
            child: MediaQuery.removePadding(
              context: context,
              removeBottom: true,
              child: IndexedStack(
                index: _selected_tab,
                children: List.generate(3, _buildTab),
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: AppTheme.spacing_sm),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppTheme.navigation_max_width,
              ),
              child: _buildGlassBar(unread_count),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGlassBar(int unread_count) {
    final high_contrast = MediaQuery.highContrastOf(context);
    final theme = AppTheme.of(context);
    final surface_color = theme.elevated_surface_color;
    final opaque = high_contrast || theme.is_dark;
    final selected_color = theme.readableForegroundColor(
      surface_color,
      preferred_color: theme.primary_color,
    );
    final border_radius = BorderRadius.circular(
      AppTheme.navigation_glass_radius,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: border_radius,
        boxShadow: [
          if (!theme.is_dark)
            BoxShadow(
              color: CupertinoColors.black.withValues(alpha: 0.08),
              blurRadius: 20,
              offset: const Offset(0, 6),
            ),
        ],
      ),
      child: ClipRRect(
        borderRadius: border_radius,
        child: BackdropFilter(
          enabled: !opaque,
          filter: ui.ImageFilter.blur(
            sigmaX: AppTheme.navigation_glass_blur,
            sigmaY: AppTheme.navigation_glass_blur,
          ),
          child: DecoratedBox(
            key: const ValueKey('main-glass-tab-bar'),
            decoration: BoxDecoration(
              borderRadius: border_radius,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  surface_color.withValues(alpha: opaque ? 1 : 0.94),
                  surface_color.withValues(alpha: opaque ? 1 : 0.82),
                ],
              ),
              border: Border.all(
                color: theme.outline_variant_color.withValues(
                  alpha: opaque ? 1 : 0.55,
                ),
                width: 0.5,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: IgnorePointer(
                      child: AnimatedAlign(
                        alignment: AlignmentDirectional(_selected_tab - 1.0, 0),
                        duration: _tabTransitionDuration,
                        curve: Curves.easeOutCubic,
                        child: FractionallySizedBox(
                          widthFactor: 1 / 3,
                          heightFactor: 1,
                          child: DecoratedBox(
                            key: const ValueKey('main-tab-indicator'),
                            decoration: BoxDecoration(
                              color: selected_color.withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(24),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      _buildTabButton(0, CupertinoIcons.calendar, '캘린더'),
                      _buildTabButton(1, CupertinoIcons.person_2, '친구'),
                      _buildTabButton(
                        2,
                        CupertinoIcons.bell,
                        '알림',
                        unread_count,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Duration get _tabTransitionDuration => MediaQuery.disableAnimationsOf(context)
      ? Duration.zero
      : const Duration(milliseconds: 280);

  Widget _buildTabButton(
    int index,
    IconData icon,
    String label, [
    int badge_count = 0,
  ]) {
    final selected = index == _selected_tab;
    final color = AppTheme.of(context).readableForegroundColor(
      AppTheme.of(context).surface_color,
      preferred_color: selected
          ? AppTheme.of(context).primary_color
          : AppTheme.of(context).on_surface_variant_color,
    );
    return Expanded(
      child: Semantics(
        selected: selected,
        label: badge_count > 0 ? '$label, 읽지 않은 알림 $badge_count개' : label,
        excludeSemantics: true,
        onTap: () => _onTabPressed(index),
        button: true,
        child: TweenAnimationBuilder<Color?>(
          tween: ColorTween(begin: color, end: color),
          duration: _tabTransitionDuration,
          curve: Curves.easeOutCubic,
          builder: (context, animated_color, child) => CupertinoButton(
            key: ValueKey('main-tab-$index'),
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
            minimumSize: const Size(44, 56),
            onPressed: () => _onTabPressed(index),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 64,
                  height: 24,
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      Icon(icon, size: 24, color: animated_color),
                      if (badge_count > 0)
                        Positioned(
                          top: -3,
                          right: 0,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.of(context).error_text_color,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              badge_count > 99 ? '99+' : '$badge_count',
                              textScaler: MediaQuery.textScalerOf(
                                context,
                              ).clamp(maxScaleFactor: 1.2),
                              style: AppTheme.of(context).body_small.copyWith(
                                color: AppTheme.of(context).on_error_color,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: AppTheme.of(context).body_small.copyWith(
                    color: animated_color,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

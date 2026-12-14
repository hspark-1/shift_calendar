// ignore_for_file: non_constant_identifier_names, constant_identifier_names

import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/platform/platform_capabilities.dart';
import '../../../../core/push/push_providers.dart';
import '../../../../core/push/push_preferences.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_appearance.dart';
import '../../../../core/theme/app_appearance_provider.dart';
import '../../../../core/utils/privacy_policy.dart';
import '../../../../core/widgets/profile_image.dart';
import '../../domain/entities/user.dart';
import '../../../calendar/presentation/pages/shift_template_settings_page.dart';
import '../../../app_update/application/apk_update_controller.dart';
import '../../../app_update/domain/apk_update_channel.dart';
import '../../../app_update/presentation/apk_update_panel.dart';
import '../../../friend/presentation/providers/friend_calendar_shift_preference.dart';
import '../../../shift_alarm/application/shift_alarm_coordinator.dart';
import '../../../shift_alarm/data/shift_alarm_platform.dart';
import '../../../shift_alarm/presentation/upcoming_shift_alarms_sheet.dart';
import '../../../support_board/application/support_board_providers.dart';
import '../../../support_board/presentation/support_board_page.dart';
import '../providers/auth_provider.dart';
import 'profile_setup_page.dart';

/// 설정 페이지
class SettingsPage extends ConsumerStatefulWidget {
  final PrivacyPolicyLauncher launch_privacy_policy;
  final ExternalPageLauncher launch_customer_support;

  const SettingsPage({
    super.key,
    this.launch_privacy_policy = launchPrivacyPolicy,
    this.launch_customer_support = launchExternalPage,
  });

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  Color get _primary_fixed_color =>
      AppTheme.of(context).primary_container_color;
  Color get _error_container_color =>
      AppTheme.of(context).error_container_color;
  Color get _on_error_container_color =>
      AppTheme.of(context).on_error_container_color;
  Color get _settings_section_border_color =>
      AppTheme.of(context).primary_color.withValues(alpha: 0.4);
  bool _changing_appearance = false;

  bool _is_logging_out = false;
  bool _is_deleting_account = false;
  bool _support_open = false;

  bool get _is_processing => _is_logging_out || _is_deleting_account;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && ref.read(pushPreferencesEnabledProvider)) {
        unawaited(
          ref.read(pushPreferenceControllerProvider.notifier).refresh(),
        );
      }
    });
  }

  TextStyle _rowTextStyle(
    TextStyle style, {
    required double fontSize,
    Color? color,
    FontWeight? fontWeight,
  }) {
    return style.copyWith(
      color: color,
      fontSize: fontSize,
      fontWeight: fontWeight,
    );
  }

  /// 로그아웃 확인 다이얼로그 표시
  void _showLogoutConfirmDialog() {
    showCupertinoDialog<void>(
      context: context,
      builder: (dialog_context) => CupertinoAlertDialog(
        title: const Text('로그아웃'),
        content: const Text('정말 로그아웃하시겠습니까?'),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(dialog_context).pop(),
            child: const Text('취소'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () {
              Navigator.of(dialog_context).pop();
              _handleLogout();
            },
            child: const Text('로그아웃'),
          ),
        ],
      ),
    );
  }

  /// 로그아웃 처리
  Future<void> _handleLogout() async {
    setState(() {
      _is_logging_out = true;
    });

    final logged_out = await ref.read(authProvider.notifier).logout();

    if (!mounted) return;

    setState(() {
      _is_logging_out = false;
    });
    if (logged_out) {
      _navigateToLogin();
    } else {
      _showAuthError('로그아웃 실패');
    }
  }

  void _navigateToLogin() {
    Navigator.of(
      context,
      rootNavigator: true,
    ).popUntil((route) => route.isFirst);
  }

  void _showDeleteAccountConfirmDialog() {
    showCupertinoDialog<void>(
      context: context,
      builder: (dialog_context) => CupertinoAlertDialog(
        title: const Text('회원 탈퇴'),
        content: const Text(
          '회원 탈퇴 시 일정, 근무표, 친구 관계 및 그룹 정보가 '
          '삭제됩니다.\n삭제된 데이터는 복구할 수 없습니다.\n\n'
          '정말 탈퇴하시겠습니까?',
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(dialog_context).pop(),
            child: const Text('취소'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () {
              Navigator.of(dialog_context).pop();
              _handleDeleteAccount();
            },
            child: const Text('탈퇴'),
          ),
        ],
      ),
    );
  }

  Future<void> _handleDeleteAccount() async {
    setState(() => _is_deleting_account = true);

    final result = await ref.read(authProvider.notifier).deleteAccount();
    if (!mounted) return;

    setState(() => _is_deleting_account = false);

    switch (result) {
      case AccountDeletionResult.accepted:
      case AccountDeletionResult.session_ended:
        _navigateToLogin();
        return;
      case AccountDeletionResult.reauthentication_required:
        _showReauthenticationAlert();
        return;
      case AccountDeletionResult.failed:
        _showAuthError('회원 탈퇴 실패');
        return;
    }
  }

  void _showReauthenticationAlert() {
    showCupertinoDialog<void>(
      context: context,
      builder: (dialog_context) => CupertinoAlertDialog(
        title: const Text('다시 로그인이 필요합니다'),
        content: const Text(
          '안전한 회원 탈퇴를 위해 다시 로그인해주세요. '
          '로그인 후 탈퇴 요청을 다시 확인해야 합니다.',
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(dialog_context).pop(),
            child: const Text('나중에'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () {
              Navigator.of(dialog_context).pop();
              _handleLogout();
            },
            child: const Text('다시 로그인'),
          ),
        ],
      ),
    );
  }

  void _showAuthError(String title) {
    final message = ref.read(authProvider).error ?? '잠시 후 다시 시도해주세요.';
    showCupertinoDialog<void>(
      context: context,
      builder: (dialog_context) => CupertinoAlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(dialog_context).pop(),
            child: const Text('확인'),
          ),
        ],
      ),
    );
  }

  void _openShiftPatternSettings() {
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (context) => const ShiftTemplateSettingsPage(),
      ),
    );
  }

  Future<void> _openSupportBoard({bool open_blocks = false}) async {
    final account_id = ref.read(supportAccountProvider);
    if (account_id == null || _support_open) return;
    _support_open = true;
    try {
      await Navigator.of(context, rootNavigator: true).push(
        CupertinoPageRoute<void>(
          settings: RouteSettings(
            name: open_blocks ? '/support-board/blocks' : '/support-board',
          ),
          builder: (_) => SupportBoardPage(
            account_id: account_id,
            launch_external: widget.launch_customer_support,
            open_blocks: open_blocks,
          ),
        ),
      );
    } finally {
      _support_open = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth_state = ref.watch(authProvider);
    final user = auth_state.user;
    final show_calendar_preference =
        auth_state.status == AuthStatus.authenticated &&
        user != null &&
        !auth_state.requires_profile_setup;
    final bottom_padding = MediaQuery.of(context).padding.bottom;

    return CupertinoPageScaffold(
      backgroundColor: AppTheme.of(context).background_color,
      navigationBar: CupertinoNavigationBar(
        middle: Text(
          '설정',
          style: AppTheme.of(context).heading_small.copyWith(
            color: AppTheme.of(context).on_surface_color,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            AppTheme.spacing_md,
            AppTheme.spacing_md,
            AppTheme.spacing_md,
            AppTheme.spacing_lg + AppTheme.spacing_md + bottom_padding,
          ),
          children: [
            if (user != null) _buildProfileCard(user),
            if (user != null) SizedBox(height: AppTheme.spacing_lg),
            _buildSettingsSection(
              title: '근무 관리',
              children: [
                _buildSettingsRow(
                  icon: CupertinoIcons.calendar,
                  title: '근무 패턴 설정',
                  onTap: _openShiftPatternSettings,
                ),
                if (PlatformCapabilities.system_alarms &&
                    user != null &&
                    !auth_state.requires_profile_setup) ...[
                  _buildAlarmPermissionRow(),
                  _buildSettingsRow(
                    icon: CupertinoIcons.list_bullet,
                    title: '예약된 알람',
                    onTap: () => showUpcomingShiftAlarms(context),
                  ),
                ],
              ],
            ),
            if (ref.watch(pushPreferencesEnabledProvider) &&
                auth_state.status == AuthStatus.authenticated &&
                user != null &&
                !auth_state.requires_profile_setup) ...[
              const SizedBox(height: AppTheme.spacing_lg),
              _buildSettingsSection(
                title: '알림',
                children: [_buildPushPreferenceRow()],
              ),
            ],
            if (AppConstants.dark_mode_enabled || show_calendar_preference) ...[
              const SizedBox(height: AppTheme.spacing_lg),
              _buildSettingsSection(
                title: '화면',
                children: [
                  if (AppConstants.dark_mode_enabled)
                    _buildSettingsRow(
                      icon: CupertinoIcons.moon_circle,
                      title: '다크 모드 설정',
                      onTap: _changing_appearance ? null : _selectAppearance,
                    ),
                  if (show_calendar_preference)
                    _buildFriendCalendarShiftPreference(user.id),
                ],
              ),
            ],
            SizedBox(height: AppTheme.spacing_lg),
            _buildSettingsSection(
              title: '지원',
              children: [
                _buildSettingsRow(
                  icon: CupertinoIcons.question_circle,
                  title: '문의 게시판',
                  onTap: _openSupportBoard,
                ),
                _buildSettingsRow(
                  icon: CupertinoIcons.globe,
                  title: '고객지원',
                  onTap: () => openCustomerSupport(
                    context,
                    launcher: widget.launch_customer_support,
                  ),
                ),
                if (AppConstants.support_board_moderation_enabled)
                  _buildSettingsRow(
                    icon: CupertinoIcons.nosign,
                    title: '게시판 차단 관리',
                    onTap: () => _openSupportBoard(open_blocks: true),
                  ),
                _buildSettingsRow(
                  icon: CupertinoIcons.doc_text,
                  title: '개인정보처리방침',
                  onTap: () => openPrivacyPolicy(
                    context,
                    launcher: widget.launch_privacy_policy,
                  ),
                ),
                _buildSettingsRow(
                  icon: CupertinoIcons.info_circle,
                  title: '버전 정보',
                  value: ref.watch(directApkChannelProvider)
                      ? ref
                            .watch(installedApkInfoProvider)
                            .when(
                              data: (info) =>
                                  'v${info.version} (${info.display_build_number})',
                              error: (_, _) => '확인',
                              loading: () => '확인 중',
                            )
                      : 'v${AppConstants.app_version}',
                  showChevron: ref.watch(directApkChannelProvider),
                  onTap: ref.watch(directApkChannelProvider)
                      ? () => Navigator.of(context).push(
                          CupertinoPageRoute<void>(
                            builder: (_) => const ApkUpdatePage(),
                          ),
                        )
                      : null,
                ),
              ],
            ),
            SizedBox(height: AppTheme.spacing_lg),
            _buildLogoutButton(),
            SizedBox(height: AppTheme.spacing_sm),
            _buildDeleteAccountButton(),
          ],
        ),
      ),
    );
  }

  Future<void> _selectAppearance() async {
    final current = ref.read(appearanceProvider);
    final selected = await showCupertinoModalPopup<AppAppearance>(
      context: context,
      builder: (popup_context) => CupertinoActionSheet(
        title: const Text('다크 모드 설정'),
        actions: [
          for (final appearance in AppAppearance.values)
            CupertinoActionSheetAction(
              key: ValueKey('appearance-${appearance.name}'),
              isDefaultAction: appearance == current,
              onPressed: () => Navigator.of(popup_context).pop(appearance),
              child: Semantics(
                selected: appearance == current,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (appearance == current) ...[
                      const Icon(CupertinoIcons.checkmark, size: 18),
                      const SizedBox(width: 8),
                    ],
                    Flexible(child: Text(appearance.label)),
                  ],
                ),
              ),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.of(popup_context).pop(),
          child: const Text('취소'),
        ),
      ),
    );
    if (!mounted || selected == null || selected == current) return;
    setState(() => _changing_appearance = true);
    final saved = await ref
        .read(appearanceProvider.notifier)
        .setAppearance(selected);
    if (!mounted) return;
    setState(() => _changing_appearance = false);
    if (!saved) {
      await showCupertinoDialog<void>(
        context: context,
        builder: (dialog_context) => CupertinoAlertDialog(
          title: const Text('화면 모드를 저장하지 못했어요'),
          content: const Text('이전 화면 모드로 돌아갔어요. 다시 시도해주세요.'),
          actions: [
            CupertinoDialogAction(
              onPressed: () => Navigator.of(dialog_context).pop(),
              child: const Text('확인'),
            ),
          ],
        ),
      );
    }
  }

  /// 프로필 섹션
  Widget _buildProfileCard(User user) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      key: const Key('edit_profile_button'),
      onTap: _is_processing
          ? null
          : () => Navigator.of(context).push(
              CupertinoPageRoute<void>(
                builder: (_) => ProfileSetupPage.edit(user: user),
              ),
            ),
      child: Container(
        padding: AppTheme.card_insets,
        decoration: AppTheme.of(context).cardDecoration(radius: 16),
        child: Row(
          children: [
            _buildProfileAvatar(user),
            SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _rowTextStyle(
                      AppTheme.of(context).heading_small,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    user.email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _rowTextStyle(
                      AppTheme.of(context).body_large,
                      color: AppTheme.of(context).on_surface_color,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: 12),
            Icon(
              CupertinoIcons.chevron_right,
              size: 30,
              color: AppTheme.of(context).outline_color,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileAvatar(User user) {
    final profile_image_url = user.profile_image_url;
    final has_profile_image =
        profile_image_url != null && profile_image_url.isNotEmpty;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: _primary_fixed_color, width: 3),
          ),
          child: ClipOval(
            child: has_profile_image
                ? ProfileImage(
                    image_url: profile_image_url,
                    fallback: _buildProfileFallback(),
                  )
                : _buildProfileFallback(),
          ),
        ),
        Positioned(
          right: -2,
          bottom: -2,
          child: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppTheme.of(context).primary_color,
              shape: BoxShape.circle,
              border: Border.all(
                color: AppTheme.of(context).surface_color,
                width: 2,
              ),
            ),
            child: Icon(
              CupertinoIcons.pencil,
              size: 18,
              color: AppTheme.of(context).on_primary_color,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProfileFallback() {
    return Container(
      color: AppTheme.of(context).surface_container_low_color,
      child: Center(
        child: Icon(
          CupertinoIcons.person_fill,
          size: 30,
          color: AppTheme.of(context).outline_color,
        ),
      ),
    );
  }

  Widget _buildSettingsSection({
    required String title,
    required List<Widget> children,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(
            left: AppTheme.spacing_md,
            bottom: AppTheme.spacing_sm,
          ),
          child: Text(
            title,
            style: _rowTextStyle(
              AppTheme.of(context).body_medium,
              color: AppTheme.of(context).on_surface_variant_color,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        _buildSettingsCard(children),
      ],
    );
  }

  Widget _buildSettingsCard(List<Widget> children) {
    const radius = 16.0;
    final border_radius = BorderRadius.circular(radius);

    return Container(
      foregroundDecoration: BoxDecoration(
        borderRadius: border_radius,
        border: Border.all(color: _settings_section_border_color, width: 1),
      ),
      child: ClipRRect(
        borderRadius: border_radius,
        child: ColoredBox(
          color: AppTheme.of(context).surface_color,
          child: Column(children: _withDividers(children)),
        ),
      ),
    );
  }

  List<Widget> _withDividers(List<Widget> children) {
    final divided_children = <Widget>[];
    for (var index = 0; index < children.length; index += 1) {
      if (index > 0) {
        divided_children.add(
          Container(
            height: 1,
            color: AppTheme.of(context).outline_variant_color,
          ),
        );
      }
      divided_children.add(children[index]);
    }
    return divided_children;
  }

  Widget _buildPushPreferenceRow() {
    const title = '푸시 알림';
    final state = ref.watch(pushPreferenceControllerProvider);
    final permission_allowed = ref.watch(pushPermissionAllowedProvider);
    final preference = state.preference;
    final loading =
        state.phase == PushPreferencePhase.loading ||
        state.phase == PushPreferencePhase.idle;
    final retry =
        state.phase == PushPreferencePhase.failed ||
        state.phase == PushPreferencePhase.unsupported;
    final String? message;
    if (loading) {
      message = '확인 중';
    } else if (state.message != null) {
      message = state.message;
    } else if (preference?.push_enabled == true &&
        permission_allowed == false) {
      message = '휴대폰 설정에서 ShiftMate 알림을 허용해주세요.';
    } else {
      message = null;
    }
    return _buildSettingsRow(
      icon: CupertinoIcons.bell,
      title: title,
      value: message,
      trailing: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (loading) const CupertinoActivityIndicator(),
          if (preference != null)
            Semantics(
              label: title,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 51, minHeight: 48),
                child: CupertinoSwitch(
                  key: const ValueKey('push-preference-switch'),
                  value: preference.push_enabled,
                  activeTrackColor: AppTheme.of(context).primary_color,
                  onChanged: state.can_change && !_is_processing
                      ? (value) => unawaited(
                          ref
                              .read(pushPreferenceControllerProvider.notifier)
                              .setEnabled(value),
                        )
                      : null,
                ),
              ),
            ),
          if (retry)
            CupertinoButton(
              key: const ValueKey('push-preference-retry'),
              minimumSize: AppTheme.button_min_size,
              padding: EdgeInsets.zero,
              onPressed: _is_processing
                  ? null
                  : () => unawaited(
                      ref
                          .read(pushPreferenceControllerProvider.notifier)
                          .refresh(),
                    ),
              child: const Text('재시도'),
            ),
        ],
      ),
    );
  }

  Widget _buildFriendCalendarShiftPreference(String account_id) {
    const title = '내 근무 표시';
    final provider = friendCalendarShiftPreferenceProvider(account_id);
    final preference = ref.watch(provider);
    return _buildSettingsRow(
      icon: CupertinoIcons.square_on_square,
      title: title,
      // value: '친구 캘린더를 열 때 내 근무를 함께 보여줘요.',
      trailing: Semantics(
        label: title,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 51, minHeight: 48),
          child: CupertinoSwitch(
            key: const ValueKey('friend-calendar-own-shift-default-switch'),
            value: preference.enabled,
            activeTrackColor: AppTheme.of(context).primary_color,
            onChanged:
                preference.is_loading || preference.is_saving || _is_processing
                ? null
                : (enabled) async {
                    final saved = await ref
                        .read(provider.notifier)
                        .setEnabled(enabled);
                    if (!mounted ||
                        saved ||
                        ref.read(authProvider).user?.id != account_id) {
                      return;
                    }
                    await showCupertinoDialog<void>(
                      context: context,
                      builder: (dialog_context) => CupertinoAlertDialog(
                        title: const Text('기본 표시를 저장하지 못했어요'),
                        content: const Text('이전 설정으로 돌아갔어요. 다시 시도해주세요.'),
                        actions: [
                          CupertinoDialogAction(
                            onPressed: () => Navigator.pop(dialog_context),
                            child: const Text('확인'),
                          ),
                        ],
                      ),
                    );
                  },
          ),
        ),
      ),
    );
  }

  Widget _buildAlarmPermissionRow() {
    const title = '출근 알람 권한';
    final (supported, is_enabled, authorization) = ref.watch(
      shiftAlarmProvider.select(
        (state) => (
          state.supported,
          state.status != ShiftAlarmStatus.disabled,
          state.authorization,
        ),
      ),
    );
    return _buildSettingsRow(
      icon: CupertinoIcons.bell,
      title: title,
      trailing: Semantics(
        label: title,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: 51,
            minHeight: AppTheme.touch_target,
          ),
          child: CupertinoSwitch(
            key: const ValueKey('shift-alarm-permission-switch'),
            value: authorization == ShiftAlarmAuthorization.authorized,
            activeTrackColor: AppTheme.of(context).primary_color,
            onChanged: supported == true && is_enabled
                ? (_) => _openAlarmSettings()
                : null,
          ),
        ),
      ),
    );
  }

  Future<void> _openAlarmSettings() async {
    final opened = await ref.read(shiftAlarmProvider.notifier).openSettings();
    if (opened || !mounted) return;
    await showCupertinoDialog<void>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('시스템 설정을 열지 못했어요'),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context),
            child: const Text('확인'),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsRow({
    required IconData icon,
    required String title,
    String? value,
    VoidCallback? onTap,
    bool showChevron = true,
    Widget? trailing,
  }) {
    return _buildRowShell(
      onTap: onTap,
      child: Row(
        children: [
          Icon(icon, size: 24, color: AppTheme.of(context).primary_color),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTheme.of(context).body_large),
                  if (value != null)
                    Text(
                      value,
                      style: AppTheme.of(context).body_medium.copyWith(
                        color: AppTheme.of(context).on_surface_variant_color,
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 12),
            trailing,
          ] else if (showChevron && onTap != null)
            Icon(
              CupertinoIcons.chevron_right,
              size: 18,
              color: AppTheme.of(context).outline_color,
            ),
        ],
      ),
    );
  }

  Widget _buildRowShell({required Widget child, VoidCallback? onTap}) {
    final content = Container(
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      color: AppTheme.of(context).surface_color,
      child: child,
    );
    return onTap == null
        ? content
        : CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: onTap,
            child: content,
          );
  }

  Widget _buildLogoutButton() {
    return CupertinoButton(
      padding: EdgeInsets.zero,
      onPressed: _is_processing ? null : _showLogoutConfirmDialog,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: _error_container_color,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: AppTheme.of(context).error_text_color,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (_is_logging_out)
              const CupertinoActivityIndicator()
            else
              Icon(
                CupertinoIcons.arrow_right_square,
                size: 24,
                color: _on_error_container_color,
              ),
            SizedBox(width: 8),
            Text(
              _is_logging_out ? '로그아웃 중' : '로그아웃',
              style: _rowTextStyle(
                AppTheme.of(context).body_large,
                color: _on_error_container_color,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDeleteAccountButton() {
    return CupertinoButton(
      key: const Key('delete_account_button'),
      padding: EdgeInsets.zero,
      onPressed: _is_processing ? null : _showDeleteAccountConfirmDialog,
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: AppTheme.touch_target),
        alignment: Alignment.center,
        child: _is_deleting_account
            ? Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CupertinoActivityIndicator(),
                  SizedBox(width: 8),
                  Text(
                    '탈퇴 요청 중',
                    style: _rowTextStyle(
                      AppTheme.of(context).body_large,
                      color: _on_error_container_color,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              )
            : Text(
                '회원 탈퇴',
                style: _rowTextStyle(
                  AppTheme.of(context).body_large,
                  color: _on_error_container_color,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
      ),
    );
  }
}

// ignore_for_file: non_constant_identifier_names

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/navigation/app_navigation.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/level_selector.dart';
import '../../../../core/widgets/profile_image.dart';
import '../../data/models/friend_model.dart';
import '../providers/friend_provider.dart';

enum FriendDetailResult { saved, deleted }

/// 친구 상세 페이지
class FriendDetailPage extends ConsumerStatefulWidget {
  final FriendModel friend;

  const FriendDetailPage({super.key, required this.friend});

  @override
  ConsumerState<FriendDetailPage> createState() => _FriendDetailPageState();
}

class _FriendDetailPageState extends ConsumerState<FriendDetailPage> {
  late int _selected_level;
  late int _saved_level;
  late bool _can_view;
  late bool _saved_can_view;
  bool _is_updating = false;

  @override
  void initState() {
    super.initState();
    _selected_level = widget.friend.friendLevel;
    _saved_level = widget.friend.friendLevel;
    _can_view = widget.friend.canView;
    _saved_can_view = widget.friend.canView;
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: AppTheme.of(context).background_color,
      navigationBar: CupertinoNavigationBar(
        automaticallyImplyLeading: false,
        border: null,
        leading: CupertinoButton(
          minimumSize: const Size(40, 40),
          padding: EdgeInsets.zero,
          onPressed: _is_updating ? null : () => Navigator.of(context).pop(),
          child: Icon(
            CupertinoIcons.back,
            color: AppTheme.of(context).on_surface_color,
            size: 28,
          ),
        ),
        middle: Text(
          '친구 정보',
          style: AppTheme.of(context).heading_small.copyWith(
            color: AppTheme.of(context).on_surface_color,
            fontWeight: FontWeight.w700,
          ),
        ),
        trailing: CupertinoButton(
          minimumSize: const Size(40, 40),
          padding: const EdgeInsets.symmetric(horizontal: 6),
          onPressed: _is_updating || !_hasChanges() ? null : _saveSettings,
          child: _is_updating
              ? const CupertinoActivityIndicator(radius: 9)
              : Text(
                  '저장',
                  style: AppTheme.of(context).body_medium.copyWith(
                    color: _hasChanges()
                        ? AppTheme.of(context).primary_dark_color
                        : AppTheme.of(
                            context,
                          ).on_surface_variant_color.withValues(alpha: 0.45),
                    fontWeight: FontWeight.w700,
                  ),
                ),
        ),
      ),
      child: AppTabBody(
        child: SafeArea(
          bottom: false,
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              16,
              24,
              16,
              MediaQuery.paddingOf(context).bottom + 32,
            ),
            children: [
              _buildProfileSection(),
              const SizedBox(height: 28),
              _buildLevelSection(),
              const SizedBox(height: 14),
              _buildViewSettingSection(),
              const SizedBox(height: 32),
              _buildDeleteSection(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfileSection() {
    return Column(
      children: [
        Container(
          width: 96,
          height: 96,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppTheme.of(context).surface_container_color,
            border: Border.all(
              color: AppTheme.of(context).surface_color,
              width: 4,
            ),
            boxShadow: [
              BoxShadow(
                color: CupertinoColors.black.withValues(alpha: 0.05),
                blurRadius: 9,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: ClipOval(
            child: ProfileImage(
              image_url: widget.friend.profileImageUrl ?? '',
              fallback: Icon(
                CupertinoIcons.person_fill,
                size: 40,
                color: AppTheme.of(context).outline_color,
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          widget.friend.name,
          style: AppTheme.of(
            context,
          ).heading_large.copyWith(fontSize: 24, fontWeight: FontWeight.w700),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 6),
        Text(
          widget.friend.email,
          style: AppTheme.of(context).body_large.copyWith(
            color: AppTheme.of(context).on_surface_variant_color,
            fontWeight: FontWeight.w400,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildLevelSection() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: _settingsCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle(
            icon: CupertinoIcons.chart_bar_alt_fill,
            title: '친구 레벨 설정',
          ),
          const SizedBox(height: 16),
          LevelSelector(
            key: const Key('friend-level-selector'),
            value: _selected_level,
            min_level: 0,
            max_level: 5,
            semantic_label: '친구 레벨',
            on_changed: _is_updating
                ? null
                : (level) => setState(() => _selected_level = level),
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                CupertinoIcons.info_circle,
                color: AppTheme.of(context).primary_color,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: RichText(
                  text: TextSpan(
                    style: AppTheme.of(context).body_medium.copyWith(
                      color: AppTheme.of(context).on_surface_variant_color,
                      fontWeight: FontWeight.w400,
                    ),
                    children: [
                      const TextSpan(text: '레벨이 높을수록 더 많은 일정을 공유합니다.\n'),
                      TextSpan(
                        text:
                            '레벨 $_selected_level: ${_levelDescription(_selected_level)}',
                        style: AppTheme.of(context).body_medium.copyWith(
                          color: AppTheme.of(context).on_surface_color,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildViewSettingSection() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: _settingsCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _buildSectionTitle(
                  icon: CupertinoIcons.calendar,
                  title: '내 캘린더 공유',
                ),
              ),
              SizedBox(
                width: 46,
                height: 31,
                child: Transform.scale(
                  scale: 0.78,
                  alignment: Alignment.centerRight,
                  child: CupertinoSwitch(
                    value: _can_view,
                    activeTrackColor: AppTheme.of(context).primary_color,
                    inactiveTrackColor: AppTheme.of(
                      context,
                    ).surface_container_high_color,
                    onChanged: _is_updating
                        ? null
                        : (value) => setState(() => _can_view = value),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '비활성화하면 이 친구가 내 캘린더를 볼 수 없습니다. 친구 관계는 유지됩니다.',
            style: AppTheme.of(context).body_medium.copyWith(
              color: AppTheme.of(context).on_surface_variant_color,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeleteSection() {
    return CupertinoButton(
      color: AppTheme.of(context).error_container_color.withValues(alpha: 0.58),
      borderRadius: AppTheme.input_border_radius,
      padding: const EdgeInsets.symmetric(vertical: 14),
      onPressed: _is_updating ? null : () => _showDeleteConfirmation(),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            CupertinoIcons.person_badge_minus,
            color: AppTheme.of(context).accent_red_color,
            size: 22,
          ),
          const SizedBox(width: 8),
          Text(
            '친구 삭제',
            style: AppTheme.of(context).body_large.copyWith(
              color: AppTheme.of(context).accent_red_color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle({required IconData icon, required String title}) {
    return Row(
      children: [
        Icon(
          icon,
          color: AppTheme.of(context).on_surface_variant_color,
          size: 20,
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            title,
            style: AppTheme.of(context).body_large.copyWith(
              fontWeight: FontWeight.w700,
              color: AppTheme.of(context).on_surface_variant_color,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  BoxDecoration _settingsCardDecoration() {
    return BoxDecoration(
      color: AppTheme.of(context).surface_color,
      borderRadius: BorderRadius.circular(AppTheme.card_radius),
      border: Border.all(
        color: AppTheme.of(
          context,
        ).outline_variant_color.withValues(alpha: 0.50),
        width: 1,
      ),
      boxShadow: [
        BoxShadow(
          color: CupertinoColors.black.withValues(alpha: 0.05),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
      ],
    );
  }

  String _levelDescription(int level) {
    switch (level) {
      case 0:
        return '근무표만 공유';
      case 5:
        return '모든 일정 공유';
      default:
        return '레벨 $level 이하 일정 공유';
    }
  }

  bool _hasChanges() {
    return _selected_level != _saved_level || _can_view != _saved_can_view;
  }

  Future<void> _saveSettings() async {
    if (_is_updating || !_hasChanges()) return;

    setState(() => _is_updating = true);

    final success = await ref
        .read(friendListProvider.notifier)
        .updateFriendSettings(
          friendUserId: widget.friend.userId,
          friendLevel: _selected_level,
          canView: _can_view,
        );

    if (!mounted) return;

    if (success) {
      Navigator.of(context).pop(FriendDetailResult.saved);
      return;
    }

    setState(() => _is_updating = false);
    _showError('설정 변경에 실패했습니다.');
  }

  Future<void> _deleteFriend() async {
    setState(() => _is_updating = true);

    final success = await ref
        .read(friendListProvider.notifier)
        .deleteFriend(widget.friend.userId);

    if (!mounted) return;

    setState(() => _is_updating = false);

    if (success) {
      Navigator.of(context).pop(FriendDetailResult.deleted);
    } else {
      _showError('친구 삭제에 실패했습니다.');
    }
  }

  void _showDeleteConfirmation() {
    showCupertinoDialog<void>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('친구 삭제'),
        content: Text('${widget.friend.name}님을 친구 목록에서 삭제하시겠습니까?'),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('취소'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () {
              Navigator.of(context).pop();
              _deleteFriend();
            },
            child: const Text('삭제'),
          ),
        ],
      ),
    );
  }

  void _showError(String message) {
    showCupertinoDialog<void>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('오류'),
        content: Text(message),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('확인'),
          ),
        ],
      ),
    );
  }
}

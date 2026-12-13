import 'package:flutter/cupertino.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/profile_image.dart';
import '../../data/models/friend_model.dart';

/// 친구 리스트 아이템 위젯
class FriendListItem extends StatelessWidget {
  final FriendModel friend;
  final VoidCallback? onTap;

  const FriendListItem({super.key, required this.friend, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: AppTheme.of(context).cardDecoration(),
        child: Row(
          children: [
            // 프로필 이미지
            _buildProfileImage(context),
            const SizedBox(width: 12),
            // 정보
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    friend.name,
                    style: AppTheme.of(
                      context,
                    ).body_medium.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    friend.email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.of(context).body_small.copyWith(
                      color: AppTheme.of(context).on_surface_variant_color,
                    ),
                  ),
                ],
              ),
            ),
            // 레벨 표시
            _buildLevelBadge(context),
            const SizedBox(width: 8),
            // 화살표
            Icon(
              CupertinoIcons.chevron_forward,
              size: 16,
              color: AppTheme.of(context).control_outline_color,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileImage(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppTheme.of(context).surface_container_color,
      ),
      child: ClipOval(
        child: ProfileImage(
          image_url: friend.profileImageUrl ?? '',
          fallback: Icon(
            CupertinoIcons.person_fill,
            size: 24,
            color: AppTheme.of(context).outline_color,
          ),
        ),
      ),
    );
  }

  Widget _buildLevelBadge(BuildContext context) {
    final theme = AppTheme.of(context);
    final color = _getLevelColor(context);
    final background = color.withValues(alpha: 0.15);
    final foreground = theme.is_dark
        ? theme.readableForegroundColor(background, preferred_color: color)
        : color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppTheme.chip_radius),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(CupertinoIcons.star_fill, size: 12, color: foreground),
          const SizedBox(width: 4),
          Text(
            'Lv.${friend.friendLevel}',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: foreground,
            ),
          ),
        ],
      ),
    );
  }

  Color _getLevelColor(BuildContext context) {
    switch (friend.friendLevel) {
      case 0:
        return CupertinoColors.systemGrey.resolveFrom(context);
      case 1:
        return CupertinoColors.systemGreen.resolveFrom(context);
      case 2:
        return AppTheme.of(context).primary_color;
      case 3:
        return CupertinoColors.systemPurple.resolveFrom(context);
      case 4:
        return CupertinoColors.systemOrange.resolveFrom(context);
      case 5:
        return CupertinoColors.systemRed.resolveFrom(context);
      default:
        return CupertinoColors.systemGrey.resolveFrom(context);
    }
  }
}

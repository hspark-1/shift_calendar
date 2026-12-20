// ignore_for_file: non_constant_identifier_names

import 'package:flutter/cupertino.dart';

import '../../../../core/theme/app_theme.dart';
import '../../data/models/notification_model.dart';

/// 알림 아이템 위젯
/// 동적 액션 버튼을 지원합니다.
class NotificationItem extends StatelessWidget {
  final NotificationModel notification;
  final void Function(NotificationAction action)? onActionTap;
  final bool show_actions;
  final bool actions_enabled;
  final bool is_processing;

  const NotificationItem({
    super.key,
    required this.notification,
    this.onActionTap,
    this.show_actions = true,
    this.actions_enabled = true,
    this.is_processing = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: AppTheme.card_insets,
      decoration: BoxDecoration(
        color: notification.isRead
            ? AppTheme.of(context).surface_color
            : AppTheme.of(context).primary_color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppTheme.card_radius),
        border: Border.all(
          color: notification.isRead
              ? AppTheme.of(context).outline_variant_color
              : AppTheme.of(context).primary_color.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 헤더: 아이콘 + 타이틀 + 시간
          Row(
            children: [
              _buildIcon(context),
              const SizedBox(width: AppTheme.spacing_sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      notification.title,
                      style: AppTheme.of(
                        context,
                      ).body_medium.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _formatTimeAgo(notification.createdAt),
                      style: AppTheme.of(context).body_small.copyWith(
                        color: AppTheme.of(context).on_surface_variant_color,
                      ),
                    ),
                  ],
                ),
              ),
              // 읽지 않음 표시
              if (!notification.isRead)
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppTheme.of(context).primary_color,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppTheme.spacing_sm),
          // 본문
          Text(
            notification.body,
            style: AppTheme.of(context).body_medium.copyWith(
              color: AppTheme.of(context).on_surface_color,
            ),
          ),
          // 액션 버튼 (동적 생성)
          if (is_processing || (show_actions && notification.hasActions)) ...[
            const SizedBox(height: AppTheme.spacing_lg),
            if (is_processing || !actions_enabled)
              const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CupertinoActivityIndicator(),
                  SizedBox(width: 8),
                  Text('처리 중'),
                ],
              )
            else
              _buildActions(context),
          ],
        ],
      ),
    );
  }

  Widget _buildIcon(BuildContext context) {
    IconData icon;
    Color color;

    switch (notification.notificationType) {
      case NotificationType.friendRequest:
        icon = CupertinoIcons.person_add;
        color = AppTheme.of(context).primary_color;
        break;
      case NotificationType.friendAccepted:
        icon = CupertinoIcons.person_2_fill;
        color = CupertinoColors.systemGreen.resolveFrom(context);
        break;
      case NotificationType.friendRejected:
        icon = CupertinoIcons.person_badge_minus;
        color = CupertinoColors.systemRed.resolveFrom(context);
        break;
      case NotificationType.groupInvitation:
        icon = CupertinoIcons.person_3_fill;
        color = AppTheme.of(context).primary_color;
        break;
      case NotificationType.groupInvitationAccepted:
        icon = CupertinoIcons.check_mark_circled_solid;
        color = CupertinoColors.systemGreen.resolveFrom(context);
        break;
      case NotificationType.groupInvitationRejected:
      case NotificationType.groupInvitationCanceled:
        icon = CupertinoIcons.person_3;
        color = CupertinoColors.systemGrey.resolveFrom(context);
        break;
      case NotificationType.scheduleShared:
        icon = CupertinoIcons.calendar;
        color = CupertinoColors.systemOrange.resolveFrom(context);
        break;
      case NotificationType.system:
        icon = CupertinoIcons.gear;
        color = CupertinoColors.systemGrey.resolveFrom(context);
        break;
      case NotificationType.supportReply:
      case NotificationType.general:
        icon = CupertinoIcons.bell_fill;
        color = CupertinoColors.systemGrey.resolveFrom(context);
        break;
    }

    final theme = AppTheme.of(context);
    final icon_color = theme.is_dark
        ? theme.readableForegroundColor(
            color.withValues(alpha: 0.15),
            preferred_color: color,
            minimum_contrast_ratio: 3,
          )
        : color;
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.15),
      ),
      child: Icon(icon, size: 20, color: icon_color),
    );
  }

  /// 동적 액션 버튼 빌드
  Widget _buildActions(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.end,
      spacing: AppTheme.spacing_sm,
      runSpacing: AppTheme.spacing_sm,
      children: [
        for (final action in notification.actions)
          _buildActionButton(context, action),
      ],
    );
  }

  /// 액션 타입에 따른 버튼 스타일 결정
  Widget _buildActionButton(BuildContext context, NotificationAction action) {
    // 액션 타입에 따라 버튼 스타일 결정
    Color backgroundColor;
    Color textColor;

    switch (action.type) {
      case NotificationActionType.accept:
        backgroundColor = AppTheme.of(context).primary_color;
        textColor = AppTheme.of(context).on_primary_color;
        break;
      case NotificationActionType.reject:
        backgroundColor = AppTheme.of(context).surface_container_color;
        textColor = AppTheme.of(context).on_surface_color;
        break;
      case NotificationActionType.navigate:
        backgroundColor = AppTheme.of(
          context,
        ).primary_color.withValues(alpha: 0.15);
        textColor = AppTheme.of(context).primary_color;
        break;
      case NotificationActionType.dismiss:
        backgroundColor = AppTheme.of(context).surface_container_color;
        textColor = AppTheme.of(context).on_surface_variant_color;
        break;
    }

    return CupertinoButton(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: backgroundColor,
      minimumSize: AppTheme.button_min_size,
      borderRadius: BorderRadius.circular(AppTheme.chip_radius),
      onPressed: actions_enabled ? () => onActionTap?.call(action) : null,
      child: Text(
        action.label,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: textColor,
        ),
      ),
    );
  }

  String _formatTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inMinutes < 1) {
      return '방금 전';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}분 전';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}시간 전';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}일 전';
    } else {
      return '${dateTime.month}/${dateTime.day}';
    }
  }
}

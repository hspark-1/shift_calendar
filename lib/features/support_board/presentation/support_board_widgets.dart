// ignore_for_file: constant_identifier_names, non_constant_identifier_names

import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../domain/support_board.dart';

const support_button_size = AppTheme.button_min_size;
TextStyle supportSecondaryText(BuildContext context) => TextStyle(
  fontFamily: AppTheme.default_font_family,
  color: AppTheme.of(context).on_surface_variant_color,
  fontSize: 14,
  height: 1.5,
);
const _support_max_width = 640.0;

class SupportScaffold extends StatelessWidget {
  const SupportScaffold({
    super.key,
    required this.title,
    required this.slivers,
    this.on_back,
    this.on_refresh,
    this.trailing,
    this.header,
    this.footer,
    this.scroll_key,
  });

  final String title;
  final List<Widget> slivers;
  final VoidCallback? on_back;
  final Future<void> Function()? on_refresh;
  final Widget? trailing;
  final Widget? header;
  final Widget? footer;
  final Key? scroll_key;

  @override
  Widget build(BuildContext context) => CupertinoPageScaffold(
    backgroundColor: header == null
        ? AppTheme.of(context).background_color
        : AppTheme.of(context).surface_color,
    navigationBar: CupertinoNavigationBar(
      backgroundColor: AppTheme.of(context).surface_color,
      automaticBackgroundVisibility: header == null,
      transitionBetweenRoutes: false,
      trailing: trailing,
      leading: on_back == null
          ? null
          : CupertinoNavigationBarBackButton(onPressed: on_back),
      middle: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTheme.of(context).heading_small.copyWith(fontSize: 18),
      ),
    ),
    child: SafeArea(
      bottom: footer == null,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final gutter = math.max(
            AppTheme.spacing_md,
            (constraints.maxWidth - _support_max_width) / 2,
          );
          return Column(
            children: [
              if (header case final content?)
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    gutter,
                    AppTheme.spacing_md,
                    gutter,
                    AppTheme.spacing_sm,
                  ),
                  child: SizedBox(width: double.infinity, child: content),
                ),
              Expanded(
                child: ColoredBox(
                  color: header == null
                      ? AppTheme.of(context).background_color
                      : AppTheme.of(context).surface_container_color,
                  child: CustomScrollView(
                    key: scroll_key,
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    physics: on_refresh == null
                        ? null
                        : const BouncingScrollPhysics(
                            parent: AlwaysScrollableScrollPhysics(),
                          ),
                    slivers: [
                      if (on_refresh != null)
                        CupertinoSliverRefreshControl(onRefresh: on_refresh),
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                          gutter,
                          header == null
                              ? AppTheme.spacing_md
                              : AppTheme.spacing_sm,
                          gutter,
                          24,
                        ),
                        sliver: SliverMainAxisGroup(slivers: slivers),
                      ),
                    ],
                  ),
                ),
              ),
              if (footer case final action?)
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppTheme.of(context).surface_color,
                    border: Border(
                      top: BorderSide(
                        color: AppTheme.of(context).surface_container_color,
                      ),
                    ),
                  ),
                  child: SafeArea(
                    top: false,
                    minimum: EdgeInsets.fromLTRB(
                      gutter,
                      AppTheme.spacing_sm,
                      gutter,
                      AppTheme.spacing_sm,
                    ),
                    child: action,
                  ),
                ),
            ],
          );
        },
      ),
    ),
  );
}

class SupportSection extends StatelessWidget {
  const SupportSection({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => SliverToBoxAdapter(child: child);
}

class SupportPanel extends StatelessWidget {
  const SupportPanel({super.key, required this.child, this.color});

  final Widget child;
  final Color? color;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: AppTheme.card_insets,
    decoration: BoxDecoration(
      color: color ?? AppTheme.of(context).surface_color,
      borderRadius: AppTheme.card_border_radius,
      border: Border.all(
        color: AppTheme.of(context).surface_container_high_color,
      ),
    ),
    child: child,
  );
}

class SupportNotice extends StatelessWidget {
  const SupportNotice(this.message, {super.key, this.error = false});

  final String message;
  final bool error;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: error,
    child: Text(
      message,
      style: supportSecondaryText(
        context,
      ).copyWith(color: error ? AppTheme.of(context).error_text_color : null),
    ),
  );
}

class SupportLoading extends StatelessWidget {
  const SupportLoading({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(20),
    child: Center(
      child: Semantics(
        label: '불러오는 중',
        child: const CupertinoActivityIndicator(),
      ),
    ),
  );
}

class SupportChoice extends StatelessWidget {
  const SupportChoice({
    super.key,
    required this.label,
    required this.selected,
    required this.on_select,
  });

  final String label;
  final bool selected;
  final VoidCallback? on_select;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    child: CupertinoButton(
      minimumSize: support_button_size,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      color: selected
          ? AppTheme.of(context).primary_color
          : AppTheme.of(context).surface_color,
      borderRadius: BorderRadius.circular(AppTheme.input_radius),
      onPressed: on_select,
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: AppTheme.of(context).body_medium.copyWith(
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected
              ? AppTheme.of(context).on_primary_color
              : AppTheme.of(context).on_surface_color,
        ),
      ),
    ),
  );
}

class SupportMore extends StatelessWidget {
  const SupportMore({
    super.key,
    required this.has_more,
    required this.is_loading,
    required this.error,
    required this.on_load,
  });

  final bool has_more;
  final bool is_loading;
  final Object? error;
  final VoidCallback on_load;

  @override
  Widget build(BuildContext context) {
    if (is_loading) return const SupportLoading();
    if (!has_more) return const SizedBox.shrink();
    return Column(
      children: [
        if (error case final failure?)
          SupportNotice(supportErrorText(failure), error: true),
        CupertinoButton(
          minimumSize: support_button_size,
          onPressed: on_load,
          child: Text(error == null ? '더 보기' : '다음 페이지 다시 시도'),
        ),
      ],
    );
  }
}

class SupportPrimaryAction extends StatelessWidget {
  const SupportPrimaryAction({
    super.key,
    required this.label,
    required this.on_pressed,
    this.icon,
    this.busy = false,
  });

  final String label;
  final VoidCallback? on_pressed;
  final IconData? icon;
  final bool busy;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: CupertinoButton.filled(
      minimumSize: support_button_size,
      borderRadius: AppTheme.input_border_radius,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      onPressed: on_pressed,
      child: busy
          ? Semantics(
              liveRegion: true,
              label: '보내는 중',
              child: const CupertinoActivityIndicator(),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon case final action_icon?) ...[
                  ExcludeSemantics(child: Icon(action_icon, size: 18)),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: AppTheme.default_font_family,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
    ),
  );
}

class SupportSelector extends StatelessWidget {
  const SupportSelector({
    super.key,
    required this.value,
    required this.on_pressed,
    this.expand = false,
  });

  final String value;
  final VoidCallback? on_pressed;
  final bool expand;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: AppTheme.of(
      context,
    ).cardDecoration(radius: AppTheme.input_radius),
    child: CupertinoButton(
      minimumSize: support_button_size,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      onPressed: on_pressed,
      child: Row(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              value,
              style: AppTheme.of(context).body_medium.copyWith(
                color: on_pressed == null
                    ? AppTheme.of(context).on_surface_variant_color
                    : AppTheme.of(context).primary_dark_color,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 8),
          const ExcludeSemantics(
            child: Icon(CupertinoIcons.chevron_down, size: 14),
          ),
        ],
      ),
    ),
  );
}

Future<({SupportCategory? category})?> selectSupportCategory(
  BuildContext context, {
  required SupportCategory? selected,
  bool include_all = false,
}) => showCupertinoModalPopup<({SupportCategory? category})>(
  context: context,
  useRootNavigator: false,
  builder: (sheet_context) => CupertinoActionSheet(
    title: const Text('문의 유형'),
    actions: [
      for (final category in [if (include_all) null, ...SupportCategory.values])
        CupertinoActionSheetAction(
          isDefaultAction: selected == category,
          onPressed: () =>
              Navigator.of(sheet_context).pop((category: category)),
          child: Semantics(
            selected: selected == category,
            child: Text(category?.label ?? '전체 유형'),
          ),
        ),
    ],
    cancelButton: CupertinoActionSheetAction(
      onPressed: () => Navigator.of(sheet_context).pop(),
      child: const Text('취소'),
    ),
  ),
);

class SupportPostStatus extends StatelessWidget {
  const SupportPostStatus({super.key, required this.post});

  final SupportPost post;

  @override
  Widget build(BuildContext context) {
    final workflow = supportWorkflowLabel(post.workflow_status);
    final publication = supportPublicationLabel(post.publication_status);
    final (background, foreground) = switch (post.workflow_status) {
      'ANSWERED' => (
        AppTheme.of(context).success_container_color,
        AppTheme.of(context).success_text_color,
      ),
      'IN_REVIEW' => (
        AppTheme.of(context).info_container_color,
        AppTheme.of(context).primary_dark_color,
      ),
      _ => (
        AppTheme.of(context).surface_container_low_color,
        AppTheme.of(context).on_surface_variant_color,
      ),
    };
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 4,
      children: [
        if (workflow != null)
          DecoratedBox(
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(AppTheme.radius_md),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Text(
                workflow,
                style: AppTheme.of(context).body_small.copyWith(
                  color: foreground,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        if (publication != null)
          Text(publication, style: AppTheme.of(context).body_small),
      ],
    );
  }
}

String supportCategoryLabel(String code) =>
    SupportCategory.values
        .where((category) => category.code == code)
        .firstOrNull
        ?.label ??
    '기타 문의';

String? supportWorkflowLabel(String? status) => switch (status) {
  'RECEIVED' => '접수됨',
  'IN_REVIEW' => '검토 중',
  'ANSWERED' => '답변 완료',
  'CLOSED' => '종료',
  _ => null,
};

String? supportPublicationLabel(String? status) => switch (status) {
  'PRIVATE' => '비공개',
  'PENDING' => '공개 검토 중',
  'PUBLISHED' => '공개됨',
  'HIDDEN' => '공개 숨김',
  _ => null,
};

String supportDate(DateTime date) =>
    DateFormat('yyyy.MM.dd HH:mm').format(date.toLocal());

String supportErrorText(Object error) {
  if (error is! ApiException) return '정보를 불러오지 못했습니다. 다시 시도해 주세요.';
  return switch (error.code) {
    'SUPPORT_BOARD_DISABLED' => '현재 게시판을 이용할 수 없습니다.',
    'SUPPORT_BOARD_READ_ONLY' => '현재 문의와 추가 설명을 보낼 수 없습니다.',
    'SUPPORT_POST_NOT_FOUND' => '더 이상 이 문의를 볼 수 없습니다.',
    'SUPPORT_POST_CLOSED' => '종료된 문의에는 추가 설명을 보낼 수 없습니다.',
    'SUPPORT_AUTHOR_UNAVAILABLE' => '현재 이 작성자를 신고하거나 차단할 수 없습니다.',
    'SUPPORT_TERMS_REQUIRED' ||
    'SUPPORT_TERMS_UPDATED' => '최신 게시판 이용 규칙을 확인해 주세요.',
    'SUPPORT_WRITE_RESTRICTED' => '현재 게시판 글쓰기가 제한됐습니다.',
    'SUPPORT_CONTENT_REVIEW_REQUIRED' => '개인정보나 공개가 제한된 내용을 확인해 주세요.',
    'SUPPORT_CATEGORY_UNAVAILABLE' => error.message,
    'SUPPORT_OPERATOR_REQUIRED' => '게시판 관리 권한이 필요합니다.',
    'SUPPORT_STATE_CONFLICT' => '문의 상태가 바뀌었습니다. 최신 상태를 확인해 주세요.',
    'SUPPORT_IDEMPOTENCY_CONFLICT' => '같은 요청으로 다른 답변을 보낼 수 없습니다.',
    'VALIDATION_ERROR' => '입력한 내용을 확인하고 다시 시도해 주세요.',
    'IDEMPOTENCY_CONFLICT' => '요청이 겹쳤습니다. 다시 보내 주세요.',
    'UNAUTHORIZED' => '다시 로그인해 주세요.',
    'PROFILE_SETUP_REQUIRED' => '가입 프로필을 먼저 완료해 주세요.',
    'ACCOUNT_DELETION_IN_PROGRESS' => '회원 탈퇴가 처리 중입니다.',
    'NETWORK_ERROR' => '네트워크 연결을 확인해 주세요.',
    'TIMEOUT_ERROR' => '응답이 지연됐습니다. 잠시 후 다시 시도해 주세요.',
    _ =>
      error.statusCode == 429
          ? error.retry_after_seconds == null
                ? '요청이 많습니다. 잠시 후 다시 시도해 주세요.'
                : '${error.retry_after_seconds}초 후 다시 시도해 주세요.'
          : '요청을 처리하지 못했습니다. 다시 시도해 주세요.',
  };
}

Future<bool> confirmSupportAction(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
  bool destructive = false,
}) async =>
    await showCupertinoDialog<bool>(
      context: context,
      useRootNavigator: false,
      builder: (dialog_context) => CupertinoAlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(dialog_context).pop(false),
            child: const Text('취소'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: destructive,
            onPressed: () => Navigator.of(dialog_context).pop(true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;

class SupportPostTile extends StatelessWidget {
  const SupportPostTile({
    super.key,
    required this.post,
    required this.mine,
    required this.first,
    required this.last,
    required this.open,
  });

  final SupportPost post;
  final bool mine;
  final bool first;
  final bool last;
  final VoidCallback open;

  @override
  Widget build(BuildContext context) {
    final date = mine ? post.created_at : post.published_at;
    final reply_at = mine ? post.last_developer_reply_at : null;
    final radius = BorderRadius.vertical(
      top: first ? const Radius.circular(AppTheme.card_radius) : Radius.zero,
      bottom: last ? const Radius.circular(AppTheme.card_radius) : Radius.zero,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppTheme.of(context).surface_color,
        borderRadius: radius,
      ),
      child: Column(
        children: [
          CupertinoButton(
            minimumSize: support_button_size,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            borderRadius: radius,
            onPressed: open,
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        supportCategoryLabel(post.category),
                        style: AppTheme.of(context).body_small.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppTheme.of(context).primary_dark_color,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        post.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.of(context).body_large.copyWith(
                          fontWeight: FontWeight.w700,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          if (!mine)
                            Text('익명', style: AppTheme.of(context).body_small),
                          if (date != null)
                            Text(
                              DateFormat('yyyy.MM.dd').format(date.toLocal()),
                              style: AppTheme.of(context).body_small,
                            ),
                          if (mine) SupportPostStatus(post: post),
                        ],
                      ),
                      if (reply_at != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          '최근 답변 ${supportDate(reply_at)}',
                          style: AppTheme.of(context).body_small,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                ExcludeSemantics(
                  child: Icon(
                    CupertinoIcons.chevron_right,
                    size: 14,
                    color: AppTheme.of(context).outline_color,
                  ),
                ),
              ],
            ),
          ),
          if (!last)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: SizedBox(
                height: 1,
                width: double.infinity,
                child: ColoredBox(
                  color: AppTheme.of(context).surface_container_color,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ignore_for_file: constant_identifier_names, non_constant_identifier_names

import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../domain/support_board.dart';

const support_button_size = Size(48, 48);
const support_secondary_text = TextStyle(
  color: AppTheme.on_surface_variant_color,
  fontSize: 14,
  height: 1.5,
);

class SupportScaffold extends StatelessWidget {
  const SupportScaffold({
    super.key,
    required this.title,
    required this.slivers,
    this.on_back,
    this.on_refresh,
  });

  final String title;
  final List<Widget> slivers;
  final VoidCallback? on_back;
  final Future<void> Function()? on_refresh;

  @override
  Widget build(BuildContext context) => CupertinoPageScaffold(
    backgroundColor: AppTheme.background_color,
    navigationBar: CupertinoNavigationBar(
      transitionBetweenRoutes: false,
      leading: on_back == null
          ? null
          : CupertinoNavigationBarBackButton(onPressed: on_back),
      middle: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTheme.heading_small,
      ),
    ),
    child: SafeArea(
      child: CustomScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        physics: on_refresh == null
            ? null
            : const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
        slivers: [
          if (on_refresh != null)
            CupertinoSliverRefreshControl(onRefresh: on_refresh),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            sliver: SliverMainAxisGroup(slivers: slivers),
          ),
        ],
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
  const SupportPanel({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: AppTheme.cardDecoration(),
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
      style: support_secondary_text.copyWith(
        color: error ? AppTheme.error_text_color : null,
      ),
    ),
  );
}

class SupportLoading extends StatelessWidget {
  const SupportLoading({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.all(20),
    child: Center(child: CupertinoActivityIndicator()),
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
      color: selected ? AppTheme.primary_color : AppTheme.surface_color,
      borderRadius: BorderRadius.circular(AppTheme.input_radius),
      onPressed: on_select,
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: AppTheme.body_medium.copyWith(
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected ? AppTheme.surface_color : AppTheme.on_surface_color,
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
  const SupportPostTile({super.key, required this.post, required this.open});

  final SupportPost post;
  final VoidCallback open;

  @override
  Widget build(BuildContext context) {
    final date = post.created_at ?? post.published_at;
    final workflow = supportWorkflowLabel(post.workflow_status);
    final publication = supportPublicationLabel(post.publication_status);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: DecoratedBox(
        decoration: AppTheme.cardDecoration(),
        child: CupertinoButton(
          minimumSize: support_button_size,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          onPressed: open,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      supportCategoryLabel(post.category),
                      style: AppTheme.body_medium.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primary_dark_color,
                      ),
                    ),
                    Text(
                      post.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.body_large.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        if (workflow != null) SupportNotice(workflow),
                        if (publication != null) SupportNotice(publication),
                        if (workflow == null) const SupportNotice('익명'),
                        if (date != null) SupportNotice(supportDate(date)),
                      ],
                    ),
                    if (post.last_developer_reply_at case final reply_at?)
                      SupportNotice('최근 답변 ${supportDate(reply_at)}'),
                  ],
                ),
              ),
              const ExcludeSemantics(
                child: Icon(CupertinoIcons.chevron_right, size: 16),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

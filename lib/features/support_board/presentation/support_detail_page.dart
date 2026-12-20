// ignore_for_file: non_constant_identifier_names

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/privacy_policy.dart';
import '../application/support_board_providers.dart';
import '../domain/support_board.dart';
import 'support_board_widgets.dart';
import 'support_compose_page.dart';

class SupportDetailPage extends ConsumerStatefulWidget {
  const SupportDetailPage({
    super.key,
    required this.post_id,
    required this.launch_external,
    this.submitted = false,
    this.focus_reply_id,
    this.on_back,
  });

  final String post_id;
  final ExternalPageLauncher launch_external;
  final bool submitted;
  final String? focus_reply_id;
  final VoidCallback? on_back;

  @override
  ConsumerState<SupportDetailPage> createState() => _SupportDetailPageState();
}

class _SupportDetailPageState extends ConsumerState<SupportDetailPage> {
  bool _busy = false;
  String? _feedback;
  Object? _error;
  bool _show_full_thread = false;

  SupportThreadTarget get _thread_target =>
      (post_id: widget.post_id, focus_reply_id: widget.focus_reply_id);

  Future<void> _composeReply() async {
    if (_busy) return;
    _busy = true;
    final result = await Navigator.of(context).push<String>(
      CupertinoPageRoute(
        builder: (_) => SupportComposePage(
          post_id: widget.post_id,
          launch_external: widget.launch_external,
        ),
      ),
    );
    _busy = false;
    if (!mounted || result == null) return;
    setState(() {
      _feedback = '추가 설명을 보냈어요.';
      _error = null;
    });
    ref.invalidate(supportPostsProvider);
    await ref.read(supportThreadProvider(_thread_target).notifier).refresh();
  }

  Future<void> _report(SupportReportTarget target, {String? reply_id}) async {
    if (_busy) return;
    final account_id = ref.read(supportAccountProvider);
    setState(() => _busy = true);
    final reason = await showCupertinoModalPopup<SupportReportReason>(
      context: context,
      useRootNavigator: false,
      builder: (sheet_context) => CupertinoActionSheet(
        title: Text(target.label),
        message: const Text('신고 사유를 선택해 주세요.'),
        actions: [
          for (final reason in SupportReportReason.values)
            CupertinoActionSheetAction(
              onPressed: () => Navigator.of(sheet_context).pop(reason),
              child: Text(reason.label),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.of(sheet_context).pop(),
          child: const Text('취소'),
        ),
      ),
    );
    if (!mounted || account_id != ref.read(supportAccountProvider)) return;
    setState(() => _busy = false);
    if (reason == null) return;

    await _perform(
      (repository) =>
          repository.report(widget.post_id, target, reason, reply_id: reply_id),
      feedback: '신고가 접수됐어요.',
    );
  }

  Future<void> _confirmRemoval({required bool block}) async {
    if (_busy) return;
    final account_id = ref.read(supportAccountProvider);
    setState(() => _busy = true);
    final confirmed = await confirmSupportAction(
      context,
      title: block ? '이 작성자의 글을 숨길까요?' : '이 문의를 삭제할까요?',
      message: block
          ? '이 작성자의 공개 글은 나에게 표시되지 않습니다. 설정의 게시판 차단 관리에서 해제할 수 있습니다.'
          : '글과 답변이 게시판과 내 문의에서 사라집니다.',
      action: block ? '숨기기' : '삭제',
      destructive: !block,
    );
    if (!mounted || account_id != ref.read(supportAccountProvider)) return;
    setState(() => _busy = false);
    if (!confirmed) return;

    await _perform(
      (repository) => block
          ? repository.blockAuthor(widget.post_id)
          : repository.withdraw(widget.post_id),
      close: true,
    );
  }

  Future<void> _perform(
    Future<void> Function(SupportBoardRepository repository) action, {
    String? feedback,
    bool close = false,
  }) async {
    setState(() {
      _busy = true;
      _feedback = null;
      _error = null;
    });
    try {
      await action(ref.read(supportRepositoryProvider));
      if (!mounted) return;
      if (close) {
        ref.invalidate(supportPostsProvider);
        final on_back = widget.on_back;
        if (on_back == null) {
          Navigator.of(context).pop();
        } else {
          on_back();
        }
      } else {
        setState(() => _feedback = feedback);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error);
      if (error is ApiException) {
        if (error.code == 'SUPPORT_BOARD_DISABLED') {
          ref.invalidate(supportCapabilitiesProvider);
        }
        if (error.statusCode == 404 ||
            error.code == 'SUPPORT_AUTHOR_UNAVAILABLE') {
          ref.invalidate(supportPostsProvider);
          await ref
              .read(supportThreadProvider(_thread_target).notifier)
              .refresh(clear: error.statusCode == 404);
        }
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _showPostActions(SupportDetail detail) async {
    final action = await showCupertinoModalPopup<_PostAction>(
      context: context,
      useRootNavigator: false,
      builder: (sheet_context) => CupertinoActionSheet(
        actions: [
          for (final action in [
            if (detail.is_mine) _PostAction.withdraw,
            if (AppConstants.support_board_moderation_enabled) ...[
              if (detail.can_report) _PostAction.reportPost,
              if (detail.can_report_author) _PostAction.reportAuthor,
              if (detail.can_block_author) _PostAction.blockAuthor,
            ],
          ])
            CupertinoActionSheetAction(
              isDestructiveAction: action == _PostAction.withdraw,
              onPressed: () => Navigator.of(sheet_context).pop(action),
              child: Text(action.label),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.of(sheet_context).pop(),
          child: const Text('취소'),
        ),
      ),
    );
    if (!mounted || action == null) return;
    await switch (action) {
      _PostAction.withdraw => _confirmRemoval(block: false),
      _PostAction.reportPost => _report(SupportReportTarget.post),
      _PostAction.reportAuthor => _report(SupportReportTarget.author),
      _PostAction.blockAuthor => _confirmRemoval(block: true),
    };
  }

  @override
  Widget build(BuildContext context) {
    final capability = ref.watch(supportCapabilitiesProvider);
    final mode = capability.asData?.value.mode;
    final provider = supportThreadProvider(_thread_target);
    final thread =
        mode == SupportBoardMode.open || mode == SupportBoardMode.readOnly
        ? ref.watch(provider)
        : null;
    if (thread != null) {
      ref.listen(provider, (_, next) {
        final stale_page = next.asData?.value.more_error;
        final error = next.error ?? stale_page;
        if (error is! ApiException) return;
        if (error.code == 'SUPPORT_BOARD_DISABLED') {
          ref.invalidate(supportCapabilitiesProvider);
        }
        if (error.statusCode != 404) return;
        ref.invalidate(supportPostsProvider);
        if (stale_page != null) ref.invalidate(provider);
      });
    }

    final header = thread?.asData?.value.header;
    final detail = header?.detail;
    final showing_focus = !_show_full_thread && header?.focused_reply != null;
    final can_reply =
        detail != null &&
        detail.is_mine &&
        detail.can_reply &&
        mode == SupportBoardMode.open;

    return SupportScaffold(
      title: '문의 상세',
      on_back: widget.on_back,
      scroll_key: widget.focus_reply_id == null
          ? null
          : ValueKey(showing_focus),
      trailing:
          detail != null &&
              (detail.is_mine ||
                  (AppConstants.support_board_moderation_enabled &&
                      (detail.can_report ||
                          detail.can_report_author ||
                          detail.can_block_author)))
          ? CupertinoButton(
              minimumSize: support_button_size,
              padding: EdgeInsets.zero,
              onPressed: _busy ? null : () => _showPostActions(detail),
              child: Semantics(
                label: '문의 옵션',
                child: const Icon(CupertinoIcons.ellipsis),
              ),
            )
          : null,
      footer: can_reply && !showing_focus
          ? SupportPrimaryAction(
              label: '개발자에게 추가 설명',
              icon: CupertinoIcons.reply,
              on_pressed: _busy ? null : _composeReply,
            )
          : null,
      on_refresh: thread == null
          ? null
          : () => ref.read(provider.notifier).refresh(),
      slivers: [
        if (thread == null && capability.isLoading)
          const SupportSection(child: SupportLoading())
        else if (thread == null)
          SupportSection(
            child: _DetailsUnavailable(
              error: capability.error,
              retry: capability.hasError
                  ? () => ref.invalidate(supportCapabilitiesProvider)
                  : null,
              launch_external: widget.launch_external,
            ),
          )
        else
          ...thread.when(
            loading: () => const [SupportSection(child: SupportLoading())],
            error: (error, _) => [
              SupportSection(
                child: _DetailsUnavailable(
                  error: error,
                  retry: error is ApiException && error.statusCode == 404
                      ? null
                      : () => ref.read(provider.notifier).refresh(),
                  launch_external: widget.launch_external,
                ),
              ),
            ],
            data: (feed) => showing_focus
                ? [
                    _buildFocusedReply(
                      feed.header.detail,
                      feed.header.focused_reply!,
                    ),
                  ]
                : _buildThread(
                    feed,
                    can_reply: can_reply,
                    load_more: ref.read(provider.notifier).loadMore,
                  ),
          ),
      ],
    );
  }

  Widget _buildFocusedReply(SupportDetail detail, SupportReply reply) {
    return SupportSection(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(detail.post.title, style: AppTheme.of(context).heading_small),
          const SizedBox(height: 12),
          _ReplyTile(
            key: ValueKey(reply.id),
            reply: reply,
            mine: detail.is_mine,
          ),
          _action('전체 대화 보기', () => setState(() => _show_full_thread = true)),
        ],
      ),
    );
  }

  List<Widget> _buildThread(
    SupportFeed<SupportReply, SupportThreadHeader> feed, {
    required bool can_reply,
    required VoidCallback load_more,
  }) {
    final detail = feed.header.detail;
    final closed = detail.post.workflow_status == 'CLOSED';
    return [
      SupportSection(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (feed.header.focus_unavailable)
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: SupportNotice('이 답변을 더 이상 볼 수 없어요.'),
              ),
            if (_feedback != null || widget.submitted)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Semantics(
                  liveRegion: true,
                  child: SupportPanel(
                    color: AppTheme.of(context).info_container_color,
                    child: Row(
                      children: [
                        ExcludeSemantics(
                          child: Icon(
                            CupertinoIcons.check_mark_circled,
                            color: AppTheme.of(context).primary_dark_color,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: SupportNotice(_feedback ?? '문의가 접수됐어요.'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            if (_error case final error?)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: SupportNotice(supportErrorText(error), error: true),
              ),
            _PostContent(detail: detail),
            Padding(
              padding: const EdgeInsets.only(top: 24, bottom: 12),
              child: Semantics(
                header: true,
                child: Text(
                  detail.is_mine ? '대화 내역' : '공개 답변',
                  style: AppTheme.of(context).heading_small,
                ),
              ),
            ),
            if (feed.page.items.isEmpty)
              const SupportPanel(child: SupportNotice('표시할 답변이 없습니다.')),
          ],
        ),
      ),
      SliverList.builder(
        itemCount: feed.page.items.length,
        itemBuilder: (context, index) {
          final reply = feed.page.items[index];
          return _ReplyTile(
            key: ValueKey(reply.id),
            reply: reply,
            mine: detail.is_mine,
            report:
                AppConstants.support_board_moderation_enabled &&
                    detail.can_report &&
                    reply.developer &&
                    reply.public
                ? _action(
                    '개발자 답변 신고',
                    () =>
                        _report(SupportReportTarget.reply, reply_id: reply.id),
                  )
                : null,
          );
        },
      ),
      SupportSection(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SupportMore(
              has_more: feed.page.next_cursor != null,
              is_loading: feed.loading_more,
              error: feed.more_error,
              on_load: load_more,
            ),
            if (detail.is_mine && !can_reply)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: SupportNotice(
                  closed
                      ? '종료된 문의입니다. 다른 내용은 새 문의로 보내 주세요.'
                      : '현재 추가 설명을 보낼 수 없습니다.',
                ),
              ),
          ],
        ),
      ),
    ];
  }

  Widget _action(String label, VoidCallback action) => CupertinoButton(
    minimumSize: support_button_size,
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
    onPressed: _busy ? null : action,
    child: Text(
      label,
      style: AppTheme.of(
        context,
      ).body_medium.copyWith(color: AppTheme.of(context).primary_dark_color),
    ),
  );
}

enum _PostAction {
  withdraw('문의 삭제'),
  reportPost('게시글 신고'),
  reportAuthor('작성자 신고'),
  blockAuthor('이 작성자 글 숨기기');

  const _PostAction(this.label);

  final String label;
}

class _DetailsUnavailable extends StatelessWidget {
  const _DetailsUnavailable({
    required this.error,
    required this.launch_external,
    this.retry,
  });

  final Object? error;
  final VoidCallback? retry;
  final ExternalPageLauncher launch_external;

  @override
  Widget build(BuildContext context) => SupportPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SupportNotice(
          error == null ? '현재 게시판을 이용할 수 없습니다.' : supportErrorText(error!),
          error: error != null,
        ),
        if (retry != null)
          CupertinoButton(
            minimumSize: support_button_size,
            padding: EdgeInsets.zero,
            onPressed: retry,
            child: const Text('다시 시도'),
          ),
        CupertinoButton(
          minimumSize: support_button_size,
          padding: EdgeInsets.zero,
          onPressed: () =>
              openCustomerSupport(context, launcher: launch_external),
          child: const Text('고객지원'),
        ),
      ],
    ),
  );
}

class _PostContent extends StatelessWidget {
  const _PostContent({required this.detail});

  final SupportDetail detail;

  @override
  Widget build(BuildContext context) {
    final post = detail.post;
    final date = detail.is_mine ? post.created_at : post.published_at;
    return SupportPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            supportCategoryLabel(post.category),
            style: AppTheme.of(context).body_medium.copyWith(
              color: AppTheme.of(context).primary_dark_color,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Semantics(
            header: true,
            child: Text(
              post.title,
              style: AppTheme.of(context).heading_medium.copyWith(fontSize: 22),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              SupportNotice(detail.is_mine ? '내 문의' : '익명'),
              if (date != null) SupportNotice(supportDate(date)),
            ],
          ),
          if (detail.is_mine &&
              (post.workflow_status != null ||
                  post.publication_status != null)) ...[
            const SizedBox(height: AppTheme.spacing_sm),
            SupportPostStatus(post: post),
          ],
          Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: SizedBox(
              width: double.infinity,
              height: 1,
              child: ColoredBox(
                color: AppTheme.of(context).surface_container_high_color,
              ),
            ),
          ),
          Text(detail.body, style: AppTheme.of(context).body_large),
          if (post.publication_status == 'PENDING') ...[
            const SizedBox(height: 16),
            const SupportNotice('운영자 승인 전에는 다른 사용자가 이 문의를 볼 수 없습니다.'),
          ],
        ],
      ),
    );
  }
}

class _ReplyTile extends StatelessWidget {
  const _ReplyTile({
    super.key,
    required this.reply,
    required this.mine,
    this.report,
  });

  final SupportReply reply;
  final bool mine;
  final Widget? report;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: SupportPanel(
      color: reply.developer
          ? AppTheme.of(context).info_container_color
          : AppTheme.of(context).surface_color,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ExcludeSemantics(
                child: Icon(
                  reply.developer
                      ? CupertinoIcons.chat_bubble_fill
                      : CupertinoIcons.person_crop_circle,
                  color: AppTheme.of(context).primary_dark_color,
                  size: 18,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  reply.developer ? '개발자 답변' : '내 추가 설명',
                  style: AppTheme.of(
                    context,
                  ).body_medium.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              if (mine) SupportNotice(reply.public ? '공개' : '비공개'),
              SupportNotice(supportDate(reply.created_at)),
            ],
          ),
          const SizedBox(height: AppTheme.spacing_sm),
          Text(reply.body, style: AppTheme.of(context).body_large),
          if (report != null) report!,
        ],
      ),
    ),
  );
}

// ignore_for_file: constant_identifier_names, non_constant_identifier_names

import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../application/support_board_providers.dart';
import '../domain/support_board.dart';
import 'support_board_widgets.dart';

Future<bool> _refreshAdminAccess(WidgetRef ref) async {
  try {
    final (access, capability) = await (
      ref.refresh(supportAdminAccessProvider.future),
      ref.refresh(supportCapabilitiesProvider.future),
    ).wait;
    return access && capability.mode != SupportBoardMode.off;
  } catch (_) {
    // 각 Provider의 상태로 접근 오류를 표시한다.
    return false;
  }
}

List<Widget>? _adminAccessStatus(
  AsyncValue<bool> access,
  AsyncValue<SupportCapabilities> capability,
  VoidCallback retry,
) {
  if (capability.asData?.value.mode == SupportBoardMode.off) {
    return [_AdminError(message: '현재 문의 게시판이 비활성 상태입니다.', retry: retry)];
  }
  if (access.isLoading || capability.isLoading) {
    return const [SupportSection(child: SupportLoading())];
  }
  final error = access.error ?? capability.error;
  if (error != null) {
    return [_AdminError(message: _adminErrorText(error), retry: retry)];
  }
  if (access.asData?.value != true) {
    return [_AdminError(message: '현재 계정에는 게시판 운영 권한이 없습니다.', retry: retry)];
  }
  return null;
}

String _adminErrorText(Object error) => switch (error) {
  ApiException(code: 'SUPPORT_OPERATOR_REQUIRED') => '현재 계정에는 게시판 운영 권한이 없습니다.',
  ApiException(code: 'SUPPORT_AUTHOR_UNAVAILABLE') => '문의 작성자의 계정 상태를 확인해 주세요.',
  ApiException(code: 'SUPPORT_STATE_CONFLICT') =>
    '문의 상태가 바뀌었습니다. 현재 상태를 확인해 주세요.',
  ApiException(code: 'SUPPORT_BOARD_READ_ONLY') =>
    '읽기 전용 모드에서는 승인과 답변을 할 수 없습니다.',
  ApiException(code: 'SUPPORT_IDEMPOTENCY_CONFLICT') =>
    '답변 요청이 겹쳤습니다. 다시 보내 주세요.',
  _ => supportErrorText(error),
};

class SupportAdminPage extends ConsumerStatefulWidget {
  const SupportAdminPage({super.key});

  @override
  ConsumerState<SupportAdminPage> createState() => _SupportAdminPageState();
}

class _SupportAdminPageState extends ConsumerState<SupportAdminPage> {
  bool _all = false;

  Future<void> _refresh() async {
    if (!await _refreshAdminAccess(ref) || !mounted) return;
    await ref.read(supportAdminPostsProvider(_all).notifier).refresh();
  }

  @override
  Widget build(BuildContext context) {
    final access = ref.watch(supportAdminAccessProvider);
    final capability = ref.watch(supportCapabilitiesProvider);
    final unavailable = _adminAccessStatus(access, capability, _refresh);
    if (unavailable != null) {
      return SupportScaffold(
        title: '게시판 관리',
        on_back: () => Navigator.of(context).pop(),
        on_refresh: _refresh,
        slivers: unavailable,
      );
    }

    final provider = supportAdminPostsProvider(_all);
    final posts = ref.watch(provider);
    final pager = ref.read(provider.notifier);
    ref.listen(provider, (_, next) {
      final error = next.error ?? next.asData?.value.more_error;
      if (error is ApiException &&
          (error.code == 'SUPPORT_OPERATOR_REQUIRED' ||
              error.code == 'SUPPORT_BOARD_DISABLED')) {
        unawaited(_refreshAdminAccess(ref));
      }
    });
    return SupportScaffold(
      title: '게시판 관리',
      on_back: () => Navigator.of(context).pop(),
      on_refresh: _refresh,
      slivers: [
        SupportSection(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (capability.asData?.value.mode == SupportBoardMode.readOnly)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 8),
                    child: SupportNotice('읽기 전용'),
                  ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SupportChoice(
                      label: '처리 대기',
                      selected: !_all,
                      on_select: () => setState(() => _all = false),
                    ),
                    SupportChoice(
                      label: '전체 문의',
                      selected: _all,
                      on_select: () => setState(() => _all = true),
                    ),
                    CupertinoButton(
                      minimumSize: support_button_size,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      onPressed: _refresh,
                      child: const Text('새로고침'),
                    ),
                  ],
                ),
                if (posts.asData case final data?)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: SupportNotice(
                      '불러온 문의 ${data.value.page.items.length}건',
                    ),
                  ),
              ],
            ),
          ),
        ),
        posts.when(
          data: (feed) => feed.page.items.isEmpty
              ? SupportSection(
                  child: SupportPanel(
                    child: SupportNotice(
                      _all ? '접수된 문의가 없습니다.' : '처리할 문의가 없습니다.',
                    ),
                  ),
                )
              : SliverList.builder(
                  itemCount: feed.page.items.length + 1,
                  itemBuilder: (context, index) {
                    if (index == feed.page.items.length) {
                      return SupportMore(
                        has_more: feed.page.next_cursor != null,
                        is_loading: feed.loading_more,
                        error: feed.more_error,
                        on_load: pager.loadMore,
                      );
                    }
                    final post = feed.page.items[index];
                    return _AdminPostRow(
                      key: ValueKey(post.id),
                      post: post,
                      open: () => Navigator.of(context).push(
                        CupertinoPageRoute<void>(
                          builder: (_) => _SupportAdminDetail(post_id: post.id),
                        ),
                      ),
                    );
                  },
                ),
          error: (error, _) =>
              _AdminError(message: _adminErrorText(error), retry: _refresh),
          loading: () => const SupportSection(child: SupportLoading()),
        ),
      ],
    );
  }
}

class _AdminPostRow extends StatelessWidget {
  const _AdminPostRow({super.key, required this.post, required this.open});

  final SupportPost post;
  final VoidCallback open;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: DecoratedBox(
      decoration: AppTheme.of(
        context,
      ).cardDecoration(radius: AppTheme.input_radius),
      child: CupertinoButton(
        minimumSize: support_button_size,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        onPressed: open,
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    post.title,
                    style: AppTheme.of(
                      context,
                    ).body_large.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      SupportNotice(supportCategoryLabel(post.category)),
                      SupportNotice(
                        supportPublicationLabel(post.publication_status) ??
                            '공개 상태 미확인',
                      ),
                      SupportNotice(
                        supportWorkflowLabel(post.workflow_status) ??
                            '처리 상태 미확인',
                      ),
                      if (post.created_at case final created_at?)
                        SupportNotice(supportDate(created_at)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const ExcludeSemantics(
              child: Icon(CupertinoIcons.chevron_right, size: 16),
            ),
          ],
        ),
      ),
    ),
  );
}

class _AdminError extends StatelessWidget {
  const _AdminError({required this.message, required this.retry});

  final String message;
  final VoidCallback retry;

  @override
  Widget build(BuildContext context) => SupportSection(
    child: SupportPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SupportNotice(message, error: true),
          CupertinoButton(
            minimumSize: support_button_size,
            onPressed: retry,
            child: const Text('다시 시도'),
          ),
        ],
      ),
    ),
  );
}

class _SupportAdminDetail extends ConsumerStatefulWidget {
  const _SupportAdminDetail({required this.post_id});

  final String post_id;

  @override
  ConsumerState<_SupportAdminDetail> createState() =>
      _SupportAdminDetailState();
}

class _SupportAdminDetailState extends ConsumerState<_SupportAdminDetail> {
  final _reply = TextEditingController();
  final _reply_focus = FocusNode();
  late final String? _account_id;
  bool _public = false;
  bool _busy = false;
  bool _id_copied = false;
  String? _error;
  String? _feedback;
  ({String body, bool public, String key})? _last_attempt;

  @override
  void initState() {
    super.initState();
    _account_id = ref.read(supportAccountProvider);
  }

  bool get _currentAccount =>
      mounted &&
      _account_id != null &&
      _account_id == ref.read(supportAccountProvider);

  @override
  void dispose() {
    _reply.dispose();
    _reply_focus.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    if (!await _refreshAdminAccess(ref) || !_currentAccount) return;
    await _refreshThread();
  }

  Future<void> _refreshThread() async {
    final thread = supportAdminThreadProvider(widget.post_id);
    ref.invalidate(thread);
    try {
      await ref.read(thread.future);
    } catch (_) {
      // 상세 Provider에서 불러오기 오류를 표시한다.
    }
  }

  void _clearReply() {
    _reply.clear();
    _last_attempt = null;
    _public = false;
  }

  Future<void> _copyPostId() async {
    try {
      await Clipboard.setData(ClipboardData(text: widget.post_id));
      if (_currentAccount) setState(() => _id_copied = true);
    } on PlatformException {
      if (_currentAccount) setState(() => _error = '문의 ID를 복사하지 못했습니다.');
    }
  }

  Future<void> _perform(
    Future<void> Function(SupportBoardRepository) action,
    String success, {
    bool clear_reply = false,
  }) async {
    if (_busy || !_currentAccount) return;
    setState(() {
      _busy = true;
      _error = null;
      _feedback = null;
    });
    try {
      await action(ref.read(supportRepositoryProvider));
      if (!_currentAccount) return;
      if (clear_reply) _clearReply();
      ref.invalidate(supportAdminPostsProvider);
      ref.invalidate(supportPostsProvider);
      ref.invalidate(
        supportThreadProvider((post_id: widget.post_id, focus_reply_id: null)),
      );
      setState(() => _feedback = success);
      await _refreshThread();
    } catch (error) {
      if (!_currentAccount) return;
      final code = error is ApiException ? error.code : null;
      setState(() {
        _error = _adminErrorText(error);
        if (code == 'SUPPORT_IDEMPOTENCY_CONFLICT') _last_attempt = null;
      });
      if (code == 'SUPPORT_OPERATOR_REQUIRED') {
        _clearReply();
        ref.invalidate(supportAdminPostsProvider);
        ref.invalidate(supportAdminThreadProvider(widget.post_id));
        await _refreshAdminAccess(ref);
      } else if (code == 'SUPPORT_BOARD_READ_ONLY' ||
          code == 'SUPPORT_BOARD_DISABLED') {
        await _refreshAdminAccess(ref);
      } else if (error is ApiException &&
          (error.statusCode == 404 ||
              code == 'SUPPORT_AUTHOR_UNAVAILABLE' ||
              code == 'SUPPORT_STATE_CONFLICT')) {
        await _refreshThread();
      }
    } finally {
      if (_currentAccount) setState(() => _busy = false);
    }
  }

  Future<void> _approve() async {
    if (_busy || !_currentAccount) return;
    final confirmed = await confirmSupportAction(
      context,
      title: '문의를 공개할까요?',
      message: '승인하면 제목과 본문이 공개 게시판에 표시됩니다.',
      action: '공개 승인',
    );
    if (!_currentAccount || !confirmed) return;
    await _perform(
      (repository) => repository.approvePost(widget.post_id),
      '문의가 공개됐습니다.',
    );
  }

  Future<void> _send(bool is_published) async {
    if (_busy || !_currentAccount) return;
    final body = _reply.text.trim();
    if (body.isEmpty || body.runes.length > 2000) {
      setState(() => _error = '공식 답변을 1~2,000자로 입력해 주세요.');
      _reply_focus.requestFocus();
      return;
    }
    _reply_focus.unfocus();
    final public = _public && is_published;
    if (public) {
      final confirmed = await confirmSupportAction(
        context,
        title: '답변을 공개할까요?',
        message: '게시판을 보는 모든 사용자가 이 답변을 볼 수 있습니다.',
        action: '공개 답변 보내기',
      );
      if (!_currentAccount || !confirmed || _busy) return;
    }
    final last = _last_attempt;
    final key = last != null && last.body == body && last.public == public
        ? last.key
        : const Uuid().v4();
    _last_attempt = (body: body, public: public, key: key);
    await _perform(
      (repository) => repository.sendOfficialReply(
        widget.post_id,
        body: body,
        public: public,
        request_key: key,
      ),
      '공식 답변을 보냈습니다.',
      clear_reply: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final access = ref.watch(supportAdminAccessProvider);
    final capability = ref.watch(supportCapabilitiesProvider);
    ref.listen(supportAdminAccessProvider, (_, next) {
      if (next.asData?.value == false) _clearReply();
    });
    final unavailable = _adminAccessStatus(access, capability, _refresh);
    if (unavailable != null) {
      return SupportScaffold(
        title: '문의 관리',
        on_back: () => Navigator.of(context).pop(),
        on_refresh: _refresh,
        slivers: unavailable,
      );
    }

    final provider = supportAdminThreadProvider(widget.post_id);
    final thread = ref.watch(provider);
    ref.listen(provider, (_, next) {
      final error = next.error;
      if (error is ApiException &&
          (error.code == 'SUPPORT_OPERATOR_REQUIRED' ||
              error.code == 'SUPPORT_BOARD_DISABLED')) {
        if (error.code == 'SUPPORT_OPERATOR_REQUIRED') _clearReply();
        unawaited(_refreshAdminAccess(ref));
      }
    });
    final writable = capability.asData?.value.mode == SupportBoardMode.open;
    return SupportScaffold(
      title: '문의 관리',
      on_back: () => Navigator.of(context).pop(),
      on_refresh: _refresh,
      slivers: thread.when(
        data: (value) => _content(value, writable: writable),
        error: (error, _) => [
          _AdminError(message: _adminErrorText(error), retry: _refresh),
        ],
        loading: () => const [SupportSection(child: SupportLoading())],
      ),
    );
  }

  List<Widget> _content(SupportAdminThread thread, {required bool writable}) {
    final post = thread.post;
    final is_published = post.publication_status == 'PUBLISHED';
    final can_approve = writable && post.publication_status == 'PENDING';
    final can_reply = writable && post.workflow_status != 'CLOSED';
    return [
      SupportSection(
        child: SupportPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(post.title, style: AppTheme.of(context).heading_small),
              const SizedBox(height: 12),
              _AdminMetadata(
                post: post,
                copy_id: _copyPostId,
                copied: _id_copied,
              ),
              const SizedBox(height: 12),
              Text(thread.body, style: AppTheme.of(context).body_large),
            ],
          ),
        ),
      ),
      SupportSection(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: SupportPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('문의 처리', style: AppTheme.of(context).heading_small),
                const SizedBox(height: 8),
                if (_error case final message?)
                  SupportNotice(message, error: true),
                if (_feedback case final message?)
                  Semantics(liveRegion: true, child: SupportNotice(message)),
                if (!writable)
                  const SupportNotice('읽기 전용')
                else if (can_approve)
                  CupertinoButton.tinted(
                    minimumSize: support_button_size,
                    onPressed: _busy ? null : _approve,
                    child: const Text('공개 승인'),
                  ),
                if (_busy) const SupportLoading(),
                if (can_reply)
                  _replyForm(is_published)
                else if (writable)
                  const SupportNotice('종료된 문의입니다.'),
              ],
            ),
          ),
        ),
      ),
      SupportSection(
        child: Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('대화 이력', style: AppTheme.of(context).heading_small),
              if (thread.has_older_replies)
                const SupportNotice('최근 100개를 최신순으로 표시합니다.')
              else if (thread.replies.isEmpty)
                const SupportNotice('아직 답변이나 추가 설명이 없습니다.')
              else
                SupportNotice('${thread.replies.length}개 · 최신순'),
            ],
          ),
        ),
      ),
      if (thread.replies.isNotEmpty)
        SliverList.builder(
          itemCount: thread.replies.length,
          itemBuilder: (context, index) {
            final reply = thread.replies[thread.replies.length - index - 1];
            return Padding(
              key: ValueKey(reply.id),
              padding: const EdgeInsets.only(top: 8),
              child: SupportPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        SupportNotice(reply.developer ? '공식 답변' : '작성자 추가 설명'),
                        SupportNotice(reply.public ? '게시판 공개' : '비공개'),
                        SupportNotice(supportDate(reply.created_at)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(reply.body, style: AppTheme.of(context).body_medium),
                  ],
                ),
              ),
            );
          },
        ),
    ];
  }

  Widget _replyForm(bool is_published) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SizedBox(height: 8),
      Text('공식 답변 작성', style: AppTheme.of(context).body_large),
      const SizedBox(height: 8),
      Semantics(
        label: '공식 답변 내용',
        child: CupertinoTextField(
          controller: _reply,
          focusNode: _reply_focus,
          placeholder: '답변을 입력하세요',
          placeholderStyle: AppTheme.of(context).body_large.copyWith(
            color: AppTheme.of(context).on_surface_variant_color,
          ),
          enabled: !_busy,
          keyboardType: TextInputType.multiline,
          minLines: 3,
          maxLines: 8,
          style: AppTheme.of(context).body_medium,
          padding: const EdgeInsets.all(12),
          decoration: AppTheme.of(
            context,
          ).cardDecoration(radius: AppTheme.input_radius),
          onChanged: (_) => setState(() {}),
        ),
      ),
      Padding(
        padding: const EdgeInsets.only(top: 4, bottom: 8),
        child: SupportNotice('${_reply.text.trim().runes.length}/2000'),
      ),
      if (is_published)
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            SupportChoice(
              label: '작성자만',
              selected: !_public,
              on_select: _busy ? null : () => setState(() => _public = false),
            ),
            SupportChoice(
              label: '게시판 공개',
              selected: _public,
              on_select: _busy ? null : () => setState(() => _public = true),
            ),
          ],
        )
      else
        const SupportNotice('이 답변은 문의 작성자에게만 보입니다.'),
      const SizedBox(height: 8),
      CupertinoButton.filled(
        minimumSize: support_button_size,
        onPressed: _busy ? null : () => _send(is_published),
        child: const Text('공식 답변 보내기'),
      ),
    ],
  );
}

class _AdminMetadata extends StatelessWidget {
  const _AdminMetadata({
    required this.post,
    required this.copy_id,
    required this.copied,
  });

  final SupportPost post;
  final VoidCallback copy_id;
  final bool copied;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Wrap(
        spacing: 12,
        runSpacing: 6,
        children: [
          SupportNotice('유형 ${supportCategoryLabel(post.category)}'),
          SupportNotice(
            '공개 상태 ${supportPublicationLabel(post.publication_status) ?? '미확인'}',
          ),
          SupportNotice(
            '처리 상태 ${supportWorkflowLabel(post.workflow_status) ?? '미확인'}',
          ),
          if (post.created_at case final created_at?)
            SupportNotice('접수 ${supportDate(created_at)}'),
          if (post.published_at case final published_at?)
            SupportNotice('공개 ${supportDate(published_at)}'),
        ],
      ),
      const SizedBox(height: 8),
      const SupportNotice('문의 ID'),
      SupportNotice(post.id),
      CupertinoButton(
        minimumSize: support_button_size,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        onPressed: copy_id,
        child: Text(copied ? '문의 ID 복사됨' : '문의 ID 복사'),
      ),
    ],
  );
}

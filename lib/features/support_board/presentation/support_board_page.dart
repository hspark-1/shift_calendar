// ignore_for_file: constant_identifier_names, non_constant_identifier_names

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/privacy_policy.dart';
import '../application/support_board_providers.dart';
import '../domain/support_board.dart';
import 'support_admin_page.dart';
import 'support_blocks_page.dart';
import 'support_board_widgets.dart';
import 'support_compose_page.dart';
import 'support_detail_page.dart';

class SupportBoardPage extends ConsumerStatefulWidget {
  const SupportBoardPage({
    super.key,
    required this.account_id,
    this.launch_external = launchExternalPage,
    this.open_blocks = false,
    this.initial_thread,
  });

  final String account_id;
  final ExternalPageLauncher launch_external;
  final bool open_blocks;
  final SupportThreadTarget? initial_thread;

  @override
  ConsumerState<SupportBoardPage> createState() => _SupportBoardPageState();
}

class _SupportBoardPageState extends ConsumerState<SupportBoardPage> {
  final _navigator_key = GlobalKey<NavigatorState>();
  bool _closing = false;

  @override
  Widget build(BuildContext context) {
    if (ref.watch(supportAccountProvider) != widget.account_id) {
      if (!_closing) {
        _closing = true;
        final route = ModalRoute.of(context);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (route != null && route.isActive) {
            route.navigator?.removeRoute(route);
          }
        });
      }
      return const SizedBox.shrink();
    }

    void close() => Navigator.of(context).pop();
    final initial_thread = widget.initial_thread;

    return NavigatorPopHandler<Object?>(
      onPopWithResult: (_) => _navigator_key.currentState?.maybePop(),
      child: Navigator(
        key: _navigator_key,
        onGenerateRoute: (_) => CupertinoPageRoute<void>(
          builder: (_) {
            if (initial_thread != null) {
              return SupportDetailPage(
                post_id: initial_thread.post_id,
                focus_reply_id: initial_thread.focus_reply_id,
                launch_external: widget.launch_external,
                on_back: close,
              );
            }
            if (widget.open_blocks) return SupportBlocksPage(close: close);
            return _SupportBoardHome(
              launch_external: widget.launch_external,
              close: close,
            );
          },
        ),
      ),
    );
  }
}

class _SupportBoardHome extends ConsumerStatefulWidget {
  const _SupportBoardHome({required this.launch_external, required this.close});

  final ExternalPageLauncher launch_external;
  final VoidCallback close;

  @override
  ConsumerState<_SupportBoardHome> createState() => _SupportBoardHomeState();
}

class _SupportBoardHomeState extends ConsumerState<_SupportBoardHome> {
  bool _mine = false;
  SupportCategory? _category;
  bool _navigating = false;

  void _openDetails(String post_id, {bool submitted = false}) {
    if (_navigating) return;
    _navigating = true;
    Navigator.of(context)
        .push(
          CupertinoPageRoute<void>(
            builder: (_) => SupportDetailPage(
              post_id: post_id,
              submitted: submitted,
              launch_external: widget.launch_external,
            ),
          ),
        )
        .whenComplete(() => _navigating = false);
  }

  Future<void> _openAdmin() async {
    if (_navigating) return;
    _navigating = true;
    await Navigator.of(
      context,
    ).push(CupertinoPageRoute<void>(builder: (_) => const SupportAdminPage()));
    _navigating = false;
    if (mounted) ref.invalidate(supportAdminAccessProvider);
  }

  Future<void> _compose() async {
    if (_navigating) return;
    _navigating = true;
    final post_id = await Navigator.of(context).push(
      CupertinoPageRoute<String>(
        builder: (_) =>
            SupportComposePage(launch_external: widget.launch_external),
      ),
    );
    _navigating = false;
    if (!mounted || post_id == null) return;
    setState(() {
      _mine = true;
      _category = null;
    });
    ref.invalidate(supportPostsProvider);
    _openDetails(post_id, submitted: true);
  }

  Future<void> _pickCategory() async {
    final selection = await selectSupportCategory(
      context,
      selected: _category,
      include_all: true,
    );
    if (!mounted || selection == null || selection.category == _category) {
      return;
    }
    setState(() => _category = selection.category);
  }

  Future<void> _refresh(SupportPostFilter filter) async {
    ref.invalidate(supportAdminAccessProvider);
    try {
      final current = await ref.refresh(supportCapabilitiesProvider.future);
      if (mounted &&
          current.mode != SupportBoardMode.off &&
          filter == (mine: _mine, category: _mine ? null : _category)) {
        await ref.read(supportPostsProvider(filter).notifier).refresh();
      }
    } catch (_) {
      // The capabilities provider exposes the failure in the scroll view.
    }
  }

  @override
  Widget build(BuildContext context) {
    final capability = ref.watch(supportCapabilitiesProvider);
    final current = capability.asData?.value;
    final mode = current?.mode;
    final filter = (mine: _mine, category: _mine ? null : _category);
    final board_visible =
        mode == SupportBoardMode.open || mode == SupportBoardMode.readOnly;
    final can_manage =
        board_visible &&
        ref.watch(supportAdminAccessProvider).asData?.value == true;
    final posts = board_visible
        ? ref.watch(supportPostsProvider(filter))
        : null;

    Future<void> refresh() => _refresh(filter);

    final compact = MediaQuery.sizeOf(context).height < 440;
    final header_actions = [
      if (current?.terms?.url case final url?)
        Semantics(
          link: true,
          label: compact ? '이용 규칙 보기' : null,
          child: CupertinoButton(
            minimumSize: support_button_size,
            padding: const EdgeInsets.symmetric(vertical: 8),
            onPressed: () => openExternalPage(
              context,
              url: url,
              page_name: '게시판 이용 규칙',
              launcher: widget.launch_external,
              use_root_navigator: false,
            ),
            child: compact
                ? const ExcludeSemantics(
                    child: Icon(CupertinoIcons.doc_text, size: 20),
                  )
                : Text(
                    '이용 규칙 보기',
                    style: AppTheme.of(context).body_medium.copyWith(
                      color: AppTheme.of(context).primary_dark_color,
                      decoration: TextDecoration.underline,
                    ),
                  ),
          ),
        ),
      if (can_manage)
        CupertinoButton(
          minimumSize: support_button_size,
          padding: const EdgeInsets.symmetric(vertical: 8),
          onPressed: _openAdmin,
          child: const Text('게시판 관리'),
        ),
    ];

    return SupportScaffold(
      title: '문의 게시판',
      trailing: compact && header_actions.isNotEmpty
          ? Row(mainAxisSize: MainAxisSize.min, children: header_actions)
          : null,
      on_back: widget.close,
      on_refresh: refresh,
      scroll_key: ValueKey(filter),
      footer: mode == SupportBoardMode.open
          ? SupportPrimaryAction(
              label: '문의 작성',
              icon: CupertinoIcons.square_pencil,
              on_pressed: _compose,
            )
          : null,
      header: compact && !board_visible
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!compact)
                  Padding(
                    padding: EdgeInsets.only(bottom: board_visible ? 16 : 0),
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 12,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            '문의 게시판',
                            style: AppTheme.of(context).heading_large,
                          ),
                        ),
                        if (header_actions.isNotEmpty)
                          Wrap(spacing: 12, children: header_actions),
                      ],
                    ),
                  ),
                if (board_visible) ...[
                  if (mode == SupportBoardMode.readOnly)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: SupportNotice('현재 새 문의를 작성할 수 없습니다.'),
                    ),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: _BoardTab(
                            label: '공개 게시판',
                            icon: CupertinoIcons.list_bullet,
                            selected: !_mine,
                            on_select: () => setState(() => _mine = false),
                          ),
                        ),
                        Expanded(
                          child: _BoardTab(
                            label: '내 문의',
                            icon: CupertinoIcons.person_crop_circle,
                            selected: _mine,
                            on_select: () => setState(() => _mine = true),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!_mine) ...[
                    const SizedBox(height: AppTheme.spacing_sm),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            '문의 유형',
                            style: AppTheme.of(context).body_medium,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: SupportSelector(
                            value: _category?.label ?? '전체 유형',
                            on_pressed: _pickCategory,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ],
            ),
      slivers: [
        if (!board_visible)
          SupportSection(
            child: capability.when(
              data: (_) => const _BoardEmpty(
                icon: CupertinoIcons.exclamationmark_circle,
                title: '현재 앱 내 게시판을 이용할 수 없습니다.',
              ),
              error: (error, _) => _BoardError(error: error, retry: refresh),
              loading: () => const SupportLoading(),
            ),
          )
        else
          posts!.when(
            data: (feed) => feed.page.items.isEmpty
                ? SupportSection(
                    child: _BoardEmpty(
                      icon: filter.mine
                          ? CupertinoIcons.tray
                          : CupertinoIcons.chat_bubble_2,
                      title: filter.mine
                          ? '아직 남긴 문의가 없습니다.'
                          : filter.category == null
                          ? '공개된 문의가 없습니다.'
                          : '이 유형에 공개된 문의가 없습니다.',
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
                          on_load: ref
                              .read(supportPostsProvider(filter).notifier)
                              .loadMore,
                        );
                      }
                      final post = feed.page.items[index];
                      return SupportPostTile(
                        key: ValueKey(post.id),
                        post: post,
                        mine: filter.mine,
                        first: index == 0,
                        last: index == feed.page.items.length - 1,
                        open: () => _openDetails(post.id),
                      );
                    },
                  ),
            error: (error, _) => SupportSection(
              child: _BoardError(error: error, retry: refresh),
            ),
            loading: () => const SupportSection(child: SupportLoading()),
          ),
      ],
    );
  }
}

class _BoardTab extends StatelessWidget {
  const _BoardTab({
    required this.label,
    required this.icon,
    required this.selected,
    required this.on_select,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback on_select;

  @override
  Widget build(BuildContext context) {
    final color = selected
        ? AppTheme.of(context).primary_dark_color
        : AppTheme.of(context).on_surface_variant_color;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            width: 2,
            color: selected
                ? AppTheme.of(context).primary_color
                : AppTheme.of(context).surface_container_high_color,
          ),
        ),
      ),
      child: Semantics(
        selected: selected,
        child: CupertinoButton(
          minimumSize: support_button_size,
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          onPressed: on_select,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ExcludeSemantics(child: Icon(icon, size: 18, color: color)),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: AppTheme.of(context).body_large.copyWith(
                    color: color,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BoardEmpty extends StatelessWidget {
  const _BoardEmpty({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) => SupportPanel(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Column(
        children: [
          ExcludeSemantics(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppTheme.of(context).info_container_color,
                shape: BoxShape.circle,
              ),
              child: Padding(
                padding: AppTheme.card_insets,
                child: Icon(
                  icon,
                  size: 24,
                  color: AppTheme.of(context).primary_dark_color,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppTheme.spacing_sm),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTheme.of(
              context,
            ).body_large.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    ),
  );
}

class _BoardError extends StatelessWidget {
  const _BoardError({required this.error, required this.retry});

  final Object error;
  final VoidCallback retry;

  @override
  Widget build(BuildContext context) => SupportPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SupportNotice(supportErrorText(error), error: true),
        CupertinoButton(
          minimumSize: support_button_size,
          padding: EdgeInsets.zero,
          onPressed: retry,
          child: const Text('다시 시도'),
        ),
      ],
    ),
  );
}

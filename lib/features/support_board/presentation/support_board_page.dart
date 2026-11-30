// ignore_for_file: constant_identifier_names, non_constant_identifier_names

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
  });

  final String account_id;
  final ExternalPageLauncher launch_external;
  final bool open_blocks;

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

    return NavigatorPopHandler<Object?>(
      onPopWithResult: (_) => _navigator_key.currentState?.maybePop(),
      child: Navigator(
        key: _navigator_key,
        onGenerateRoute: (_) => CupertinoPageRoute<void>(
          builder: (_) => widget.open_blocks
              ? SupportBlocksPage(close: close)
              : _SupportBoardHome(
                  launch_external: widget.launch_external,
                  close: close,
                ),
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

  @override
  Widget build(BuildContext context) {
    final capability = ref.watch(supportCapabilitiesProvider);
    final mode = capability.asData?.value.mode;
    final filter = (mine: _mine, category: _mine ? null : _category);
    final board_visible =
        mode == SupportBoardMode.open || mode == SupportBoardMode.readOnly;
    final can_manage =
        board_visible &&
        ref.watch(supportAdminAccessProvider).asData?.value == true;
    final posts = board_visible
        ? ref.watch(supportPostsProvider(filter))
        : null;

    Future<void> refresh() async {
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

    return SupportScaffold(
      title: '고객 지원',
      on_back: widget.close,
      on_refresh: refresh,
      slivers: [
        if (mode == SupportBoardMode.open || can_manage)
          SupportSection(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (mode == SupportBoardMode.open)
                    CupertinoButton.filled(
                      minimumSize: support_button_size,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      onPressed: _compose,
                      child: const Text('문의 작성'),
                    ),
                  if (can_manage)
                    CupertinoButton(
                      minimumSize: support_button_size,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      onPressed: _openAdmin,
                      child: const Text('게시판 관리'),
                    ),
                ],
              ),
            ),
          ),
        if (mode == SupportBoardMode.readOnly)
          const SupportSection(
            child: Padding(
              padding: EdgeInsets.only(bottom: 16),
              child: SupportNotice('현재 새 문의를 작성할 수 없습니다.'),
            ),
          ),
        if (!board_visible)
          SupportSection(
            child: capability.when(
              data: (_) => const SupportPanel(
                child: SupportNotice('현재 앱 내 게시판을 이용할 수 없습니다.'),
              ),
              error: (error, _) => SupportPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SupportNotice(supportErrorText(error), error: true),
                    CupertinoButton(
                      minimumSize: support_button_size,
                      onPressed: refresh,
                      padding: EdgeInsets.zero,
                      child: const Text('다시 시도'),
                    ),
                  ],
                ),
              ),
              loading: () => const SupportLoading(),
            ),
          ),
        if (board_visible) ...[
          SupportSection(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      SupportChoice(
                        label: '공개 게시판',
                        selected: !_mine,
                        on_select: () => setState(() => _mine = false),
                      ),
                      SupportChoice(
                        label: '내 문의',
                        selected: _mine,
                        on_select: () => setState(() => _mine = true),
                      ),
                    ],
                  ),
                  if (!_mine) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final category in [
                          null,
                          ...SupportCategory.values,
                        ])
                          SupportChoice(
                            label: category?.label ?? '전체',
                            selected: _category == category,
                            on_select: () =>
                                setState(() => _category = category),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          posts!.when(
            data: (feed) => feed.page.items.isEmpty
                ? SupportSection(
                    child: SupportPanel(
                      child: SupportNotice(
                        _mine ? '아직 남긴 문의가 없습니다.' : '공개된 문의가 없습니다.',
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
                          on_load: ref
                              .read(supportPostsProvider(filter).notifier)
                              .loadMore,
                        );
                      }
                      final post = feed.page.items[index];
                      return SupportPostTile(
                        key: ValueKey(post.id),
                        post: post,
                        open: () => _openDetails(post.id),
                      );
                    },
                  ),
            error: (error, _) => SupportSection(
              child: SupportPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SupportNotice(supportErrorText(error), error: true),
                    CupertinoButton(
                      minimumSize: support_button_size,
                      padding: EdgeInsets.zero,
                      onPressed: refresh,
                      child: const Text('다시 시도'),
                    ),
                  ],
                ),
              ),
            ),
            loading: () => const SupportSection(child: SupportLoading()),
          ),
        ],
      ],
    );
  }
}

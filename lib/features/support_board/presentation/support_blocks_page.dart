// ignore_for_file: non_constant_identifier_names

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../application/support_board_providers.dart';
import '../domain/support_board.dart';
import 'support_board_widgets.dart';

class SupportBlocksPage extends ConsumerStatefulWidget {
  const SupportBlocksPage({super.key, required this.close});

  final VoidCallback close;

  @override
  ConsumerState<SupportBlocksPage> createState() => _SupportBlocksPageState();
}

class _SupportBlocksPageState extends ConsumerState<SupportBlocksPage> {
  bool _busy = false;
  Object? _error;

  Future<void> _unblock(SupportBlock block) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(supportRepositoryProvider).unblock(block.id);
      if (!mounted) return;
      ref.invalidate(supportPostsProvider);
      await ref.read(supportBlocksProvider.notifier).refresh(clear: true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error);
      if (error is ApiException && error.code == 'SUPPORT_BOARD_DISABLED') {
        ref.invalidate(supportCapabilitiesProvider);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final blocks = ref.watch(supportBlocksProvider);
    final pager = ref.read(supportBlocksProvider.notifier);

    return SupportScaffold(
      title: '차단 관리',
      on_back: widget.close,
      on_refresh: pager.refresh,
      slivers: [
        const SupportSection(
          child: Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: SupportNotice('차단을 해제하면 해당 작성자의 공개 글이 다시 표시됩니다.'),
          ),
        ),
        if (_error case final error?)
          SupportSection(
            child: SupportNotice(supportErrorText(error), error: true),
          ),
        blocks.when(
          data: (feed) => feed.page.items.isEmpty
              ? const SupportSection(
                  child: SupportPanel(child: SupportNotice('차단한 작성자가 없습니다.')),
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
                    final block = feed.page.items[index];
                    return Padding(
                      key: ValueKey(block.id),
                      padding: const EdgeInsets.only(bottom: 8),
                      child: SupportPanel(
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            SupportNotice(
                              '차단 일시 ${supportDate(block.created_at)}',
                            ),
                            CupertinoButton(
                              minimumSize: support_button_size,
                              onPressed: _busy ? null : () => _unblock(block),
                              child: const Text('차단 해제'),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
          error: (error, _) => SupportSection(
            child: Column(
              children: [
                SupportNotice(supportErrorText(error), error: true),
                CupertinoButton(
                  minimumSize: support_button_size,
                  onPressed: pager.refresh,
                  child: const Text('다시 시도'),
                ),
              ],
            ),
          ),
          loading: () => const SupportSection(child: SupportLoading()),
        ),
      ],
    );
  }
}

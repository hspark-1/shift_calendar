// ignore_for_file: non_constant_identifier_names

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import '../data/dio_support_board_repository.dart';
import '../domain/support_board.dart';

final supportAccountProvider = Provider<String?>(
  (ref) => ref.watch(
    authProvider.select(
      (state) =>
          state.status == AuthStatus.authenticated &&
              !state.requires_profile_setup
          ? state.user?.id
          : null,
    ),
  ),
);

final supportRepositoryProvider = Provider.autoDispose<SupportBoardRepository>((
  ref,
) {
  final account_id = ref.watch(supportAccountProvider);
  final token = CancelToken();
  ref.onDispose(token.cancel);
  ref.listen(supportAccountProvider, (_, next) {
    if (next != account_id) token.cancel();
  });
  if (account_id == null) token.cancel();
  return DioSupportBoardRepository(ref.watch(dioProvider), token);
});

final supportCapabilitiesProvider =
    FutureProvider.autoDispose<SupportCapabilities>((ref) async {
      final repository = ref.watch(supportRepositoryProvider);
      try {
        return await repository.getCapabilities();
      } on ApiException catch (error) {
        if (error.statusCode == 404) {
          return (mode: SupportBoardMode.off, terms: null);
        }
        rethrow;
      }
    });

final supportAdminAccessProvider = FutureProvider.autoDispose<bool>(
  (ref) => ref.watch(supportRepositoryProvider).canManage(),
);

final supportAdminPostsProvider = StateNotifierProvider.autoDispose
    .family<
      SupportPager<SupportPost, Null>,
      AsyncValue<SupportFeed<SupportPost, Null>>,
      bool
    >((ref, all) {
      final repository = ref.watch(supportRepositoryProvider);
      return SupportPager(
        first: () async =>
            (header: null, page: await repository.getAdminPosts(all: all)),
        next: (cursor) => repository.getAdminPosts(all: all, cursor: cursor),
        identify: (post) => post.id,
      );
    });

final supportAdminThreadProvider = FutureProvider.autoDispose
    .family<SupportAdminThread, String>(
      (ref, post_id) =>
          ref.watch(supportRepositoryProvider).getAdminThread(post_id),
    );

final supportPostsProvider = StateNotifierProvider.autoDispose
    .family<
      SupportPager<SupportPost, Null>,
      AsyncValue<SupportFeed<SupportPost, Null>>,
      SupportPostFilter
    >((ref, filter) {
      final repository = ref.watch(supportRepositoryProvider);
      return SupportPager(
        first: () async =>
            (header: null, page: await repository.getPosts(filter)),
        next: (cursor) => repository.getPosts(filter, cursor: cursor),
        identify: (post) => post.id,
      );
    });

final supportThreadProvider = StateNotifierProvider.autoDispose
    .family<
      SupportPager<SupportReply, SupportThreadHeader>,
      AsyncValue<SupportFeed<SupportReply, SupportThreadHeader>>,
      SupportThreadTarget
    >((ref, target) {
      final repository = ref.watch(supportRepositoryProvider);
      return SupportPager(
        first: () async {
          final thread = await repository.getThread(
            target.post_id,
            focus_reply_id: target.focus_reply_id,
          );
          return (header: thread.header, page: thread.replies);
        },
        next: (cursor) => repository.getReplies(target.post_id, cursor),
        identify: (reply) => reply.id,
      );
    });

final supportBlocksProvider =
    StateNotifierProvider.autoDispose<
      SupportPager<SupportBlock, Null>,
      AsyncValue<SupportFeed<SupportBlock, Null>>
    >((ref) {
      final repository = ref.watch(supportRepositoryProvider);
      return SupportPager(
        first: () async => (header: null, page: await repository.getBlocks()),
        next: (cursor) => repository.getBlocks(cursor: cursor),
        identify: (block) => block.id,
      );
    });

typedef SupportFeed<T, H> = ({
  H header,
  SupportPage<T> page,
  bool loading_more,
  Object? more_error,
});

class SupportPager<T, H> extends StateNotifier<AsyncValue<SupportFeed<T, H>>> {
  SupportPager({
    required Future<({H header, SupportPage<T> page})> Function() first,
    required Future<SupportPage<T>> Function(String cursor) next,
    required String Function(T item) identify,
  }) : _first = first,
       _next = next,
       _identify = identify,
       super(const AsyncLoading()) {
    refresh();
  }

  final Future<({H header, SupportPage<T> page})> Function() _first;
  final Future<SupportPage<T>> Function(String cursor) _next;
  final String Function(T item) _identify;
  int _revision = 0;
  bool _refreshing = false;

  Future<void> refresh({bool clear = false}) async {
    final revision = ++_revision;
    _refreshing = true;
    if (clear || !state.hasValue) state = const AsyncLoading();
    try {
      final first_page = await _first();
      if (!mounted || revision != _revision) return;
      state = AsyncData((
        header: first_page.header,
        page: first_page.page,
        loading_more: false,
        more_error: null,
      ));
    } catch (error, stack) {
      if (!mounted || revision != _revision) return;
      state = AsyncError(error, stack);
    } finally {
      if (revision == _revision) _refreshing = false;
    }
  }

  Future<void> loadMore() async {
    final feed = state.asData?.value;
    final cursor = feed?.page.next_cursor;
    if (feed == null || cursor == null || feed.loading_more || _refreshing) {
      return;
    }
    final revision = _revision;
    state = AsyncData((
      header: feed.header,
      page: feed.page,
      loading_more: true,
      more_error: null,
    ));
    try {
      final more = await _next(cursor);
      if (!mounted || revision != _revision) return;
      final seen = feed.page.items.map(_identify).toSet();
      state = AsyncData((
        header: feed.header,
        page: (
          items: List.unmodifiable([
            ...feed.page.items,
            ...more.items.where((item) => seen.add(_identify(item))),
          ]),
          next_cursor: more.next_cursor == cursor ? null : more.next_cursor,
        ),
        loading_more: false,
        more_error: null,
      ));
    } catch (error) {
      if (!mounted || revision != _revision) return;
      state = AsyncData((
        header: feed.header,
        page: feed.page,
        loading_more: false,
        more_error: error,
      ));
    }
  }
}

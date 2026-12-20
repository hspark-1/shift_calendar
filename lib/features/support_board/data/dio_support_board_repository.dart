// ignore_for_file: non_constant_identifier_names

import 'package:dio/dio.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_error_handler.dart';
import '../../../core/network/api_exception.dart';
import '../domain/support_board.dart';

class DioSupportBoardRepository implements SupportBoardRepository {
  const DioSupportBoardRepository(this._dio, this._cancel_token);

  final Dio _dio;
  final CancelToken _cancel_token;

  static const _base = ApiConstants.support_board;
  static const _posts = '$_base/posts';
  static const _admin = '$_base/admin';
  static const _blocks = '$_base/blocks';

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, dynamic>? query,
    Map<String, dynamic>? body,
    String? request_key,
  }) async {
    try {
      final response = await _dio.request<dynamic>(
        path,
        data: body,
        queryParameters: query,
        cancelToken: _cancel_token,
        options: Options(
          method: method,
          headers: request_key == null
              ? null
              : {'Idempotency-Key': request_key},
        ),
      );
      final envelope = response.data;
      if (envelope is Map<String, dynamic> &&
          envelope['success'] == true &&
          envelope['data'] is Map<String, dynamic>) {
        return envelope['data'] as Map<String, dynamic>;
      }
      throw const FormatException('Invalid support board response');
    } on DioException catch (error) {
      final failure = handleApiError(error);
      final response_data = error.response?.data;
      final fields = response_data is Map ? response_data['errors'] : null;
      final category = body?['category'] ?? query?['category'];
      if (category == SupportCategory.other.code &&
          failure is ApiException &&
          failure.statusCode == 400 &&
          failure.code == 'VALIDATION_ERROR' &&
          fields is List &&
          fields.any((field) => field is Map && field['field'] == 'category')) {
        throw ApiException(
          code: 'SUPPORT_CATEGORY_UNAVAILABLE',
          message: '기타 문의는 아직 이용할 수 없습니다.',
          statusCode: failure.statusCode,
          request_id: failure.request_id,
        );
      }
      throw failure;
    }
  }

  @override
  Future<SupportCapabilities> getCapabilities() async {
    final data = await _request('GET', '$_base/capabilities');
    final mode = switch (data['mode']) {
      'OPEN' => SupportBoardMode.open,
      'READ_ONLY' => SupportBoardMode.readOnly,
      _ => SupportBoardMode.off,
    };
    final terms_data = data['terms'] as Map<String, dynamic>?;
    if (mode == SupportBoardMode.off || terms_data == null) {
      return (mode: mode, terms: null);
    }
    final url = Uri.tryParse(terms_data['url'] as String);
    if (url == null ||
        url.scheme != 'https' ||
        url.host.isEmpty ||
        url.userInfo.isNotEmpty) {
      throw const FormatException('Invalid support board terms link');
    }
    return (
      mode: mode,
      terms: (
        version: terms_data['version'] as String,
        url: url,
        accepted: terms_data['accepted'] == true,
      ),
    );
  }

  @override
  Future<bool> canManage() async {
    try {
      final data = await _request('GET', '$_admin/access');
      return data['can_manage'] == true;
    } on ApiException catch (error) {
      if (error.statusCode == 404 || error.statusCode == 403) return false;
      rethrow;
    }
  }

  @override
  Future<SupportPage<SupportPost>> getAdminPosts({
    required bool all,
    String? cursor,
  }) async {
    final data = await _request(
      'GET',
      '$_admin/posts',
      query: {
        'scope': all ? 'all' : 'queue',
        if (cursor != null) 'cursor': cursor,
      },
    );
    return _page(data, _post);
  }

  @override
  Future<SupportAdminThread> getAdminThread(String post_id) async {
    final data = await _request('GET', '$_admin/posts/$post_id');
    final post = data['post'] as Map<String, dynamic>;
    return (
      post: _post(post),
      body: post['body'] as String,
      replies: List<SupportReply>.unmodifiable(
        (data['replies'] as List).cast<Map<String, dynamic>>().map(_reply),
      ),
      has_older_replies: data['has_older_replies'] == true,
    );
  }

  @override
  Future<void> approvePost(String post_id) async {
    await _request('POST', '$_admin/posts/$post_id/approve');
  }

  @override
  Future<void> sendOfficialReply(
    String post_id, {
    required String body,
    required bool public,
    required String request_key,
  }) async {
    await _request(
      'POST',
      '$_admin/posts/$post_id/replies',
      body: {'body': body, 'audience': public ? 'BOARD' : 'OWNER_ONLY'},
      request_key: request_key,
    );
  }

  @override
  Future<void> acceptTerms(String version) async {
    await _request(
      'POST',
      '$_base/terms-acceptances',
      body: {'version': version},
    );
  }

  @override
  Future<SupportPage<SupportPost>> getPosts(
    SupportPostFilter filter, {
    String? cursor,
  }) async {
    final data = await _request(
      'GET',
      _posts,
      query: {
        'scope': filter.mine ? 'mine' : 'board',
        if (filter.category != null) 'category': filter.category!.code,
        if (cursor != null) 'cursor': cursor,
      },
    );
    return _page(data, _post);
  }

  @override
  Future<SupportThread> getThread(
    String post_id, {
    String? focus_reply_id,
  }) async {
    final data = await _request(
      'GET',
      '$_posts/$post_id',
      query: focus_reply_id == null ? null : {'focus_reply_id': focus_reply_id},
    );
    final focused_reply = data['focused_reply'] as Map<String, dynamic>?;
    return (
      header: (
        detail: (
          post: _post(data),
          body: data['body'] as String,
          is_mine: data['is_mine'] == true,
          can_reply: data['can_reply'] == true,
          can_report: data['can_report'] == true,
          can_report_author: data['can_report_author'] == true,
          can_block_author: data['can_block_author'] == true,
        ),
        focused_reply: focused_reply == null ? null : _reply(focused_reply),
        focus_unavailable:
            data.containsKey('focused_reply') && focused_reply == null,
      ),
      replies: _page(data['replies'] as Map<String, dynamic>, _reply),
    );
  }

  @override
  Future<SupportPage<SupportReply>> getReplies(
    String post_id,
    String cursor,
  ) async {
    final data = await _request(
      'GET',
      '$_posts/$post_id/replies',
      query: {'cursor': cursor},
    );
    return _page(data, _reply);
  }

  @override
  Future<String> createPost(SupportDraft draft, String request_key) async {
    final data = await _request(
      'POST',
      _posts,
      body: {
        'category': draft.category.code,
        'title': draft.title,
        'body': draft.body,
        'audience': draft.publish ? 'BOARD' : 'PRIVATE',
      },
      request_key: request_key,
    );
    return data['post_id'] as String;
  }

  @override
  Future<void> addReply(String post_id, String body, String request_key) async {
    await _request(
      'POST',
      '$_posts/$post_id/replies',
      body: {'body': body},
      request_key: request_key,
    );
  }

  @override
  Future<void> withdraw(String post_id) async {
    await _request('DELETE', '$_posts/$post_id');
  }

  @override
  Future<void> report(
    String post_id,
    SupportReportTarget target,
    SupportReportReason reason, {
    String? reply_id,
  }) async {
    await _request(
      'POST',
      '$_posts/$post_id/reports',
      body: {
        'target': target.code,
        'reason': reason.code,
        if (reply_id != null) 'reply_id': reply_id,
      },
    );
  }

  @override
  Future<void> blockAuthor(String post_id) async {
    await _request('POST', _blocks, body: {'post_id': post_id});
  }

  @override
  Future<SupportPage<SupportBlock>> getBlocks({String? cursor}) async {
    final data = await _request(
      'GET',
      _blocks,
      query: {if (cursor != null) 'cursor': cursor},
    );
    return _page(
      data,
      (item) => (
        id: item['block_id'] as String,
        created_at: _date(item, 'created_at')!,
      ),
    );
  }

  @override
  Future<void> unblock(String block_id) async {
    await _request('DELETE', '$_blocks/$block_id');
  }

  static SupportPage<T> _page<T>(
    Map<String, dynamic> data,
    T Function(Map<String, dynamic>) parse,
  ) => (
    items: List.unmodifiable(
      (data['items'] as List).cast<Map<String, dynamic>>().map(parse),
    ),
    next_cursor: data['next_cursor'] as String?,
  );

  static SupportPost _post(Map<String, dynamic> data) => (
    id: data['post_id'] as String,
    title: data['title'] as String,
    category: data['category'] as String,
    publication_status: data['publication_status'] as String?,
    workflow_status: data['workflow_status'] as String?,
    created_at: _date(data, 'created_at'),
    published_at: _date(data, 'published_at'),
    last_developer_reply_at: _date(data, 'last_developer_reply_at'),
  );

  static SupportReply _reply(Map<String, dynamic> data) => (
    id: data['reply_id'] as String,
    developer: data['author_kind'] == 'DEVELOPER',
    public: data['audience'] == 'BOARD' || !data.containsKey('audience'),
    body: data['body'] as String,
    created_at: _date(data, 'created_at')!,
  );

  static DateTime? _date(Map<String, dynamic> data, String key) {
    final value = data[key] as String?;
    return value == null ? null : DateTime.parse(value);
  }
}

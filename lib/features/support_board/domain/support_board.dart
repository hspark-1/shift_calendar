// ignore_for_file: non_constant_identifier_names

enum SupportBoardMode { off, readOnly, open }

enum SupportCategory {
  bug('BUG_REPORT', '오류 접수'),
  question('USAGE_QUESTION', '기능 문의'),
  feature('FEATURE_REQUEST', '신규 기능 요청'),
  other('OTHER', '기타');

  const SupportCategory(this.code, this.label);

  final String code;
  final String label;
}

enum SupportReportTarget {
  post('POST', '게시글 신고'),
  author('AUTHOR', '작성자 신고'),
  reply('OFFICIAL_REPLY', '개발자 답변 신고');

  const SupportReportTarget(this.code, this.label);

  final String code;
  final String label;
}

enum SupportReportReason {
  spam('SPAM', '스팸'),
  abuse('ABUSE', '부적절한 내용이나 괴롭힘'),
  personalInformation('PERSONAL_INFORMATION', '개인정보 노출'),
  other('OTHER', '기타');

  const SupportReportReason(this.code, this.label);

  final String code;
  final String label;
}

typedef SupportTerms = ({String version, Uri url, bool accepted});
typedef SupportCapabilities = ({SupportBoardMode mode, SupportTerms? terms});
typedef SupportPage<T> = ({List<T> items, String? next_cursor});
typedef SupportPostFilter = ({bool mine, SupportCategory? category});

typedef SupportPost = ({
  String id,
  String title,
  String category,
  String? publication_status,
  String? workflow_status,
  DateTime? created_at,
  DateTime? published_at,
  DateTime? last_developer_reply_at,
});

typedef SupportDetail = ({
  SupportPost post,
  String body,
  bool is_mine,
  bool can_reply,
  bool can_report,
  bool can_report_author,
  bool can_block_author,
});

typedef SupportReply = ({
  String id,
  bool developer,
  bool public,
  String body,
  DateTime created_at,
});

typedef SupportBlock = ({String id, DateTime created_at});
typedef SupportThreadTarget = ({String post_id, String? focus_reply_id});
typedef SupportThreadHeader = ({
  SupportDetail detail,
  SupportReply? focused_reply,
  bool focus_unavailable,
});
typedef SupportThread = ({
  SupportThreadHeader header,
  SupportPage<SupportReply> replies,
});

typedef SupportAdminThread = ({
  SupportPost post,
  String body,
  List<SupportReply> replies,
  bool has_older_replies,
});

typedef SupportDraft = ({
  SupportCategory category,
  String title,
  String body,
  bool publish,
});

abstract interface class SupportBoardRepository {
  Future<SupportCapabilities> getCapabilities();
  Future<bool> canManage();
  Future<SupportPage<SupportPost>> getAdminPosts({
    required bool all,
    String? cursor,
  });
  Future<SupportAdminThread> getAdminThread(String post_id);
  Future<void> approvePost(String post_id);
  Future<void> sendOfficialReply(
    String post_id, {
    required String body,
    required bool public,
    required String request_key,
  });
  Future<void> acceptTerms(String version);
  Future<SupportPage<SupportPost>> getPosts(
    SupportPostFilter filter, {
    String? cursor,
  });
  Future<SupportThread> getThread(String post_id, {String? focus_reply_id});
  Future<SupportPage<SupportReply>> getReplies(String post_id, String cursor);
  Future<String> createPost(SupportDraft draft, String request_key);
  Future<void> addReply(String post_id, String body, String request_key);
  Future<void> withdraw(String post_id);
  Future<void> report(
    String post_id,
    SupportReportTarget target,
    SupportReportReason reason, {
    String? reply_id,
  });
  Future<void> blockAuthor(String post_id);
  Future<SupportPage<SupportBlock>> getBlocks({String? cursor});
  Future<void> unblock(String block_id);
}

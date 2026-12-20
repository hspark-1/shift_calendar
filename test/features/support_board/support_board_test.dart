// ignore_for_file: non_constant_identifier_names

import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_mate/core/constants/app_constants.dart';
import 'package:shift_mate/core/network/api_client.dart';
import 'package:shift_mate/core/push/push_providers.dart';
import 'package:shift_mate/core/utils/privacy_policy.dart';
import 'package:shift_mate/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:shift_mate/features/auth/domain/entities/user.dart';
import 'package:shift_mate/features/auth/presentation/pages/settings_page.dart';
import 'package:shift_mate/features/auth/presentation/providers/auth_provider.dart';
import 'package:shift_mate/features/friend/presentation/pages/notification_page.dart';
import 'package:shift_mate/features/support_board/presentation/support_board_page.dart';
import 'package:shift_mate/features/support_board/presentation/support_board_widgets.dart';

const _base = '/support-board';
const _post = '00000000-0000-4000-8000-000000000001';
const _reply = '00000000-0000-4000-8000-000000000002';
const _block = '00000000-0000-4000-8000-000000000003';
const _time = '2026-11-30T10:00:00.000Z';

class _AuthRepository implements AuthRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Auth extends AuthNotifier {
  _Auth(Ref ref) : super(_AuthRepository(), ref) {
    switchAccount('first-user');
  }

  void switchAccount(String id) {
    state = AuthState(
      status: AuthStatus.authenticated,
      user: User(id: id, email: 'user@example.com', name: '테스트'),
    );
  }
}

class _Server {
  _Server() {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) async {
          requests.add(request);
          try {
            final deferred = defer?.call(request);
            final response = deferred == null
                ? respond(request)
                : await deferred;
            if (response.statusCode! >= 400) {
              handler.reject(
                DioException.badResponse(
                  statusCode: response.statusCode!,
                  requestOptions: request,
                  response: response,
                ),
              );
            } else {
              handler.resolve(response);
            }
          } on DioException catch (error) {
            handler.reject(error);
          } catch (error, stack) {
            handler.reject(
              DioException(
                requestOptions: request,
                error: error,
                stackTrace: stack,
              ),
            );
          }
        },
      ),
    );
  }

  final dio = Dio();
  final requests = <RequestOptions>[];
  Future<Response<Object?>>? Function(RequestOptions)? defer;
  String mode = 'OPEN';
  String terms_version = 'builtin-v1';
  bool terms_accepted = true;
  bool author_active = true;
  bool next_posts = false;
  bool more_replies = false;
  bool fail_next_post = false;
  bool rate_limit_next_post = false;
  bool mine = false;
  bool withdrawn = false;
  bool blocked = false;
  bool reply_created = false;
  bool supports_other = true;
  bool admin = false;
  bool approved = false;
  bool fail_next_official_reply = false;
  bool admin_more_posts = false;
  bool supports_focus = true;
  bool focus_available = true;
  final notifications = <Map<String, dynamic>>[];
  final admin_history = <Map<String, dynamic>>[];
  final official_replies = <Map<String, dynamic>>[];
  String created_category = 'BUG_REPORT';

  Response<Object?> respond(RequestOptions request) {
    final path = request.path;
    final method = request.method;
    if (path == '/notifications') {
      return success(request, {
        'notifications': notifications,
        'pagination': {
          'page': 1,
          'limit': 20,
          'total': notifications.length,
          'total_pages': 1,
        },
      });
    }
    if (path == '$_base/capabilities') {
      if (mode == 'missing') return failure(request, 404, 'NOT_FOUND');
      return success(request, {
        'mode': mode,
        'terms': mode == 'OFF'
            ? null
            : {
                'version': terms_version,
                'url': 'https://www.shiftmate.co.kr/support-board-terms',
                'accepted': terms_accepted,
              },
      });
    }
    if (path == '$_base/admin/access') {
      return success(request, {'can_manage': admin});
    }
    if (path.startsWith('$_base/admin/posts') && !admin) {
      return failure(request, 403, 'SUPPORT_OPERATOR_REQUIRED');
    }
    if (path == '$_base/admin/posts/$_post/approve') {
      approved = true;
      return success(request, {'post_id': _post});
    }
    if (path == '$_base/admin/posts/$_post/replies') {
      if (fail_next_official_reply) {
        fail_next_official_reply = false;
        throw DioException(
          requestOptions: request,
          type: DioExceptionType.receiveTimeout,
        );
      }
      final reply_id = official_replies.isEmpty ? _reply : _block;
      official_replies.add({
        ...reply(reply_id, developer: true, public: false),
        ...(request.data as Map<String, dynamic>),
      });
      return success(request, {'reply_id': reply_id}, status: 201);
    }
    if (path == '$_base/admin/posts') {
      if (admin_more_posts &&
          request.queryParameters['cursor'] == 'admin-cursor') {
        return success(request, {
          'items': [
            {...adminPost(), 'post_id': _block, 'title': '이전 문의'},
          ],
          'next_cursor': null,
        });
      }
      return success(request, {
        'items': [
          if (official_replies.isEmpty ||
              request.queryParameters['scope'] == 'all')
            adminPost(),
        ],
        'next_cursor': admin_more_posts ? 'admin-cursor' : null,
      });
    }
    if (path == '$_base/admin/posts/$_post') {
      return success(request, {
        'post': {...adminPost(), 'body': '관리자에게만 보이는 문의 본문'},
        'replies': [...admin_history, ...official_replies],
        'has_older_replies': admin_history.length >= 100,
      });
    }
    if (path == '$_base/terms-acceptances') {
      terms_accepted = true;
      return success(request, {'version': terms_version, 'accepted': true});
    }
    if (path == '$_base/posts' && !supports_other) {
      final category = method == 'POST'
          ? (request.data as Map)['category']
          : request.queryParameters['category'];
      if (category == 'OTHER') {
        return failure(
          request,
          400,
          'VALIDATION_ERROR',
          errors: [
            {
              'field': 'category',
              'location': method == 'POST' ? 'body' : 'query',
            },
          ],
        );
      }
    }
    if (path == '$_base/posts' && method == 'POST') {
      if (fail_next_post) {
        fail_next_post = false;
        throw DioException(
          requestOptions: request,
          type: DioExceptionType.receiveTimeout,
        );
      }
      if (rate_limit_next_post) {
        rate_limit_next_post = false;
        return failure(request, 429, 'SUPPORT_RATE_LIMITED', retry_after: '3');
      }
      mine = true;
      created_category = (request.data as Map)['category'] as String;
      return success(request, {
        'post_id': _post,
        'publication_status': 'PENDING',
        'workflow_status': 'RECEIVED',
      }, status: 201);
    }
    if (path == '$_base/posts') {
      final is_mine = request.queryParameters['scope'] == 'mine';
      final cursor = request.queryParameters['cursor'];
      if (request.queryParameters['category'] == 'OTHER') {
        return success(request, {
          'items': [
            {...post(false), 'category': 'OTHER', 'title': '공개 기타 문의'},
          ],
          'next_cursor': null,
        });
      }
      return success(request, {
        'items': withdrawn || blocked || (is_mine && !mine)
            ? []
            : cursor == null
            ? [post(is_mine)]
            : [
                post(is_mine),
                {...post(is_mine), 'post_id': _reply, 'title': '두 번째 문의'},
              ],
        'next_cursor': next_posts && cursor == null ? 'posts-cursor' : null,
      });
    }
    if (path == '$_base/posts/$_post' && method == 'DELETE') {
      withdrawn = true;
      return success(request, {
        'post_id': _post,
        'publication_status': 'WITHDRAWN',
      });
    }
    if (path == '$_base/posts/$_post') {
      return success(request, {
        ...post(mine),
        'category': created_category,
        'body': '문의의 상세 내용',
        'is_mine': mine,
        'can_reply': mine && mode == 'OPEN',
        'can_report': !mine,
        'can_report_author': !mine && author_active,
        'can_block_author': !mine && author_active,
        if (supports_focus &&
            request.queryParameters['focus_reply_id'] == _block)
          'focused_reply': focus_available
              ? reply(_block, developer: true, public: false)
              : null,
        'replies': {
          'items': [
            reply(_reply, developer: true, public: !mine),
            if (reply_created && mine)
              reply(_post, developer: false, public: false),
          ],
          'next_cursor': more_replies ? 'replies-cursor' : null,
        },
      });
    }
    if (path == '$_base/posts/$_post/replies' && method == 'POST') {
      reply_created = true;
      return success(request, {
        'post_id': _post,
        'reply_id': _reply,
        'workflow_status': 'IN_REVIEW',
      }, status: 201);
    }
    if (path == '$_base/posts/$_post/replies') {
      return success(request, {
        'items': [reply(_block, developer: true, public: !mine)],
        'next_cursor': null,
      });
    }
    if (path == '$_base/posts/$_post/reports') {
      return success(request, {'report_id': _reply});
    }
    if (path == '$_base/blocks' && method == 'POST') {
      if (!author_active) {
        return failure(request, 409, 'SUPPORT_AUTHOR_UNAVAILABLE');
      }
      blocked = true;
      return success(request, {'block_id': _block, 'created_at': _time});
    }
    if (path == '$_base/blocks') {
      return success(request, {
        'items': [
          if (blocked) {'block_id': _block, 'created_at': _time},
        ],
        'next_cursor': null,
      });
    }
    if (path == '$_base/blocks/$_block') {
      blocked = false;
      return success(request, {'block_id': _block});
    }
    return failure(request, 404, 'NOT_FOUND');
  }

  Map<String, dynamic> adminPost() => {
    ...post(true),
    'title': '운영 대기 문의',
    'publication_status': approved ? 'PUBLISHED' : 'PENDING',
    'workflow_status': official_replies.isEmpty ? 'RECEIVED' : 'ANSWERED',
  };

  static Map<String, dynamic> post(bool mine) => {
    'post_id': _post,
    'category': 'BUG_REPORT',
    'title': '공유된 오류 문의',
    'author_label': '익명',
    'published_at': mine ? null : _time,
    if (mine) ...{
      'publication_status': 'PENDING',
      'workflow_status': 'ANSWERED',
      'created_at': _time,
      'last_developer_reply_at': _time,
    },
  };

  static Map<String, dynamic> reply(
    String id, {
    required bool developer,
    required bool public,
  }) => {
    'reply_id': id,
    'author_kind': developer ? 'DEVELOPER' : 'AUTHOR',
    'author_label': developer ? '개발자' : '익명',
    'body': id == _block
        ? '다음 페이지 답변'
        : developer
        ? '개발자 답변 내용'
        : '보낸 추가 설명',
    'created_at': _time,
    if (!public) 'audience': 'OWNER_ONLY',
  };

  static Response<Object?> success(
    RequestOptions request,
    Map<String, dynamic> data, {
    int status = 200,
  }) => Response<Object?>(
    requestOptions: request,
    statusCode: status,
    data: {'success': true, 'data': data, 'request_id': 'test-request'},
  );

  static Response<Object?> failure(
    RequestOptions request,
    int status,
    String code, {
    String? retry_after,
    List<Map<String, String>>? errors,
  }) => Response<Object?>(
    requestOptions: request,
    statusCode: status,
    headers: Headers.fromMap({
      if (retry_after != null) 'Retry-After': [retry_after],
    }),
    data: {
      'success': false,
      'error': {'code': code, 'message': '서버 오류'},
      if (errors != null) 'errors': errors,
      'request_id': 'test-request',
    },
  );
}

Map<String, dynamic> _supportReplyNotification({
  String? reply_id = _block,
  bool include_action = true,
}) => {
  'notification_id': _block,
  'notification_type': 'SUPPORT_REPLY',
  'title': '문의에 답변이 등록됐어요',
  'body': '문의 게시판의 ‘내 문의’에서 확인해 주세요.',
  'payload': {'post_id': _post, if (reply_id != null) 'reply_id': reply_id},
  'actions': [
    if (include_action)
      {'type': 'navigate', 'label': '답변 보기', 'route': '/support-board/reply'},
  ],
  'is_read': true,
  'read_at': _time,
  'created_at': _time,
};

Future<ProviderContainer> _launchNotifications(
  WidgetTester tester,
  _Server server,
) async {
  final container = ProviderContainer(
    overrides: [
      dioProvider.overrideWithValue(server.dio),
      authProvider.overrideWith(_Auth.new),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const CupertinoApp(home: NotificationPage()),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

Future<ProviderContainer> _launch(
  WidgetTester tester,
  _Server server, {
  ExternalPageLauncher launch_external = launchExternalPage,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(500, 1100);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final container = ProviderContainer(
    overrides: [
      // Keep the support-board mock's HTTP contract independent of push.
      pushPreferencesEnabledProvider.overrideWithValue(false),
      dioProvider.overrideWithValue(server.dio),
      authProvider.overrideWith(_Auth.new),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: CupertinoApp(
        home: SettingsPage(launch_customer_support: launch_external),
      ),
    ),
  );
  await tester.pumpAndSettle();
  expect(find.text('문의 게시판'), findsOneWidget);
  expect(find.text('고객지원'), findsOneWidget);
  expect(find.text('웹 고객 지원'), findsNothing);
  expect(find.text('고객 지원'), findsNothing);
  await _tap(tester, '문의 게시판');
  expect(find.byType(SupportBoardPage), findsOneWidget);
  expect(find.widgetWithText(CupertinoNavigationBar, '문의 게시판'), findsOneWidget);
  expect(find.text('고객 지원'), findsNothing);
  return container;
}

Future<void> _tap(WidgetTester tester, String label) async {
  final target = find.text(label);
  await tester.ensureVisible(target.last);
  await tester.pump();
  await tester.tap(target.last);
  await tester.pumpAndSettle();
}

Future<void> _back(WidgetTester tester) async {
  await tester.tap(find.byType(CupertinoNavigationBarBackButton));
  await tester.pumpAndSettle();
}

Future<void> _chooseCategory(
  WidgetTester tester,
  String selected,
  String option,
) async {
  final selector = find.widgetWithText(SupportSelector, selected);
  await tester.ensureVisible(selector);
  await tester.tap(selector);
  await tester.pumpAndSettle();
  await _tap(tester, option);
}

Future<void> _openPostActions(WidgetTester tester) async {
  await tester.tap(find.bySemanticsLabel('문의 옵션'));
  await tester.pumpAndSettle();
}

Future<void> _toggleAudience(WidgetTester tester) async {
  final audience_switch = find.byType(CupertinoSwitch);
  await tester.ensureVisible(audience_switch);
  await tester.pump();
  await tester.tap(audience_switch);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('등록 계정은 문의 게시판에서 공개 승인과 비공개 공식 답변을 처리한다', (tester) async {
    final server = _Server()
      ..admin = true
      ..fail_next_official_reply = true;
    await _launch(tester, server);
    expect(find.text('문의 작성'), findsOneWidget);
    expect(find.text('내 문의'), findsOneWidget);
    await _tap(tester, '게시판 관리');
    await _tap(tester, '운영 대기 문의');
    expect(find.text('관리자에게만 보이는 문의 본문'), findsOneWidget);
    expect(find.text('게시판 공개'), findsNothing);
    await _tap(tester, '공개 승인');
    expect(find.text('문의를 공개할까요?'), findsOneWidget);
    await _tap(tester, '공개 승인');
    expect(server.approved, isTrue);
    expect(find.text('공개 상태 공개됨'), findsOneWidget);

    tester.view.physicalSize = const Size(375, 780);
    final dispatcher = tester.binding.platformDispatcher;
    dispatcher.textScaleFactorTestValue = 2;
    addTearDown(dispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    final input = find.byType(CupertinoTextField);
    await tester.scrollUntilVisible(
      input,
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(input, '운영 공식 답변 내용');
    await _tap(tester, '공식 답변 보내기');
    expect(find.text('운영 공식 답변 내용'), findsOneWidget);
    await _tap(tester, '공식 답변 보내기');
    final replies = server.requests
        .where((request) => request.path == '$_base/admin/posts/$_post/replies')
        .toList();
    expect(replies, hasLength(2));
    expect(replies.last.data, {
      'body': '운영 공식 답변 내용',
      'audience': 'OWNER_ONLY',
    });
    expect(
      replies.last.headers['Idempotency-Key'],
      replies.first.headers['Idempotency-Key'],
    );
    expect(server.official_replies, hasLength(1));

    tester.view.physicalSize = const Size(780, 375);
    dispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(dispatcher.clearPlatformBrightnessTestValue);
    await tester.pumpAndSettle();
    await _tap(tester, '게시판 공개');
    await tester.ensureVisible(input);
    await tester.enterText(input, '게시판 공개 공식 답변');
    await tester.pumpAndSettle();
    final send = find.text('공식 답변 보내기');
    await Scrollable.ensureVisible(tester.element(send), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(send.hitTestable());
    await tester.pumpAndSettle();
    expect(find.text('답변을 공개할까요?'), findsOneWidget);
    await _tap(tester, '공개 답변 보내기');
    expect(server.official_replies, hasLength(2));
    expect(server.official_replies.last['audience'], 'BOARD');
    expect(tester.takeException(), isNull);
  });

  testWidgets('일반 계정에는 관리 메뉴가 없고 읽기 모드에서는 관리 조회만 가능하다', (tester) async {
    final server = _Server();
    await _launch(tester, server);
    expect(find.text('게시판 관리'), findsNothing);
    expect(find.text('공개 게시판'), findsOneWidget);
    expect(find.text('내 문의'), findsOneWidget);
    await _back(tester);
    server
      ..admin = true
      ..mode = 'READ_ONLY';
    await _tap(tester, '문의 게시판');
    await _tap(tester, '게시판 관리');
    await _tap(tester, '운영 대기 문의');
    expect(find.text('관리자에게만 보이는 문의 본문'), findsOneWidget);
    expect(find.text('공개 승인'), findsNothing);
    expect(find.text('공식 답변 보내기'), findsNothing);
    expect(find.text('읽기 전용'), findsOneWidget);
  });

  testWidgets('고정 헤더 아래에서 목록을 세로로 스크롤하고 탭을 눌러 전환한다', (tester) async {
    final server = _Server()..admin = true;
    server.defer = (request) {
      if (request.path != '$_base/posts' ||
          request.queryParameters['scope'] != 'board' ||
          request.queryParameters.containsKey('category')) {
        return null;
      }
      return Future.value(
        _Server.success(request, {
          'items': [
            for (var index = 0; index < 24; index++)
              {
                ..._Server.post(false),
                'post_id': 'fixture-$index',
                'title': '공개 문의 $index',
              },
          ],
          'next_cursor': null,
        }),
      );
    };
    await _launch(tester, server);
    tester.view.physicalSize = const Size(390, 780);
    await tester.pumpAndSettle();

    final viewport = find.byType(CustomScrollView);
    final scrollable = find.descendant(
      of: viewport,
      matching: find.byType(Scrollable),
    );
    final board_titles = find.text('문의 게시판');
    expect(board_titles, findsNWidgets(2));
    final fixed_items = [
      board_titles.first,
      board_titles.last,
      for (final label in ['게시판 관리', '공개 게시판', '전체 유형', '문의 작성'])
        find.text(label),
    ];
    final fixed_positions = [
      for (final item in fixed_items) tester.getTopLeft(item),
    ];
    await tester.drag(viewport, const Offset(0, -450));
    await tester.pumpAndSettle();
    expect(
      tester.state<ScrollableState>(scrollable).position.pixels,
      greaterThan(0),
    );
    for (var index = 0; index < fixed_items.length; index++) {
      expect(tester.getTopLeft(fixed_items[index]), fixed_positions[index]);
    }

    await tester.drag(viewport, const Offset(-320, 0));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(SupportSelector, '전체 유형'), findsOneWidget);
    expect(find.text('아직 남긴 문의가 없습니다.'), findsNothing);
    await _tap(tester, '내 문의');
    expect(find.text('아직 남긴 문의가 없습니다.').hitTestable(), findsOneWidget);
    expect(find.byType(SupportSelector), findsNothing);
    await tester.drag(viewport, const Offset(320, 0));
    await tester.pumpAndSettle();
    expect(find.text('아직 남긴 문의가 없습니다.').hitTestable(), findsOneWidget);
    expect(find.byType(SupportSelector), findsNothing);
    await _tap(tester, '공개 게시판');
    expect(find.text('공개 문의 0').hitTestable(), findsOneWidget);
    await _chooseCategory(tester, '전체 유형', '기타');
    expect(find.text('공개 기타 문의').hitTestable(), findsOneWidget);
    await _tap(tester, '내 문의');
    expect(find.text('아직 남긴 문의가 없습니다.').hitTestable(), findsOneWidget);
    await _tap(tester, '공개 게시판');
    expect(find.widgetWithText(SupportSelector, '기타'), findsOneWidget);
    expect(find.text('공개 기타 문의').hitTestable(), findsOneWidget);

    final requests_before = server.requests.length;
    final filter_position = tester.getTopLeft(
      find.widgetWithText(SupportSelector, '기타'),
    );
    await tester.timedDrag(
      viewport,
      const Offset(0, 320),
      const Duration(milliseconds: 320),
    );
    await tester.pumpAndSettle();
    expect(
      server.requests
          .skip(requests_before)
          .any(
            (request) =>
                request.path == '$_base/posts' &&
                request.queryParameters['category'] == 'OTHER',
          ),
      isTrue,
    );
    expect(
      tester.getTopLeft(find.widgetWithText(SupportSelector, '기타')),
      filter_position,
    );

    tester.view.physicalSize = const Size(700, 320);
    final dispatcher = tester.binding.platformDispatcher;
    dispatcher.textScaleFactorTestValue = 2;
    addTearDown(dispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    expect(find.text('문의 게시판').hitTestable(), findsOneWidget);
    expect(find.text('게시판 관리').hitTestable(), findsOneWidget);
    expect(find.bySemanticsLabel('이용 규칙 보기').hitTestable(), findsOneWidget);
    expect(tester.getSize(viewport).height, greaterThan(0));
    expect(tester.takeException(), isNull);
  });

  testWidgets('관리 목록은 범위별 커서를 쓰고 긴 대화 앞에 문의 처리 영역을 표시한다', (tester) async {
    final server = _Server()
      ..admin = true
      ..admin_more_posts = true;
    for (var index = 1; index <= 100; index++) {
      server.admin_history.add({
        ..._Server.reply('fixture-$index', developer: false, public: false),
        'body': '작성자 메시지 $index',
      });
    }
    String? copied_id;
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied_id = (call.arguments as Map)['text'] as String;
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await _launch(tester, server);
    await _tap(tester, '게시판 관리');
    expect(find.text('불러온 문의 1건'), findsOneWidget);
    await _tap(tester, '전체 문의');
    await _tap(tester, '더 보기');
    expect(find.text('불러온 문의 2건'), findsOneWidget);
    expect(find.text('이전 문의'), findsOneWidget);
    expect(server.requests.last.queryParameters, {
      'scope': 'all',
      'cursor': 'admin-cursor',
    });
    await _tap(tester, '운영 대기 문의');
    expect(find.text('공개 상태 공개 검토 중'), findsOneWidget);
    expect(find.text('처리 상태 접수됨'), findsOneWidget);
    expect(find.text(_post), findsOneWidget);
    await _tap(tester, '문의 ID 복사');
    expect(copied_id, _post);
    expect(find.text('문의 ID 복사됨'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('공식 답변 보내기')).dy,
      lessThan(tester.getTopLeft(find.text('대화 이력')).dy),
    );
    expect(find.text('최근 100개를 최신순으로 표시합니다.'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('작성자 메시지 100'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('작성자 메시지 100'), findsOneWidget);
    expect(find.text('작성자 메시지 1'), findsNothing);
  });

  testWidgets('답변 중에 운영 권한이 회수되면 본문과 초안을 닫는다', (tester) async {
    final server = _Server()..admin = true;
    await _launch(tester, server);
    await _tap(tester, '게시판 관리');
    await _tap(tester, '운영 대기 문의');
    await tester.enterText(find.byType(CupertinoTextField), '보존하면 안 되는 운영 초안');
    server.admin = false;
    await _tap(tester, '공식 답변 보내기');
    expect(find.text('현재 계정에는 게시판 운영 권한이 없습니다.'), findsOneWidget);
    expect(find.text('관리자에게만 보이는 문의 본문'), findsNothing);
    expect(find.text('보존하면 안 되는 운영 초안'), findsNothing);
    expect(server.official_replies, isEmpty);
    await _back(tester);
    await _back(tester);
    expect(find.text('게시판 관리'), findsNothing);
    expect(find.text('공개 게시판'), findsOneWidget);
  });

  testWidgets('구 서버에서도 설정에서 고객지원을 열 수 있다', (tester) async {
    final server = _Server()..mode = 'missing';
    final opened = <Uri>[];
    await _launch(
      tester,
      server,
      launch_external: (url) async {
        opened.add(url);
        return true;
      },
    );
    expect(find.text('현재 앱 내 게시판을 이용할 수 없습니다.'), findsOneWidget);
    expect(find.text('문의 작성'), findsNothing);
    expect(find.text('이용 규칙 보기'), findsNothing);
    expect(opened, isEmpty);
    expect(find.text('고객지원'), findsNothing);
    await _back(tester);
    expect(find.byType(SettingsPage), findsOneWidget);
    await _tap(tester, '고객지원');
    expect(opened, [customer_support_url]);
    expect(server.requests.map((request) => request.path), [
      '$_base/capabilities',
    ]);
  });

  testWidgets('문의 상세를 열 수 없을 때 고객지원 링크와 실패 안내를 제공한다', (tester) async {
    final server = _Server()
      ..defer = (request) => request.path == '$_base/posts/$_post'
          ? Future.value(
              _Server.failure(request, 404, 'SUPPORT_POST_NOT_FOUND'),
            )
          : null;
    final opened = <Uri>[];
    await _launch(
      tester,
      server,
      launch_external: (url) async {
        opened.add(url);
        return opened.length > 1;
      },
    );
    await _tap(tester, '공유된 오류 문의');
    expect(find.text('문의 상세'), findsOneWidget);
    expect(find.text('고객지원'), findsOneWidget);
    expect(find.text('웹 고객 지원'), findsNothing);
    await _tap(tester, '고객지원');
    expect(find.text('페이지 열기 실패'), findsOneWidget);
    expect(find.textContaining('고객지원 페이지를 열지 못했습니다.'), findsOneWidget);
    expect(
      find.textContaining(customer_support_url.toString()),
      findsOneWidget,
    );
    await _tap(tester, '확인');
    await _tap(tester, '고객지원');
    expect(opened, [customer_support_url, customer_support_url]);
    expect(find.byType(CupertinoAlertDialog), findsNothing);
  });

  testWidgets('약관에 동의하고 같은 키로 문의를 재시도한 뒤 답변과 추가 설명을 확인한다', (tester) async {
    final server = _Server()
      ..terms_accepted = false
      ..fail_next_post = true;
    final opened = <Uri>[];
    await _launch(
      tester,
      server,
      launch_external: (url) async {
        opened.add(url);
        return true;
      },
    );
    final terms_url = Uri.parse(
      'https://www.shiftmate.co.kr/support-board-terms',
    );
    await _tap(tester, '이용 규칙 보기');
    expect(opened, [terms_url]);
    expect(server.terms_accepted, isFalse);
    expect(
      server.requests.where((request) => request.method == 'POST'),
      isEmpty,
    );
    await _tap(tester, '문의 작성');
    final fields = find.byType(CupertinoTextField);
    await tester.enterText(fields.at(0), '오류 제목');
    await tester.enterText(fields.at(1), '재현 순서를 여기 적습니다.');
    await _tap(tester, '문의 보내기');
    await _tap(tester, '이용 규칙 보기');
    expect(opened, [terms_url, terms_url]);
    await _tap(tester, '동의하고 보내기');
    expect(find.text('응답이 지연됐습니다. 잠시 후 다시 시도해 주세요.'), findsOneWidget);
    expect(find.text('재현 순서를 여기 적습니다.'), findsOneWidget);
    await _tap(tester, '문의 보내기');
    expect(find.text('문의가 접수됐어요.'), findsOneWidget);
    expect(find.text('개발자 답변 내용'), findsOneWidget);
    expect(find.text('비공개'), findsOneWidget);
    final writes = server.requests
        .where(
          (request) =>
              request.path == '$_base/posts' && request.method == 'POST',
        )
        .toList();
    final key = writes.first.headers['Idempotency-Key'] as String;
    expect(key, matches(RegExp(r'^[0-9a-f-]{36}$')));
    expect(writes.last.headers['Idempotency-Key'], key);
    expect(writes.last.data, {
      'title': '오류 제목',
      'category': 'BUG_REPORT',
      'body': '재현 순서를 여기 적습니다.',
      'audience': 'BOARD',
    });
    expect(
      server.requests
          .singleWhere((request) => request.path.endsWith('terms-acceptances'))
          .data,
      {'version': 'builtin-v1'},
    );
    await _tap(tester, '개발자에게 추가 설명');
    expect(find.text('고객지원'), findsOneWidget);
    expect(find.byType(CupertinoSwitch), findsNothing);
    expect(find.text('추가 설명은 비공개로 전송됩니다.'), findsOneWidget);
    await tester.enterText(find.byType(CupertinoTextField), '추가 재현 절차');
    await _tap(tester, '추가 설명 보내기');
    expect(find.text('추가 설명을 보냈어요.'), findsOneWidget);
    expect(find.text('보낸 추가 설명'), findsOneWidget);
    final reply = server.requests.singleWhere(
      (request) =>
          request.path == '$_base/posts/$_post/replies' &&
          request.method == 'POST',
    );
    expect(reply.data, {'body': '추가 재현 절차'});
    expect(reply.headers['Idempotency-Key'], isNot(key));
    await _openPostActions(tester);
    await _tap(tester, '문의 삭제');
    await _tap(tester, '삭제');
    expect(find.text('아직 남긴 문의가 없습니다.'), findsOneWidget);
    expect(server.withdrawn, isTrue);
  });

  testWidgets('읽기 모드에서 공개 글·답변을 페이지하고 신고 노출 설정을 적용한다', (tester) async {
    final server = _Server()
      ..mode = 'READ_ONLY'
      ..author_active = false
      ..next_posts = true
      ..more_replies = true;
    await _launch(tester, server);
    expect(find.text('문의 작성'), findsNothing);
    expect(find.text('이용 규칙 보기'), findsOneWidget);
    await _chooseCategory(tester, '전체 유형', '오류 접수');
    await _tap(tester, '더 보기');
    expect(find.text('공유된 오류 문의'), findsOneWidget);
    expect(find.text('두 번째 문의'), findsOneWidget);
    final pages = server.requests.where(
      (request) =>
          request.path == '$_base/posts' &&
          request.queryParameters['cursor'] != null,
    );
    expect(pages.single.queryParameters, {
      'scope': 'board',
      'category': 'BUG_REPORT',
      'cursor': 'posts-cursor',
    });
    await _tap(tester, '공유된 오류 문의');
    if (AppConstants.support_board_moderation_enabled) {
      await _openPostActions(tester);
      expect(find.text('게시글 신고'), findsOneWidget);
      expect(find.text('작성자 신고'), findsNothing);
      expect(find.text('이 작성자 글 숨기기'), findsNothing);
      await _tap(tester, '취소');
    } else {
      expect(find.bySemanticsLabel('문의 옵션'), findsNothing);
    }
    expect(find.text('비공개'), findsNothing);
    await _tap(tester, '더 보기');
    expect(find.text('다음 페이지 답변'), findsOneWidget);
    if (!AppConstants.support_board_moderation_enabled) {
      expect(find.text('개발자 답변 신고'), findsNothing);
      return;
    }
    await _tap(tester, '개발자 답변 신고');
    await _tap(tester, '개인정보 노출');
    expect(find.text('신고가 접수됐어요.'), findsOneWidget);
    expect(
      server.requests
          .singleWhere((request) => request.path.endsWith('/reports'))
          .data,
      {
        'target': 'OFFICIAL_REPLY',
        'reason': 'PERSONAL_INFORMATION',
        'reply_id': _block,
      },
    );
  });

  testWidgets('작성자 숨기기와 차단 관리는 앱 노출 설정을 따른다', (tester) async {
    final server = _Server();
    await _launch(tester, server);
    await _tap(tester, '공유된 오류 문의');
    if (!AppConstants.support_board_moderation_enabled) {
      expect(find.bySemanticsLabel('문의 옵션'), findsNothing);
      expect(find.text('개발자 답변 신고'), findsNothing);
      await _back(tester);
      await _back(tester);
      expect(find.byType(SettingsPage), findsOneWidget);
      expect(find.text('게시판 차단 관리'), findsNothing);
      expect(
        server.requests.where((request) => request.method == 'POST'),
        isEmpty,
      );
      return;
    }
    await _openPostActions(tester);
    await _tap(tester, '이 작성자 글 숨기기');
    await _tap(tester, '숨기기');
    expect(find.text('공개된 문의가 없습니다.'), findsOneWidget);
    expect(find.text('차단 관리'), findsNothing);
    await _back(tester);
    await _tap(tester, '게시판 차단 관리');
    expect(find.textContaining('차단 일시'), findsOneWidget);
    await _tap(tester, '차단 해제');
    expect(find.text('차단한 작성자가 없습니다.'), findsOneWidget);
    await _back(tester);
    await _tap(tester, '문의 게시판');
    expect(find.text('공유된 오류 문의'), findsOneWidget);
    expect(
      server.requests
          .singleWhere(
            (request) =>
                request.path == '$_base/blocks' && request.method == 'POST',
          )
          .data,
      {'post_id': _post},
    );
  });

  testWidgets('작성이 제한된 시간에는 같은 문의를 보류하고 만료 후 같은 키를 사용한다', (tester) async {
    final server = _Server()..rate_limit_next_post = true;
    await _launch(tester, server);
    await _tap(tester, '문의 작성');
    final fields = find.byType(CupertinoTextField);
    await tester.enterText(fields.at(0), '제목');
    await tester.enterText(fields.at(1), '본문');
    await _toggleAudience(tester);
    await _tap(tester, '문의 보내기');
    expect(find.text('3초 후 다시 시도해 주세요.'), findsOneWidget);
    final send = find.widgetWithText(CupertinoButton, '문의 보내기');
    expect(tester.widget<CupertinoButton>(send).onPressed, isNull);
    await tester.pump(const Duration(seconds: 3));
    await _tap(tester, '문의 보내기');
    final writes = server.requests
        .where((request) => request.method == 'POST')
        .toList();
    expect(writes.map((request) => (request.data as Map)['audience']), [
      'PRIVATE',
      'PRIVATE',
    ]);
    expect(
      writes.last.headers['Idempotency-Key'],
      writes.first.headers['Idempotency-Key'],
    );
  });

  testWidgets('계정 교체가 상세 화면과 지연된 문의 내용을 닫는다', (tester) async {
    final pending = Completer<Response<Object?>>();
    final server = _Server()
      ..defer = (request) =>
          request.path == '$_base/posts/$_post' ? pending.future : null;
    final container = await _launch(tester, server);
    await tester.tap(find.text('공유된 오류 문의'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('문의 상세'), findsOneWidget);
    final request = server.requests.last;
    (container.read(authProvider.notifier) as _Auth).switchAccount(
      'second-user',
    );
    await tester.pump();
    expect(request.cancelToken?.isCancelled, isTrue);
    pending.complete(server.respond(request));
    await tester.pumpAndSettle();
    expect(find.byType(SupportBoardPage), findsNothing);
    expect(find.text('문의의 상세 내용'), findsNothing);
    expect(find.byType(SettingsPage), findsOneWidget);
    await _tap(tester, '문의 게시판');
    expect(find.text('공유된 오류 문의'), findsOneWidget);
  });

  testWidgets('알림에서 다음 페이지의 지정 답변을 열고 전체 대화와 알림으로 돌아간다', (tester) async {
    final server = _Server()
      ..mine = true
      ..more_replies = true;
    server.notifications.add(_supportReplyNotification());
    await _launchNotifications(tester, server);
    final list_request = server.requests.firstWhere(
      (request) => request.path == '/notifications',
    );
    expect(list_request.queryParameters['support_reply_action'], '1');
    final button = find.text('답변 보기');
    await tester.tap(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('다음 페이지 답변'), findsOneWidget);
    expect(find.text('개발자 답변 내용'), findsNothing);
    final detail_requests = server.requests.where(
      (request) => request.path == '$_base/posts/$_post',
    );
    expect(detail_requests.single.queryParameters['focus_reply_id'], _block);
    expect(
      server.requests.where(
        (request) => request.path == '$_base/posts/$_post/replies',
      ),
      isEmpty,
    );

    await _tap(tester, '전체 대화 보기');
    expect(find.text('대화 내역'), findsOneWidget);
    expect(find.text('개발자 답변 내용'), findsOneWidget);
    expect(find.text('전체 대화 보기'), findsNothing);
    await _back(tester);
    expect(button, findsOneWidget);

    await _tap(tester, '답변 보기');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(button, findsOneWidget);
    expect(find.byType(SupportBoardPage), findsNothing);
  });

  testWidgets('대상이 없는 과거 알림과 잘못된 답변 ID에는 버튼을 표시하지 않는다', (tester) async {
    final server = _Server()..mine = true;
    server.notifications.add(_supportReplyNotification(reply_id: 'invalid-id'));
    server.notifications.add(
      _supportReplyNotification(reply_id: null, include_action: false),
    );
    await _launchNotifications(tester, server);
    expect(find.text('문의에 답변이 등록됐어요'), findsNWidgets(2));
    expect(find.text('답변 보기'), findsNothing);
  });

  testWidgets('답변 조회 실패는 재시도할 수 있고 이전 서버로 복구되면 일반 대화를 연다', (tester) async {
    var fail_focus = true;
    final server = _Server()
      ..mine = true
      ..defer = (request) {
        if (!fail_focus ||
            request.queryParameters['focus_reply_id'] != _block) {
          return null;
        }
        fail_focus = false;
        return Future.value(
          _Server.failure(request, 503, 'SERVICE_UNAVAILABLE'),
        );
      };
    server.notifications.add(_supportReplyNotification());
    await _launchNotifications(tester, server);

    await _tap(tester, '답변 보기');
    await _tap(tester, '다시 시도');
    expect(find.text('다음 페이지 답변'), findsOneWidget);
    await _back(tester);

    server.supports_focus = false;
    await _tap(tester, '답변 보기');
    expect(find.text('개발자 답변 내용'), findsOneWidget);
    expect(find.text('이 답변을 더 이상 볼 수 없어요.'), findsNothing);
    expect(find.text('전체 대화 보기'), findsNothing);
  });

  testWidgets('숨겨진 답변은 대화를 표시하고 계정을 바꾸면 바로가기 상세가 닫힌다', (tester) async {
    final server = _Server()
      ..mine = true
      ..focus_available = false;
    server.notifications.add(_supportReplyNotification());
    final container = await _launchNotifications(tester, server);
    await _tap(tester, '답변 보기');
    expect(find.text('이 답변을 더 이상 볼 수 없어요.'), findsOneWidget);
    expect(find.text('개발자 답변 내용'), findsOneWidget);
    expect(find.text('다음 페이지 답변'), findsNothing);
    await _back(tester);

    final pending = Completer<Response<Object?>>();
    server.defer = (request) =>
        request.path == '$_base/posts/$_post' ? pending.future : null;
    await tester.tap(find.text('답변 보기'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    final request = server.requests.lastWhere(
      (request) => request.path == '$_base/posts/$_post',
    );
    (container.read(authProvider.notifier) as _Auth).switchAccount(
      'second-user',
    );
    await tester.pump();
    expect(request.cancelToken?.isCancelled, isTrue);
    pending.complete(server.respond(request));
    await tester.pumpAndSettle();
    expect(find.byType(SupportBoardPage), findsNothing);
    expect(find.byType(NotificationPage), findsOneWidget);
    expect(find.text('문의의 상세 내용'), findsNothing);
  });

  testWidgets('좁은 화면의 큰 글자 폼에서 첫 오류 필드에 포커스를 둔다', (tester) async {
    await _launch(tester, _Server());
    tester.view.physicalSize = const Size(320, 740);
    final dispatcher = tester.binding.platformDispatcher;
    dispatcher.textScaleFactorTestValue = 2;
    addTearDown(dispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    await _tap(tester, '내 문의');
    expect(find.text('아직 남긴 문의가 없습니다.'), findsOneWidget);
    expect(find.byType(SupportSelector), findsNothing);
    await _tap(tester, '문의 작성');
    await _tap(tester, '문의 보내기');
    final first_field = tester.widget<CupertinoTextField>(
      find.byType(CupertinoTextField).first,
    );
    expect(first_field.focusNode!.hasFocus, isTrue);
    expect(find.text('내용을 입력해 주세요.'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('가로 화면에서 키보드를 열면 제출 버튼이 폼을 따라 스크롤된다', (tester) async {
    await _launch(tester, _Server());
    await _tap(tester, '문의 작성');
    tester.view.physicalSize = const Size(780, 375);
    final dispatcher = tester.binding.platformDispatcher;
    dispatcher
      ..textScaleFactorTestValue = 2
      ..accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        disableAnimations: true,
      );
    addTearDown(dispatcher.clearTextScaleFactorTestValue);
    addTearDown(dispatcher.clearAccessibilityFeaturesTestValue);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();

    final submit = find.text('문의 보내기');
    final in_scroll_view = find.ancestor(
      of: submit,
      matching: find.byType(CustomScrollView),
    );
    expect(submit.hitTestable(), findsOneWidget);
    expect(in_scroll_view, findsNothing);

    tester.view.viewInsets = const FakeViewPadding(bottom: 220);
    await tester.pumpAndSettle();
    expect(in_scroll_view, findsOneWidget);
    await tester.ensureVisible(submit);
    await tester.pumpAndSettle();
    expect(submit.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('게시판과 작성 화면에서 기타를 선택하고 고객지원은 작성 화면 상단에 표시한다', (tester) async {
    final server = _Server();
    final opened = <Uri>[];
    await _launch(
      tester,
      server,
      launch_external: (url) async {
        opened.add(url);
        return true;
      },
    );
    expect(find.textContaining('오류나 기능에 대한'), findsNothing);
    expect(find.text('고객지원'), findsNothing);
    expect(find.text('차단 관리'), findsNothing);
    await _chooseCategory(tester, '전체 유형', '기타');
    expect(find.text('공개 기타 문의'), findsOneWidget);
    expect(server.requests.last.queryParameters, {
      'scope': 'board',
      'category': 'OTHER',
    });

    await _tap(tester, '문의 작성');
    final web_link = find.text('고객지원');
    expect(
      tester.getTopLeft(web_link).dy,
      lessThan(tester.getTopLeft(find.text('문의 유형')).dy),
    );
    await _tap(tester, '고객지원');
    expect(opened, [customer_support_url]);
    final audience_switch = find.byType(CupertinoSwitch);
    expect(tester.widget<CupertinoSwitch>(audience_switch).value, isTrue);
    expect(find.text('공개'), findsOneWidget);
    await _toggleAudience(tester);
    expect(tester.widget<CupertinoSwitch>(audience_switch).value, isFalse);
    expect(find.text('공개'), findsOneWidget);
    expect(find.text('비공개'), findsNothing);
    await _toggleAudience(tester);
    await _chooseCategory(tester, '오류 접수', '기타');
    final fields = find.byType(CupertinoTextField);
    await tester.enterText(fields.at(0), '기타 문의 제목');
    await tester.enterText(fields.at(1), '기타 문의 본문');
    await _tap(tester, '문의 보내기');
    expect(find.text('문의가 접수됐어요.'), findsOneWidget);
    expect(find.text('공개 검토 중'), findsOneWidget);
    expect(find.text('기타'), findsOneWidget);
    final request = server.requests.singleWhere(
      (request) => request.method == 'POST',
    );
    expect(request.data, containsPair('category', 'OTHER'));
    expect(request.data, containsPair('audience', 'BOARD'));
  });

  testWidgets('기타 유형을 거절하는 구 서버에서 안내하고 입력한 문의를 보존한다', (tester) async {
    final server = _Server()..supports_other = false;
    await _launch(tester, server);
    await _chooseCategory(tester, '전체 유형', '기타');
    expect(find.text('기타 문의는 아직 이용할 수 없습니다.'), findsOneWidget);
    await _tap(tester, '문의 작성');
    await _chooseCategory(tester, '오류 접수', '기타');
    final fields = find.byType(CupertinoTextField);
    await tester.enterText(fields.at(0), '보존할 문의 제목');
    await tester.enterText(fields.at(1), '보존할 문의 본문');
    await _tap(tester, '문의 보내기');
    expect(find.text('기타 문의는 아직 이용할 수 없습니다.'), findsOneWidget);
    expect(find.text('보존할 문의 제목'), findsOneWidget);
    expect(find.text('보존할 문의 본문'), findsOneWidget);
    await _chooseCategory(tester, '기타', '기능 문의');
    await _tap(tester, '문의 보내기');
    expect(find.text('문의가 접수됐어요.'), findsOneWidget);
    expect(server.created_category, 'USAGE_QUESTION');
  });
}

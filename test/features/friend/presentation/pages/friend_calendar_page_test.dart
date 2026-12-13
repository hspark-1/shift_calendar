// ignore_for_file: non_constant_identifier_names, constant_identifier_names

import 'dart:async';

import '../../../../helpers/calendar_header_assertions.dart';

import 'package:dio/dio.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shift_mate/core/theme/app_theme.dart';
import 'package:shift_mate/core/network/api_exception.dart';
import 'package:shift_mate/core/network/account_request_scope.dart';
import 'package:shift_mate/core/navigation/app_navigation.dart';
import 'package:shift_mate/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:shift_mate/features/auth/domain/entities/user.dart';
import 'package:shift_mate/features/auth/presentation/providers/auth_provider.dart';
import 'package:shift_mate/features/calendar/data/services/work_shift_service.dart';
import 'package:shift_mate/features/friend/presentation/providers/friend_calendar_range_provider.dart';
import 'package:shift_mate/core/utils/korean_holidays.dart';
import 'package:shift_mate/features/calendar/data/models/event_api_model.dart';
import 'package:shift_mate/features/calendar/presentation/models/calendar_layout_policy.dart';
import 'package:shift_mate/features/calendar/presentation/widgets/calendar_schedule_card.dart';
import 'package:shift_mate/features/calendar/data/models/work_shift_api_model.dart';
import 'package:shift_mate/features/friend/data/models/friend_model.dart';
import 'package:shift_mate/features/friend/data/services/friend_service.dart';
import 'package:shift_mate/features/friend/presentation/pages/friend_calendar_page.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:shared_preferences/shared_preferences.dart';

FriendService _accessService(
  List<Object> responses,
  List<RequestOptions> requests,
) {
  final dio = Dio();
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        final index = requests.length;
        requests.add(options);
        final result = responses[index];
        if (result is ApiException) {
          handler.reject(
            DioException(
              requestOptions: options,
              type: result.statusCode == null
                  ? DioExceptionType.connectionError
                  : DioExceptionType.badResponse,
              response: result.statusCode == null
                  ? null
                  : Response<dynamic>(
                      requestOptions: options,
                      statusCode: result.statusCode,
                      data: <String, dynamic>{
                        'success': false,
                        'error': <String, dynamic>{
                          'code': result.code,
                          'message': result.message,
                        },
                      },
                    ),
            ),
          );
          return;
        }
        final data = result is Completer<Map<String, dynamic>>
            ? await result.future
            : result;
        handler.resolve(
          Response<dynamic>(
            requestOptions: options,
            statusCode: 200,
            data: data,
          ),
        );
      },
    ),
  );
  return FriendService(dio);
}

Map<String, dynamic> _emptyCalendar() => <String, dynamic>{
  'success': true,
  'data': <String, dynamic>{'work_shifts': <dynamic>[], 'events': <dynamic>[]},
};

FriendModel _accessFriend({bool can_view = true}) => FriendModel(
  userId: 'access-friend',
  name: '공유 친구',
  email: 'access@example.com',
  friendLevel: 5,
  canView: can_view,
  createdAt: DateTime(2026, 11, 21),
);

ApiException _accessDenied() => ApiException(
  code: 'CALENDAR_ACCESS_DENIED',
  message: '친구 캘린더를 볼 수 없습니다.',
  statusCode: 403,
);

class _FakeFriendService extends FriendService {
  _FakeFriendService(this.response) : super(Dio());

  final CalendarRangeResponse response;

  @override
  Future<CalendarRangeResponse> getFriendCalendarRange({
    required String friendUserId,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    return response;
  }
}

class _RefreshingFriendService extends _FakeFriendService {
  _RefreshingFriendService(super.response, this.refreshed_friend);

  final FriendModel refreshed_friend;
  int get_friends_call_count = 0;

  @override
  Future<UpdateFriendSettingsResponse> updateFriendSettings({
    required String friendUserId,
    int? friendLevel,
    bool? canView,
  }) async {
    return UpdateFriendSettingsResponse(
      success: true,
      data: FriendSettingsData(
        ownerUserId: 'owner-1',
        friendUserId: friendUserId,
        friendLevel: friendLevel ?? refreshed_friend.friendLevel,
        canView: canView ?? refreshed_friend.canView,
        updatedAt: DateTime(2026, 7, 19),
      ),
      message: '설정이 변경되었습니다.',
    );
  }

  @override
  Future<FriendsResponse> getFriends({int page = 1, int limit = 20}) async {
    get_friends_call_count++;
    return FriendsResponse(
      success: true,
      data: FriendsData(
        friends: [refreshed_friend],
        pagination: PaginationInfo(
          page: page,
          limit: limit,
          total: 1,
          totalPages: 1,
        ),
      ),
    );
  }
}

class _ComparisonAuthRepository implements AuthRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ComparisonAuth extends AuthNotifier {
  _ComparisonAuth(Ref ref) : super(_ComparisonAuthRepository(), ref) {
    switchAccount('viewer');
  }

  void switchAccount(String id) {
    state = AuthState(
      status: AuthStatus.authenticated,
      user: User(id: id, email: 'viewer@example.com', name: '조회자'),
    );
  }
}

class _OwnWorkService extends WorkShiftService {
  _OwnWorkService(this.responses) : super(Dio());

  final List<FutureOr<List<WorkShiftApiModel>> Function()> responses;
  final calls = <({DateTime start, DateTime end, AccountRequestScope scope})>[];

  @override
  Future<WorkShiftsResponse> getWorkShifts({
    required DateTime startDate,
    required DateTime endDate,
    AccountRequestScope? request_scope,
  }) async {
    final index = calls.length;
    calls.add((start: startDate, end: endDate, scope: request_scope!));
    return WorkShiftsResponse(
      success: true,
      data: WorkShiftsData(workShifts: await responses[index]()),
    );
  }
}

const _comparison_toggle = ValueKey('friend-calendar-own-shifts-toggle');
const _comparison_preference_key = 'friend_calendar_show_own_shifts_v1_viewer';

Finder _comparisonBadgesFor(DateTime date) => find.byKey(
  ValueKey(
    'calendar-comparison-badges-${DateFormat('yyyy-MM-dd').format(date)}',
  ),
);

Future<void> _pumpUntilOwnRequest(
  WidgetTester tester,
  _OwnWorkService service,
  int count,
) async {
  for (var frame = 0; frame < 10 && service.calls.length < count; frame++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  expect(service.calls, hasLength(count));
  await tester.pump();
}

WorkShiftApiModel _comparisonShift(DateTime date, String code, String name) =>
    WorkShiftApiModel(
      workShiftId: code,
      workDate: date,
      shiftTypeCode: code,
      shiftTypeName: name,
      shiftTypeColor: 0xFF2266AA,
      startTime: '22:00:00',
      endTime: '07:00:00',
      createdAt: date,
      updatedAt: date,
    );

Widget _buildTestApp({
  required double screen_height,
  required CalendarRangeResponse response,
  required FriendModel friend,
  FriendService? service,
  WorkShiftService? own_service,
  Size? screen_size,
  Brightness? brightness,
  double text_scale = 1,
  bool disable_animations = false,
}) {
  return ProviderScope(
    overrides: [
      friendServiceProvider.overrideWithValue(
        service ?? _FakeFriendService(response),
      ),
      if (own_service != null) ...[
        authProvider.overrideWith(_ComparisonAuth.new),
        workShiftServiceProvider.overrideWithValue(own_service),
      ],
    ],
    child: CupertinoApp(
      theme: CupertinoThemeData(brightness: brightness),
      home: MediaQuery(
        data: MediaQueryData(
          size: screen_size ?? Size(390, screen_height),
          textScaler: TextScaler.linear(text_scale),
          disableAnimations: disable_animations,
        ),
        child: FriendCalendarPage(friend: friend),
      ),
    ),
  );
}

DateTime _firstWeekdayOfMonth(DateTime date, int weekday) {
  final first_day = DateTime(date.year, date.month);
  final day_offset =
      (weekday - first_day.weekday + DateTime.daysPerWeek) %
      DateTime.daysPerWeek;
  return first_day.add(Duration(days: day_offset));
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await initializeDateFormatting('ko_KR');
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    KoreanHolidays.resetForTesting();
  });

  tearDown(KoreanHolidays.resetForTesting);

  testWidgets('기본 OFF에서 필요한 근무만 불러오고 토글·재진입을 구분한다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final now = DateTime.now();
    final day = DateTime(now.year, now.month, now.day);
    final service = _OwnWorkService([
      () => [_comparisonShift(day, 'N', '내 나이트')],
      () => [_comparisonShift(day, 'N', '내 나이트')],
    ]);
    final response = CalendarRangeResponse(
      success: true,
      data: CalendarRangeData(
        workShifts: [_comparisonShift(day, 'D', '친구 데이')],
        events: [
          EventApiModel(
            eventId: 'shared-event',
            title: '공개 개인 일정',
            allDay: false,
            startAt: day.add(const Duration(hours: 11)),
            endAt: day.add(const Duration(hours: 12)),
            visibilityLevel: 1,
          ),
        ],
      ),
    );
    Widget app() => _buildTestApp(
      screen_height: 800,
      response: response,
      friend: _accessFriend(),
      own_service: service,
    );

    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await openCalendarDetails(tester);
    expect(service.calls, isEmpty);
    expect(find.text('내 나이트'), findsNothing);
    final toggle = find.byKey(_comparison_toggle);
    final off_icon = tester.widget<CupertinoButton>(toggle).child as Icon;
    expect(off_icon.icon, CupertinoIcons.square_on_square);
    final toggle_size = tester.getSize(toggle);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    final on_button = tester.widget<CupertinoButton>(toggle);
    final on_icon = on_button.child as Icon;
    expect(on_icon.icon, CupertinoIcons.square_fill_on_square_fill);
    expect(on_icon.color, off_icon.color);
    expect(on_button.color, isNull);
    expect(tester.getSize(toggle), toggle_size);
    expect(find.text('내 근무'), findsNothing);

    final call = service.calls.single;
    expect(call.start, DateTime(now.year, now.month - 1));
    expect(call.end, DateTime(now.year, now.month + 2, 0));
    expect(call.scope.user_id, 'viewer');
    expect(find.text('친구 근무 · D'), findsOneWidget);
    expect(find.text('내 근무 · N'), findsOneWidget);
    expect(find.text('친구 일정 2개'), findsOneWidget);
    expect(find.text('공개 개인 일정'), findsOneWidget);
    expect(find.text('22:00 - 07:00'), findsWidgets);

    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(find.text('내 나이트'), findsNothing);
    expect(find.text('공개 개인 일정'), findsOneWidget);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(service.calls, hasLength(1));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(service.calls, hasLength(1));
    expect(find.text('내 근무'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    SharedPreferences.setMockInitialValues({_comparison_preference_key: true});
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(service.calls, hasLength(2));
    expect(_comparisonBadgesFor(day), findsOneWidget);
    expect(find.text('내 근무'), findsNothing);
  });

  testWidgets('권한 확인 전에는 대기하고 OFF 및 거절 뒤 늦은 근무를 폐기한다', (tester) async {
    final friend_reply = Completer<Map<String, dynamic>>();
    final first = Completer<List<WorkShiftApiModel>>();
    final second = Completer<List<WorkShiftApiModel>>();
    final now = DateTime.now();
    final service = _OwnWorkService([
      () => first.future,
      () => second.future,
      () => [_comparisonShift(now, 'OK', '복구 후 근무')],
    ]);
    SharedPreferences.setMockInitialValues({_comparison_preference_key: true});
    await tester.pumpWidget(
      _buildTestApp(
        screen_height: 800,
        response: CalendarRangeResponse.fromJson(_emptyCalendar()),
        friend: _accessFriend(),
        service: _accessService([
          friend_reply,
          _accessDenied(),
          _emptyCalendar(),
        ], []),
        own_service: service,
      ),
    );
    await tester.pump();
    final toggle = find.byKey(_comparison_toggle);
    expect(tester.widget<CupertinoButton>(toggle).onPressed, isNull);
    expect(service.calls, isEmpty);

    friend_reply.complete(_emptyCalendar());
    await _pumpUntilOwnRequest(tester, service, 1);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(service.calls.first.scope.cancel_token.isCancelled, isTrue);
    first.complete([_comparisonShift(now, 'OLD', '폐기할 근무')]);
    await tester.pumpAndSettle();
    await tester.tap(toggle);
    await _pumpUntilOwnRequest(tester, service, 2);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(FriendCalendarPage)),
    );
    final notifier = container.read(
      friendCalendarRangeProvider('access-friend').notifier,
    );
    final denial = notifier.refreshMonth(now);
    await tester.pumpAndSettle();
    await denial;
    expect(service.calls[1].scope.cancel_token.isCancelled, isTrue);
    expect(tester.widget<CupertinoButton>(toggle).onPressed, isNull);
    second.complete([_comparisonShift(now, 'OLD2', '거절된 뒤 근무')]);
    await tester.pumpAndSettle();
    expect(find.text('내 근무'), findsNothing);

    final recovery = notifier.refreshMonth(now);
    await tester.pumpAndSettle();
    await recovery;
    expect(service.calls, hasLength(3));
    await openCalendarDetails(tester);
    expect(find.text('복구 후 근무'), findsOneWidget);
    expect(find.text('폐기할 근무'), findsNothing);
    expect(find.text('거절된 뒤 근무'), findsNothing);
  });

  testWidgets('내 근무 실패는 친구 목록을 유지하고 다시 켜면 재시도한다', (tester) async {
    final now = DateTime.now();
    final day = DateTime(now.year, now.month, now.day);
    final service = _OwnWorkService([
      () => throw StateError('test request failure'),
      () => [],
    ]);
    await tester.pumpWidget(
      _buildTestApp(
        screen_height: 800,
        response: CalendarRangeResponse(
          success: true,
          data: CalendarRangeData(
            workShifts: [_comparisonShift(day, 'D', '친구 근무 데이터')],
            events: [],
          ),
        ),
        friend: _accessFriend(),
        own_service: service,
      ),
    );
    await tester.pumpAndSettle();
    await openCalendarDetails(tester);
    final toggle = find.byKey(_comparison_toggle);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(find.text('친구 근무 데이터'), findsOneWidget);
    expect(find.text('내 근무 · 불러오지 못했어요'), findsOneWidget);
    expect(find.text('비교할 근무를 불러오지 못했어요'), findsOneWidget);
    expect(find.byType(CupertinoAlertDialog), findsNothing);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(service.calls, hasLength(2));
    expect(find.text('내 근무 · 등록된 근무 없음'), findsOneWidget);
    expect(find.text('비교할 근무를 불러오지 못했어요'), findsNothing);
  });

  testWidgets('월을 이동하면 끝 주에 보이는 인접 월까지 읽고 되돌아올 때 재사용한다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    SharedPreferences.setMockInitialValues({_comparison_preference_key: true});
    final service = _OwnWorkService(
      List.generate(
        4,
        (_) =>
            () => [],
      ),
    );
    await tester.pumpWidget(
      _buildTestApp(
        screen_height: 800,
        response: CalendarRangeResponse.fromJson(_emptyCalendar()),
        friend: _accessFriend(),
        own_service: service,
      ),
    );
    await tester.pumpAndSettle();
    final calendar = find.byType(TableCalendar);
    for (var step = 0; step < 3; step++) {
      await tester.tap(find.byIcon(CupertinoIcons.chevron_right));
      await tester.pumpAndSettle();
      final focused = tester.widget<TableCalendar>(calendar).focusedDay;
      final last_of_month = DateTime(focused.year, focused.month + 1, 0);
      final last_visible = DateTime(
        focused.year,
        focused.month + 1,
        6 - last_of_month.weekday % 7,
      );
      expect(
        service.calls.any(
          (call) =>
              !last_visible.isBefore(call.start) &&
              !last_visible.isAfter(call.end),
        ),
        isTrue,
      );
    }
    final fetched = service.calls.length;
    expect(fetched, greaterThan(1));
    for (var step = 0; step < 3; step++) {
      await tester.tap(find.byIcon(CupertinoIcons.chevron_left));
      await tester.pumpAndSettle();
    }
    expect(service.calls, hasLength(fetched));
  });

  testWidgets('계정 전환 중 이전 본인 근무 응답을 취소하고 새 기본값으로 시작한다', (tester) async {
    SharedPreferences.setMockInitialValues({_comparison_preference_key: true});
    final pending = Completer<List<WorkShiftApiModel>>();
    final now = DateTime.now();
    final service = _OwnWorkService([
      () => pending.future,
      () => [_comparisonShift(now, 'N', '새 계정 근무')],
    ]);
    await tester.pumpWidget(
      _buildTestApp(
        screen_height: 800,
        response: CalendarRangeResponse.fromJson(_emptyCalendar()),
        friend: _accessFriend(),
        own_service: service,
      ),
    );
    await _pumpUntilOwnRequest(tester, service, 1);
    expect(service.calls.single.scope.user_id, 'viewer');
    final container = ProviderScope.containerOf(
      tester.element(find.byType(FriendCalendarPage)),
    );
    (container.read(authProvider.notifier) as _ComparisonAuth).switchAccount(
      'second',
    );
    await tester.pumpAndSettle();
    expect(service.calls.single.scope.cancel_token.isCancelled, isTrue);
    pending.complete([_comparisonShift(now, 'D', '이전 계정 근무')]);
    await tester.pumpAndSettle();
    expect(find.text('내 근무'), findsNothing);
    await tester.tap(find.byKey(_comparison_toggle));
    await tester.pumpAndSettle();
    await openCalendarDetails(tester);
    expect(service.calls.last.scope.user_id, 'second');
    expect(find.text('새 계정 근무'), findsOneWidget);
    expect(find.text('이전 계정 근무'), findsNothing);
  });

  testWidgets('좁은 다크 3주 화면에서도 두 줄의 소유자 위치와 일정 공간을 유지한다', (tester) async {
    const size = Size(320, 568);
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final now = DateTime.now();
    final day = DateTime(now.year, now.month, now.day);
    final first = CalendarLayoutPolicy.pageStart(
      day,
      CalendarFormat.threeWeeks,
    );
    final first_dates = List.generate(
      3,
      (offset) => first.add(Duration(days: offset)),
    ).where((date) => !isSameDay(date, day)).toList();
    const long_code = 'NIGHT-EXTENDED-CODE';
    final own = _OwnWorkService([
      () => [
        _comparisonShift(day, 'OFF', '내 휴무'),
        _comparisonShift(first_dates[1], long_code, '긴 야간 근무'),
      ],
    ]);
    SharedPreferences.setMockInitialValues({_comparison_preference_key: true});
    await tester.pumpWidget(
      _buildTestApp(
        screen_height: size.height,
        screen_size: size,
        brightness: Brightness.dark,
        response: CalendarRangeResponse(
          success: true,
          data: CalendarRangeData(
            workShifts: [
              _comparisonShift(day, 'OFF', '친구 휴무'),
              _comparisonShift(first_dates[0], 'OFF', '친구만 휴무'),
            ],
            events: [
              EventApiModel(
                eventId: 'comparison-event',
                title: '친구 약속',
                allDay: false,
                startAt: day.add(const Duration(hours: 12)),
                endAt: day.add(const Duration(hours: 13)),
                visibilityLevel: 1,
              ),
            ],
          ),
        ),
        friend: _accessFriend(),
        own_service: own,
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<TableCalendar>(find.byType(TableCalendar)).calendarFormat,
      CalendarFormat.threeWeeks,
    );
    final marker = _comparisonBadgesFor(day);
    expect(marker, findsOneWidget);
    final double_badges = find.descendant(
      of: marker,
      matching: find.text('OFF'),
    );
    expect(double_badges, findsNWidgets(2));
    final marker_top = tester.getTopLeft(marker).dy;
    final friend_badge = tester.getRect(double_badges.first);
    final own_badge = tester.getRect(double_badges.last);
    expect(own_badge.center.dx, closeTo(friend_badge.center.dx, 0.1));
    expect(own_badge.top, greaterThanOrEqualTo(friend_badge.bottom));
    expect(
      tester.getTopLeft(find.text('친구 약속')).dy,
      greaterThan(tester.getBottomLeft(marker).dy),
    );

    final friend_only = _comparisonBadgesFor(first_dates[0]);
    final own_only = _comparisonBadgesFor(first_dates[1]);
    expect(
      tester
              .getCenter(
                find.descendant(of: friend_only, matching: find.text('OFF')),
              )
              .dy -
          tester.getTopLeft(friend_only).dy,
      closeTo(friend_badge.center.dy - marker_top, 0.5),
    );
    expect(
      tester
              .getCenter(
                find.descendant(of: own_only, matching: find.text(long_code)),
              )
              .dy -
          tester.getTopLeft(own_only).dy,
      closeTo(own_badge.center.dy - marker_top, 0.5),
    );
    expect(find.bySemanticsLabel(RegExp('친구 근무 OFF, 내 근무 OFF')), findsWidgets);
    await openCalendarDetails(tester);
    expect(
      find.descendant(of: marker, matching: find.text('OFF')),
      findsNWidgets(2),
    );
    expect(find.text('내 근무 · OFF'), findsOneWidget);
    final event_dot = find.byKey(
      ValueKey('calendar-event-dot-${DateFormat('yyyy-MM-dd').format(day)}'),
    );
    expect(
      tester.getBottomLeft(event_dot).dy,
      lessThan(tester.getTopLeft(marker).dy),
    );
    expect(tester.takeException(), isNull);
  }, semanticsEnabled: true);

  testWidgets('비교 버튼과 상세가 큰 글자·동작 줄이기·가로 창에서도 동작한다', (tester) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final now = DateTime.now();
    for (final size in const [
      Size(375, 667),
      Size(844, 390),
      Size(768, 1024),
    ]) {
      await tester.binding.setSurfaceSize(size);
      SharedPreferences.setMockInitialValues({
        _comparison_preference_key: true,
      });
      final service = _OwnWorkService([
        () => [_comparisonShift(now, 'D', '내 데이')],
      ]);
      await tester.pumpWidget(
        _buildTestApp(
          screen_height: size.height,
          screen_size: size,
          text_scale: 2,
          disable_animations: true,
          response: CalendarRangeResponse.fromJson(_emptyCalendar()),
          friend: _accessFriend(),
          own_service: service,
        ),
      );
      await tester.pumpAndSettle();
      final toggle = find.byKey(_comparison_toggle);
      expect(tester.getSize(toggle).height, greaterThanOrEqualTo(44));
      await openCalendarDetails(tester);
      expect(find.text('내 근무 · D'), findsOneWidget);
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(find.text('내 근무 · D'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('월간 첫 진입과 날짜 선택·닫기·경계 날짜·월 스와이프를 연결한다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      _buildTestApp(
        screen_height: 844,
        friend: _accessFriend(),
        response: CalendarRangeResponse(
          success: true,
          data: CalendarRangeData(workShifts: [], events: []),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await verifyCalendarDetailTransitions(
      tester,
      calendar_key: 'friend-calendar',
      detail_key: 'friend-selected-day-schedule-card',
      today_key: 'friend-calendar-today-button',
    );
  });

  for (final can_view in [true, false]) {
    testWidgets('공유 거절은 내 공유 설정 $can_view 와 무관하게 빈 일정 영역을 표시하고 설정에 접근한다', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final requests = <RequestOptions>[];
      await tester.pumpWidget(
        _buildTestApp(
          screen_height: 800,
          response: CalendarRangeResponse(
            success: true,
            data: CalendarRangeData(workShifts: [], events: []),
          ),
          friend: _accessFriend(can_view: can_view),
          service: _accessService([_accessDenied(), _accessDenied()], requests),
        ),
      );
      await tester.pumpAndSettle();
      await openCalendarDetails(tester);
      expect(requests.length, 2);
      final card = find.byKey(
        const ValueKey('friend-selected-day-schedule-card'),
      );
      expect(card, findsOneWidget);
      final card_container = tester.widget<Container>(
        find.descendant(of: card, matching: find.byType(Container)).first,
      );
      expect(card_container.decoration, AppTheme.cardDecoration());
      expect(find.byKey(const ValueKey('selected-day-header')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('selected-day-schedule-count')),
        findsNothing,
      );
      expect(find.byType(CalendarEmptySchedule), findsNothing);
      expect(find.text('공유되지 않은 캘린더예요'), findsNothing);
      expect(
        find.byKey(const ValueKey('calendar-hidden-schedule-content')),
        findsOneWidget,
      );
      expect(find.byIcon(CupertinoIcons.lock), findsNothing);
      expect(find.byKey(const ValueKey('friend-calendar')), findsOneWidget);
      expect(find.byType(CupertinoAlertDialog), findsNothing);
      await tester.tap(find.byIcon(CupertinoIcons.gear));
      await tester.pumpAndSettle();
      expect(find.text('내 캘린더 공유'), findsOneWidget);
      expect(
        tester.widget<CupertinoSwitch>(find.byType(CupertinoSwitch)).value,
        can_view,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('오늘 카드를 다시 열면 거절 재확인을 하고 날짜 재선택 조회는 중복하지 않는다', (tester) async {
    final requests = <RequestOptions>[];
    final response = Completer<Map<String, dynamic>>();
    await tester.pumpWidget(
      _buildTestApp(
        screen_height: 800,
        response: CalendarRangeResponse(
          success: true,
          data: CalendarRangeData(workShifts: [], events: []),
        ),
        friend: _accessFriend(),
        service: _accessService([
          _accessDenied(),
          _accessDenied(),
          ApiException(code: 'NETWORK_ERROR', message: '네트워크 연결을 확인해주세요.'),
          response,
        ], requests),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(CalendarScheduleCard), findsNothing);
    await openCalendarDetails(tester);
    expect(requests.length, 2);
    expect(
      find.byKey(const ValueKey('calendar-hidden-schedule-content')),
      findsOneWidget,
    );
    await tester.tap(
      find.byKey(const ValueKey('friend-calendar-today-button')),
    );
    await tester.pumpAndSettle();
    expect(requests.length, 2);
    expect(find.byType(CalendarScheduleCard), findsNothing);
    await tester.tap(
      find.byKey(const ValueKey('friend-calendar-today-button')),
    );
    await tester.pumpAndSettle();
    expect(requests.length, 3);
    expect(find.byType(CalendarScheduleCard), findsOneWidget);
    expect(find.text('네트워크 연결을 확인해주세요.'), findsOneWidget);
    await tester.tap(find.text('확인'));
    await tester.pumpAndSettle();
    final table = tester.widget<TableCalendar>(
      find.byKey(const ValueKey('friend-calendar')),
    );
    table.onDaySelected!(DateTime.now(), DateTime.now());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(requests.length, 4);
    expect(
      find.byKey(const ValueKey('calendar-hidden-schedule-content')),
      findsOneWidget,
    );
    tester
        .widget<TableCalendar>(find.byKey(const ValueKey('friend-calendar')))
        .onDaySelected!(DateTime.now(), DateTime.now());
    await tester.pump();
    expect(requests.length, 4);
    response.complete(_emptyCalendar());
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('calendar-hidden-schedule-content')),
      findsNothing,
    );
    expect(find.byType(CalendarEmptySchedule), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final error in [
    ApiException(
      code: 'OTHER_PERMISSION_DENIED',
      message: '다른 권한 오류',
      statusCode: 403,
    ),
    ApiException(
      code: 'CALENDAR_ACCESS_DENIED',
      message: '서버 오류',
      statusCode: 500,
    ),
  ]) {
    testWidgets('다른 실패 ${error.statusCode}/${error.code} 는 기존 오류 알림을 유지한다', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        _buildTestApp(
          screen_height: 800,
          response: CalendarRangeResponse(
            success: true,
            data: CalendarRangeData(workShifts: [], events: []),
          ),
          friend: _accessFriend(),
          service: _accessService([error], []),
        ),
      );
      await tester.pumpAndSettle();
      await openCalendarDetails(tester);
      expect(find.byType(CupertinoAlertDialog), findsOneWidget);
      expect(find.text(error.message), findsOneWidget);
      expect(
        find.byKey(const ValueKey('calendar-hidden-schedule-content')),
        findsNothing,
      );
    });
  }

  testWidgets('조회 중 공유가 거절되면 달력을 유지하고 이전 일정을 숨긴다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final requests = <RequestOptions>[];
    final data = _emptyCalendar();
    data['data']['events'] = <dynamic>[
      {
        'event_id': 'old-event',
        'title': '이전에 공유된 일정',
        'all_day': false,
        'start_at': DateTime.now().toIso8601String(),
        'end_at': DateTime.now()
            .add(const Duration(hours: 1))
            .toIso8601String(),
        'visibility_level': 1,
      },
    ];
    await tester.pumpWidget(
      _buildTestApp(
        screen_height: 800,
        response: CalendarRangeResponse(
          success: true,
          data: CalendarRangeData(workShifts: [], events: []),
        ),
        friend: _accessFriend(),
        service: _accessService([data, _accessDenied()], requests),
      ),
    );
    await tester.pumpAndSettle();
    await openCalendarDetails(tester);
    expect(find.text('이전에 공유된 일정'), findsOneWidget);
    expect(findCalendarEventDots(), findsWidgets);
    final card = find.byKey(
      const ValueKey('friend-selected-day-schedule-card'),
    );
    final card_rect = tester.getRect(card);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(FriendCalendarPage)),
    );
    final refresh = container
        .read(friendCalendarRangeProvider('access-friend').notifier)
        .refreshMonth(DateTime.now());
    await tester.pumpAndSettle();
    await refresh;
    expect(find.text('이전에 공유된 일정'), findsNothing);
    expect(findCalendarEventDots(), findsNothing);
    expect(tester.getRect(card), card_rect);
    expect(find.byType(CalendarEmptySchedule), findsNothing);
    expect(find.byKey(const ValueKey('selected-day-header')), findsOneWidget);
    expect(find.byKey(const ValueKey('friend-calendar')), findsOneWidget);
    expect(find.byType(CupertinoAlertDialog), findsNothing);
    expect(
      container
          .read(friendCalendarRangeProvider('access-friend'))
          .events_by_date,
      isEmpty,
    );
  });

  for (final scenario in [
    (size: Size(375, 667), scale: 1.0, brightness: Brightness.light),
    (size: Size(320, 568), scale: 2.0, brightness: Brightness.light),
    (size: Size(844, 390), scale: 2.0, brightness: Brightness.dark),
    (size: Size(768, 1024), scale: 1.0, brightness: Brightness.dark),
  ]) {
    testWidgets('공유 거절은 작은 화면·큰 글자·하단 탭에서도 빈 일정과 달력을 표시한다 $scenario', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(scenario.size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final requests = <RequestOptions>[];
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            friendServiceProvider.overrideWithValue(
              _accessService([_accessDenied(), _accessDenied()], requests),
            ),
          ],
          child: CupertinoApp(
            theme: CupertinoThemeData(brightness: scenario.brightness),
            home: MediaQuery(
              data: MediaQueryData(
                size: scenario.size,
                padding: const EdgeInsets.only(top: 44, bottom: 34),
                textScaler: TextScaler.linear(scenario.scale),
                disableAnimations: true,
              ),
              child: AppTabNavigation(
                selectTab: (_) {},
                onOpenFriends: (_, _) {},
                bottom_inset: 96,
                child: FriendCalendarPage(friend: _accessFriend()),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await openCalendarDetails(tester);
      final check = find.byKey(const ValueKey('friend-calendar-today-button'));
      await tester.ensureVisible(check);
      await tester.pumpAndSettle();
      expect(tester.getSize(check).height, greaterThanOrEqualTo(44));
      expect(tester.getSize(check).width, greaterThanOrEqualTo(44));
      expect(
        tester.getRect(check).bottom,
        lessThanOrEqualTo(scenario.size.height - 96),
      );
      expect(find.byType(CupertinoAlertDialog), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('일정 목록 스크롤이 친구 이름 헤더의 배경을 바꾸지 않는다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final now = DateTime.now();
    final start_at = DateTime(now.year, now.month, now.day, 12);
    final response = CalendarRangeResponse(
      success: true,
      data: CalendarRangeData(
        workShifts: const [],
        events: List.generate(
          20,
          (index) => EventApiModel(
            eventId: 'scroll-$index',
            title: '일정 $index',
            allDay: false,
            startAt: start_at,
            endAt: start_at.add(const Duration(hours: 1)),
            visibilityLevel: 1,
          ),
        ),
      ),
    );
    await tester.pumpWidget(
      _buildTestApp(
        screen_height: 800,
        response: response,
        friend: FriendModel(
          userId: 'scroll-friend',
          name: '스크롤 친구',
          email: 'scroll@example.com',
          friendLevel: 1,
          canView: true,
          createdAt: now,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await openCalendarDetails(tester);
    await verifyCalendarHeaderOnScroll(
      tester,
      calendar: find.byKey(const ValueKey('friend-calendar')),
      list: find.descendant(
        of: find.byKey(const ValueKey('friend-selected-day-schedule-card')),
        matching: find.byType(SingleChildScrollView),
      ),
    );
  });

  testWidgets('설정 저장 후 친구 목록을 새로고침하고 최신 설정으로 재진입한다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final now = DateTime.now();
    final response = CalendarRangeResponse(
      success: true,
      data: CalendarRangeData(workShifts: const [], events: const []),
    );
    final friend = FriendModel(
      userId: 'friend-refresh',
      name: '새로고침 친구',
      email: 'refresh@example.com',
      friendLevel: 0,
      canView: true,
      createdAt: now,
    );
    final refreshed_friend = FriendModel(
      userId: friend.userId,
      name: friend.name,
      email: friend.email,
      friendLevel: friend.friendLevel,
      canView: false,
      createdAt: friend.createdAt,
    );
    final service = _RefreshingFriendService(response, refreshed_friend);

    await tester.pumpWidget(
      _buildTestApp(
        screen_height: 800,
        response: response,
        friend: friend,
        service: service,
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.pumpAndSettle();
    await openCalendarDetails(tester);

    await tester.tap(find.byIcon(CupertinoIcons.gear));
    await tester.pumpAndSettle();
    expect(
      tester.widget<CupertinoSwitch>(find.byType(CupertinoSwitch)).value,
      isTrue,
    );

    await tester.tap(find.byType(CupertinoSwitch));
    await tester.pump();
    await tester.tap(find.text('저장'));
    await tester.pumpAndSettle();

    expect(service.get_friends_call_count, 1);
    expect(find.byKey(const ValueKey('friend-calendar')), findsOneWidget);

    await tester.tap(find.byIcon(CupertinoIcons.gear));
    await tester.pumpAndSettle();

    expect(
      tester.widget<CupertinoSwitch>(find.byType(CupertinoSwitch)).value,
      isFalse,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('750px 미만 친구 캘린더는 카드 유무와 무관하게 3주 보기로 고정한다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 740));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final now = DateTime.now();
    final response = CalendarRangeResponse(
      success: true,
      data: CalendarRangeData(workShifts: const [], events: const []),
    );
    final friend = FriendModel(
      userId: 'friend-short-screen',
      name: '작은 화면 친구',
      email: 'short@example.com',
      friendLevel: 0,
      canView: true,
      createdAt: now,
    );

    await tester.pumpWidget(
      _buildTestApp(screen_height: 740, response: response, friend: friend),
    );
    await tester.pump();
    await tester.pump();
    await tester.pumpAndSettle();
    final calendar = find.byKey(const ValueKey('friend-calendar'));
    expect(
      tester.widget<TableCalendar>(calendar).calendarFormat,
      CalendarFormat.threeWeeks,
    );
    expect(find.byType(CalendarScheduleCard), findsNothing);
    await openCalendarDetails(tester);

    expect(
      tester.widget<TableCalendar>(calendar).calendarFormat,
      CalendarFormat.threeWeeks,
    );

    await tester.tap(find.byIcon(CupertinoIcons.chevron_right));
    await tester.pumpAndSettle();

    expect(
      tester.widget<TableCalendar>(calendar).calendarFormat,
      CalendarFormat.threeWeeks,
    );
    await dismissCalendarDetails(tester);
    expect(find.byType(CalendarScheduleCard), findsNothing);
    expect(
      tester.widget<TableCalendar>(calendar).calendarFormat,
      CalendarFormat.threeWeeks,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('750px 친구 캘린더는 기존 월 보기를 유지한다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 750));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final now = DateTime.now();
    final response = CalendarRangeResponse(
      success: true,
      data: CalendarRangeData(workShifts: const [], events: const []),
    );
    final friend = FriendModel(
      userId: 'friend-boundary-screen',
      name: '경계 화면 친구',
      email: 'boundary@example.com',
      friendLevel: 0,
      canView: true,
      createdAt: now,
    );

    await tester.pumpWidget(
      _buildTestApp(screen_height: 750, response: response, friend: friend),
    );
    await tester.pump();
    await tester.pump();
    await tester.pumpAndSettle();
    await openCalendarDetails(tester);

    final calendar = find.byKey(const ValueKey('friend-calendar'));
    expect(
      tester.widget<TableCalendar>(calendar).calendarFormat,
      CalendarFormat.month,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('친구 캘린더가 공용 캐시의 공휴일 색상과 이름을 표시한다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final now = DateTime.now();
    final selected_date = DateTime(now.year, now.month, now.day);
    KoreanHolidays.setHolidayFetcherForTesting((year, month) async {
      return {selected_date: '테스트 공휴일'};
    });

    final response = CalendarRangeResponse(
      success: true,
      data: CalendarRangeData(workShifts: const [], events: const []),
    );
    final friend = FriendModel(
      userId: 'friend-holiday',
      name: '공휴일 친구',
      email: 'holiday@example.com',
      friendLevel: 0,
      canView: true,
      createdAt: selected_date,
    );

    await tester.pumpWidget(
      _buildTestApp(screen_height: 800, response: response, friend: friend),
    );
    await tester.pump();
    await tester.pump();
    await tester.pumpAndSettle();
    await openCalendarDetails(tester);

    final calendar = tester.widget<TableCalendar>(
      find.byKey(const ValueKey('friend-calendar')),
    );
    expect(calendar.holidayPredicate?.call(selected_date), isTrue);
    expect(find.text('테스트 공휴일'), findsOneWidget);

    expectCalendarDateColor(tester, selected_date, AppTheme.accent_red_color);
    expect(tester.takeException(), isNull);
  });

  testWidgets('친구 캘린더가 메인 달력 규칙과 읽기 전용 일정 카드를 사용한다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final now = DateTime.now();
    final selected_date = DateTime(now.year, now.month, now.day);
    final response = CalendarRangeResponse(
      success: true,
      data: CalendarRangeData(
        workShifts: [
          WorkShiftApiModel(
            workShiftId: 'shift-1',
            workDate: selected_date,
            shiftTypeCode: 'D',
            shiftTypeName: '데이',
            shiftTypeColor: 0xFFFF8A00,
            startTime: '06:30:00',
            endTime: '15:00:00',
            createdAt: selected_date,
            updatedAt: selected_date,
          ),
        ],
        events: [
          EventApiModel(
            eventId: 'event-1',
            title: '개인 일정',
            allDay: false,
            startAt: selected_date.add(const Duration(hours: 18)),
            endAt: selected_date.add(const Duration(hours: 19)),
            visibilityLevel: 0,
          ),
        ],
      ),
    );
    final friend = FriendModel(
      userId: 'friend-1',
      name: '박현서',
      email: 'friend@example.com',
      friendLevel: 0,
      canView: true,
      createdAt: selected_date,
    );

    await tester.pumpWidget(
      _buildTestApp(screen_height: 800, response: response, friend: friend),
    );
    await tester.pump();
    await tester.pump();
    await tester.pumpAndSettle();
    await openCalendarDetails(tester);

    expect(tester.takeException(), isNull);
    expect(find.text('박현서'), findsOneWidget);
    expect(find.text('friend@example.com'), findsNothing);
    expect(find.text('일정 2개'), findsOneWidget);
    expect(
      tester.getSize(find.byKey(const ValueKey('selected-day-header'))).height,
      greaterThanOrEqualTo(44),
    );
    expect(find.text('2개의 일정'), findsNothing);
    expect(find.text('데이'), findsOneWidget);
    expect(find.text('06:30 - 15:00'), findsOneWidget);
    expect(find.text('개인 일정'), findsOneWidget);

    final schedule_card = find.byKey(
      const ValueKey('friend-selected-day-schedule-card'),
    );
    final calendar = find.byType(TableCalendar);
    final calendar_table = find.descendant(
      of: calendar,
      matching: find.byType(Table),
    );
    final calendar_to_schedule_gap =
        tester.getTopLeft(schedule_card).dy -
        tester.getBottomLeft(calendar_table).dy;
    expect(calendar_to_schedule_gap, 12);

    final schedule_card_bottom = tester.getBottomRight(schedule_card).dy;
    expect(800 - schedule_card_bottom, greaterThanOrEqualTo(16));

    final saturday_label = find.descendant(
      of: calendar,
      matching: find.text('토'),
    );
    final saturday_text = tester.widget<Text>(saturday_label);
    expect(saturday_text.style?.color, AppTheme.primary_color);

    final selected_cell = find.byKey(
      ValueKey(
        'CellContent-${selected_date.year}-${selected_date.month}-${selected_date.day}',
      ),
    );
    final selection_box = find.descendant(
      of: selected_cell,
      matching: find.byWidgetPredicate((widget) {
        if (widget is! AnimatedContainer) return false;
        final decoration = widget.decoration;
        return decoration is BoxDecoration && decoration.border != null;
      }),
    );
    final selection_widget = tester.widget<AnimatedContainer>(selection_box);
    final selection_decoration = selection_widget.decoration! as BoxDecoration;
    expect(selection_decoration.shape, BoxShape.rectangle);
    final selection_border = selection_decoration.border! as Border;
    expect(
      selection_decoration.color,
      AppTheme.primary_color.withValues(alpha: 0.08),
    );
    expect(selection_border.top.color, AppTheme.primary_dark_color);
    expect(selection_border.top.width, 2);

    final saturday = _firstWeekdayOfMonth(selected_date, DateTime.saturday);
    final saturday_cell = find.byKey(
      ValueKey(
        'CellContent-${saturday.year}-${saturday.month}-${saturday.day}',
      ),
    );
    await tester.tapAt(tester.getCenter(saturday_cell));
    await tester.pump(const Duration(milliseconds: 200));
    expectCalendarDateColor(tester, saturday, AppTheme.primary_color);

    final sunday = _firstWeekdayOfMonth(selected_date, DateTime.sunday);
    final sunday_cell = find.byKey(
      ValueKey('CellContent-${sunday.year}-${sunday.month}-${sunday.day}'),
    );
    await tester.tapAt(tester.getCenter(sunday_cell));
    await tester.pump(const Duration(milliseconds: 200));
    expectCalendarDateColor(tester, sunday, AppTheme.accent_red_color);

    final last_day = DateTime(selected_date.year, selected_date.month + 1, 0);
    final last_day_cell = find.byKey(
      ValueKey(
        'CellContent-${last_day.year}-${last_day.month}-${last_day.day}',
      ),
    );
    await tester.tapAt(tester.getCenter(last_day_cell));
    await tester.pumpAndSettle();

    final last_row_selection_box = find.descendant(
      of: last_day_cell,
      matching: find.byWidgetPredicate((widget) {
        if (widget is! AnimatedContainer) return false;
        final decoration = widget.decoration;
        return decoration is BoxDecoration && decoration.border != null;
      }),
    );
    final selection_box_bottom = tester
        .getBottomRight(last_row_selection_box)
        .dy;
    final calendar_bottom = tester.getBottomLeft(calendar).dy;
    expect(selection_box_bottom, lessThanOrEqualTo(calendar_bottom));

    if (isSameDay(last_day, selected_date)) {
      tester.widget<TableCalendar>(calendar).onDaySelected!(sunday, sunday);
      await tester.pumpAndSettle();
    }
    final future_month = DateTime(
      selected_date.year,
      selected_date.month + 3,
      1,
    );
    final future_month_text =
        '${future_month.year}.${future_month.month.toString().padLeft(2, '0')}';
    for (var move_count = 0; move_count < 3; move_count++) {
      await tester.tap(find.byIcon(CupertinoIcons.chevron_right));
      await tester.pumpAndSettle();
    }
    expect(find.text(future_month_text), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(
      find.byKey(const ValueKey('friend-calendar-today-button')),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final today_calendar = tester.widget<TableCalendar>(calendar);
    expect(isSameDay(today_calendar.focusedDay, selected_date), isTrue);
    expect(today_calendar.selectedDayPredicate!(selected_date), isTrue);
    expect(
      find.text(DateFormat('M월 d일 EEEE', 'ko_KR').format(selected_date)),
      findsOneWidget,
    );

    final month_text =
        '${selected_date.year}.${selected_date.month.toString().padLeft(2, '0')}';
    await tester.tap(find.text(month_text));
    await tester.pumpAndSettle();
    expect(find.text('날짜 이동'), findsOneWidget);
  });
}

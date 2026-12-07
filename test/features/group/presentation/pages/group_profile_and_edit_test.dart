// ignore_for_file: constant_identifier_names, non_constant_identifier_names

import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shift_mate/core/constants/app_constants.dart';
import 'package:shift_mate/core/theme/app_theme.dart';
import 'package:shift_mate/core/widgets/profile_image.dart';
import 'package:shift_mate/features/friend/data/models/friend_model.dart';
import 'package:shift_mate/features/friend/data/services/friend_service.dart';
import 'package:shift_mate/features/group/application/group_providers.dart';
import 'package:shift_mate/features/group/data/datasources/group_remote_datasource.dart';
import 'package:shift_mate/features/group/data/repositories/group_repository_impl.dart';
import 'package:shift_mate/features/group/domain/entities/group_models.dart';
import 'package:shift_mate/features/group/domain/repositories/group_repository.dart';
import 'package:shift_mate/features/group/presentation/pages/group_calendar_page.dart';
import 'package:shift_mate/features/group/presentation/pages/group_create_page.dart';
import 'package:shift_mate/features/group/presentation/pages/group_edit_page.dart';
import 'package:shift_mate/features/group/presentation/pages/group_invite_page.dart';
import 'package:shift_mate/features/group/presentation/pages/group_management_page.dart';
import 'package:shift_mate/features/group/presentation/widgets/group_room_list_view.dart';
import 'package:shift_mate/features/group/presentation/widgets/group_timezone_picker.dart';
import 'package:timezone/data/latest.dart' as timezone_data;

import '../../../../helpers/calendar_header_assertions.dart';

const _group_id = 'group-1';
const _timezone = 'America/New_York';
const _members = [
  GroupUserSummary(
    user_id: 'photo',
    name: '정상 멤버',
    profile_image_url: '/api/v1/profile-images/photo',
  ),
  GroupUserSummary(
    user_id: 'denied',
    name: '비공개 멤버',
    profile_image_url: '/api/v1/profile-images/denied',
  ),
  GroupUserSummary(
    user_id: 'error',
    name: '오류 멤버',
    profile_image_url: '/api/v1/profile-images/error',
  ),
  GroupUserSummary(user_id: 'empty', name: '기본 멤버'),
];

final _created_at = DateTime.utc(2026, 8, 1);

GroupDetail _groupDetail({bool empty = false}) => GroupDetail(
  group_id: _group_id,
  name: '우리 병동',
  timezone: _timezone,
  my_role: GroupRole.owner,
  member_count: empty ? 1 : _members.length,
  members: [
    if (empty)
      GroupMember(
        user_id: 'inviter',
        name: '소유자',
        role: GroupRole.owner,
        joined_at: _created_at,
      )
    else
      for (final member in _members)
        GroupMember(
          user_id: member.user_id,
          name: member.name,
          profile_image_url: member.profile_image_url,
          role: member.user_id == 'photo' ? GroupRole.owner : GroupRole.member,
          joined_at: _created_at,
        ),
  ],
  created_by_user_id: 'photo',
  created_at: _created_at,
  updated_at: _created_at,
);

class _GroupRepository implements GroupRepository {
  @override
  Future<PaginatedGroups> getGroups({int page = 1, int limit = 20}) async => (
    groups: [
      GroupSummary(
        group_id: _group_id,
        name: '우리 병동',
        timezone: _timezone,
        my_role: GroupRole.owner,
        member_count: _members.length,
        members_preview: _members,
        created_at: _created_at,
        updated_at: _created_at,
      ),
    ],
    pagination: const GroupPagination(
      page: 1,
      limit: 20,
      total: 1,
      total_pages: 1,
    ),
  );

  @override
  Future<GroupDetail> getGroupDetail(String group_id) async => _groupDetail();

  @override
  Future<GroupCalendarRange> getGroupCalendarRange({
    required String group_id,
    required DateTime start_date,
    required DateTime end_date,
  }) async => GroupCalendarRange(
    group: const GroupCalendarHeader(
      group_id: _group_id,
      name: '우리 병동',
      timezone: _timezone,
    ),
    start_date: '2026-07-01',
    end_date: '2026-09-30',
    members: [
      for (final member in _groupDetail().members)
        GroupCalendarMember(
          user_id: member.user_id,
          name: member.name,
          profile_image_url: member.profile_image_url,
          role: member.role,
          joined_at: member.joined_at,
          calendar_access: member.user_id == 'denied'
              ? CalendarAccess.denied
              : CalendarAccess.visible,
        ),
    ],
    work_shifts: const [],
    events: const [],
  );

  @override
  Future<PaginatedGroupInvitations> getGroupInvitations({
    required String group_id,
    GroupInvitationStatus? status,
    int page = 1,
    int limit = 20,
  }) async => (
    invitations: const <GroupInvitation>[],
    pagination: const GroupPagination(
      page: 1,
      limit: 20,
      total: 0,
      total_pages: 0,
    ),
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FriendsService extends FriendService {
  _FriendsService() : super(Dio());

  @override
  Future<FriendsResponse> getFriends({int page = 1, int limit = 20}) async =>
      FriendsResponse(
        success: true,
        data: FriendsData(
          friends: [
            for (final member in _members)
              FriendModel(
                userId: member.user_id,
                name: member.name,
                email: '${member.user_id}@example.test',
                profileImageUrl: member.profile_image_url,
                friendLevel: 1,
                canView: true,
                createdAt: _created_at,
              ),
          ],
          pagination: PaginationInfo(
            page: 1,
            limit: 20,
            total: _members.length,
            totalPages: 1,
          ),
        ),
      );
}

void main() {
  setUpAll(() async {
    timezone_data.initializeTimeZones();
    await initializeDateFormatting('ko_KR');
  });

  final png = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
  );

  for (final scenario in [
    (
      name: '그룹 목록',
      page: CupertinoPageScaffold(child: GroupRoomListView(onGroupTap: (_) {})),
    ),
    (
      name: '그룹 달력',
      page: GroupCalendarPage(
        group_id: _group_id,
        initial_date: DateTime(2026, 8, 2),
      ),
    ),
    (name: '그룹 정보', page: const GroupManagementPage(group_id: _group_id)),
    (name: '그룹 만들기', page: const GroupCreatePage()),
    (name: '친구 초대', page: GroupInvitePage(group: _groupDetail(empty: true))),
  ]) {
    testWidgets('${scenario.name}에서 실제 사진과 누락·실패 이니셜을 원형으로 표시한다', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 1024));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final requested_urls = <String>[];
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            groupRepositoryProvider.overrideWithValue(_GroupRepository()),
            friendServiceProvider.overrideWithValue(_FriendsService()),
            profileImageBytesProvider.overrideWith((ref, url) async {
              requested_urls.add(Uri.parse(url).path);
              if (url.endsWith('/error')) throw StateError('이미지 로드 실패');
              return png;
            }),
          ],
          child: CupertinoApp(theme: AppTheme.lightTheme, home: scenario.page),
        ),
      );
      await tester.pumpAndSettle();

      if (scenario.page is GroupCalendarPage) {
        await openCalendarDetails(tester);
        await tester.pumpAndSettle();
        expect(find.text('캘린더 공개 안 함'), findsOneWidget);
      }

      expect(find.byType(ProfileImage), findsNWidgets(_members.length));
      for (final member in _members) {
        final profile = find.byWidgetPredicate(
          (widget) =>
              widget is ProfileImage &&
              widget.image_url == (member.profile_image_url ?? ''),
        );
        expect(profile, findsOneWidget);
        expect(
          find.ancestor(of: profile, matching: find.byType(ClipOval)),
          findsOneWidget,
        );
        final succeeds =
            member.user_id == 'photo' || member.user_id == 'denied';
        final image = find.descendant(
          of: profile,
          matching: find.byType(Image),
        );
        if (succeeds) {
          expect(image, findsOneWidget);
          expect(tester.widget<Image>(image).image, isA<MemoryImage>());
          expect(tester.widget<Image>(image).fit, BoxFit.cover);
          expect(tester.getSize(image).width, tester.getSize(image).height);
        } else {
          expect(image, findsNothing);
          expect(
            find.descendant(of: profile, matching: find.text(member.name[0])),
            findsOneWidget,
          );
        }
      }
      expect(
        requested_urls,
        unorderedEquals(
          _members
              .map((member) => member.profile_image_url)
              .whereType<String>(),
        ),
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('그룹 편집 시간대 플래그는 실제 PATCH 키와 기존 시간대 보존을 제어한다', (tester) async {
    final updates = <Map<String, dynamic>>[];
    var stored_timezone = _timezone;
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test'));
    addTearDown(dio.close);
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          Map<String, dynamic> response;
          if (options.method == 'PATCH') {
            final data = Map<String, dynamic>.from(options.data as Map);
            updates.add(data);
            stored_timezone = data['timezone'] as String? ?? stored_timezone;
            response = {
              'group': {
                'group_id': _group_id,
                'name': data['name'],
                'timezone': stored_timezone,
                'my_role': 'OWNER',
                'member_count': 1,
                'members': [
                  {
                    'user_id': 'photo',
                    'name': '소유자',
                    'role': 'OWNER',
                    'joined_at': _created_at.toIso8601String(),
                  },
                ],
                'created_by_user_id': 'photo',
                'created_at': _created_at.toIso8601String(),
                'updated_at': _created_at.toIso8601String(),
              },
            };
          } else {
            expect(options.method, 'GET');
            expect(options.path, '/groups');
            response = {
              'groups': [],
              'pagination': {
                'page': 1,
                'limit': 20,
                'total': 0,
                'total_pages': 0,
              },
            };
          }
          handler.resolve(
            Response<Map<String, dynamic>>(
              requestOptions: options,
              statusCode: 200,
              data: {'success': true, 'data': response},
            ),
          );
        },
      ),
    );
    bool? result;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          groupRepositoryProvider.overrideWithValue(
            GroupRepositoryImpl(DioGroupRemoteDataSource(dio)),
          ),
        ],
        child: CupertinoApp(
          theme: AppTheme.lightTheme,
          home: Builder(
            builder: (context) => CupertinoPageScaffold(
              child: Center(
                child: CupertinoButton(
                  child: const Text('편집 열기'),
                  onPressed: () async {
                    result = await Navigator.of(context).push<bool>(
                      CupertinoPageRoute(
                        builder: (_) => GroupEditPage(group: _groupDetail()),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('편집 열기'));
    await tester.pumpAndSettle();

    final timezone_field = find.byKey(
      const ValueKey('group-edit-timezone-field'),
    );
    const show_timezone = AppConstants.group_edit_timezone_enabled;
    expect(timezone_field, show_timezone ? findsOneWidget : findsNothing);
    expect(find.text('시간대'), show_timezone ? findsOneWidget : findsNothing);
    expect(
      find.text('캘린더 날짜와 이벤트 시간은 이 시간대를 기준으로 표시됩니다.'),
      show_timezone ? findsOneWidget : findsNothing,
    );
    if (show_timezone) {
      await tester.tap(timezone_field);
      await tester.pumpAndSettle();
      expect(find.byType(GroupTimezonePicker), findsOneWidget);
      await tester.enterText(find.byType(CupertinoSearchTextField), '서울');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('group-timezone-Asia/Seoul')));
      await tester.pumpAndSettle();
    }

    final name = find.byKey(const ValueKey('group-edit-name-field'));
    final save = find.byKey(const ValueKey('group-edit-submit-button'));
    await tester.enterText(name, '  ');
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('그룹 이름을 입력해주세요.'), findsOneWidget);
    expect(updates, isEmpty);
    await tester.enterText(name, '  새 병동  ');
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(updates.single, {
      'name': '새 병동',
      if (show_timezone) 'timezone': 'Asia/Seoul',
    });
    expect(stored_timezone, show_timezone ? 'Asia/Seoul' : _timezone);
    expect(result, isTrue);
    expect(find.text('편집 열기'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

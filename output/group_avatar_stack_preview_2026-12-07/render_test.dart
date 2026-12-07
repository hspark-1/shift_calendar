// ignore_for_file: non_constant_identifier_names

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shift_mate/core/navigation/main_tab_page.dart';
import 'package:shift_mate/core/theme/app_theme.dart';
import 'package:shift_mate/core/widgets/profile_image.dart';
import 'package:shift_mate/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:shift_mate/features/auth/presentation/providers/auth_provider.dart';
import 'package:shift_mate/features/calendar/data/services/calendar_service.dart';
import 'package:shift_mate/features/calendar/presentation/providers/shift_types_provider.dart';
import 'package:shift_mate/features/friend/presentation/providers/friend_provider.dart';
import 'package:shift_mate/features/friend/presentation/providers/notification_provider.dart';
import 'package:shift_mate/features/group/application/group_providers.dart';
import 'package:shift_mate/features/group/domain/entities/group_models.dart';
import 'package:shift_mate/features/group/domain/repositories/group_repository.dart';

import '../../artifacts/design_update_2026-11-10/render_update_test.dart'
    as fixtures;

class _PreviewRepository implements GroupRepository {
  _PreviewRepository(this.counts);
  final List<int> counts;

  @override
  Future<PaginatedGroups> getGroups({int page = 1, int limit = 20}) async => (
    groups: [
      for (final count in counts)
        GroupSummary(
          group_id: 'group-$count',
          name: '$count명 그룹',
          timezone: 'Asia/Seoul',
          my_role: GroupRole.member,
          member_count: count,
          // 서버 계약대로 최대 4명만 포함한다.
          members_preview: [
            for (var index = 0; index < count.clamp(0, 4); index++)
              GroupUserSummary(
                user_id: 'sample-$index',
                name: '샘플 $index',
                profile_image_url: '/api/v1/profile-images/sample-$index',
              ),
          ],
          created_at: DateTime(2026, 12, 7),
          updated_at: DateTime(2026, 12, 7),
        ),
    ],
    pagination: GroupPagination(
      page: 1,
      limit: 20,
      total: counts.length,
      total_pages: 1,
    ),
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// 실제 사용자 사진 대신 명확하게 구분되는 테스트 전용 모의 초상 이미지.
Future<Uint8List> _portrait(int index) async {
  const backgrounds = [
    Color(0xFFA6CADC),
    Color(0xFFEAC1AD),
    Color(0xFFB5CBBD),
    Color(0xFFD1C7E8),
  ];
  const shirts = [
    Color(0xFF2E678B),
    Color(0xFF8D4C68),
    Color(0xFF386F55),
    Color(0xFF524E9E),
  ];
  const skin = [
    Color(0xFFF6D2AA),
    Color(0xFFF2C6A8),
    Color(0xFFD9A06C),
    Color(0xFFF2D1BC),
  ];
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  void circle(double x, double y, double r, Color color) =>
      canvas.drawCircle(Offset(x, y), r, Paint()..color = color);
  void oval(double x, double y, double w, double h, Color color) =>
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, y), width: w, height: h),
        Paint()..color = color,
      );
  canvas.drawRect(
    const Rect.fromLTWH(0, 0, 120, 120),
    Paint()..color = backgrounds[index],
  );
  oval(60, 121, 102, 91, shirts[index]);
  oval(60, 51, index.isOdd ? 66 : 57, 75, const Color(0xFF372C27));
  oval(60, 57, 47, 57, skin[index]);
  oval(60, 38, 48, 20, const Color(0xFF372C27));
  circle(50, 56, 2.4, const Color(0xFF352B28));
  circle(70, 56, 2.4, const Color(0xFF352B28));
  canvas.drawArc(
    const Rect.fromLTWH(52, 62, 16, 12),
    0.15,
    2.7,
    false,
    Paint()
      ..color = const Color(0xFF98574E)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke,
  );
  final picture = recorder.endRecording();
  final image = await picture.toImage(120, 120);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  picture.dispose();
  return bytes!.buffer.asUint8List();
}

void main() {
  testWidgets('실제 그룹 탭의 1~20명 아바타 개수·위치·인원 표기 검증 및 렌더', (tester) async {
    await initializeDateFormatting('ko_KR');
    for (final entry in {
      'Cafe24SsurroundAir': 'assets/fonts/Cafe24SsurroundAir-v1.1.ttf',
      'Cafe24Ssurround': 'assets/fonts/Cafe24Ssurround-v2.0.ttf',
      'packages/cupertino_icons/CupertinoIcons':
          'packages/cupertino_icons/assets/CupertinoIcons.ttf',
    }.entries) {
      await (FontLoader(
        entry.key,
      )..addFont(rootBundle.load(entry.value))).load();
    }
    final portraits = (await tester.runAsync(
      () => Future.wait(List.generate(4, _portrait)),
    ))!;
    final measurements = <String, Object>{};
    for (final scenario in [
      (name: 'normal', size: const Size(390, 844), counts: [1, 2, 4, 5, 8, 20]),
      (name: 'small', size: const Size(320, 568), counts: [4, 8, 20]),
    ]) {
      await tester.binding.setSurfaceSize(scenario.size);
      // ignore: invalid_use_of_visible_for_testing_member
      SharedPreferences.setMockInitialValues({});
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(
            fixtures.AuditAuthRepository(),
          ),
          calendarServiceProvider.overrideWithValue(
            fixtures.AuditCalendarService(),
          ),
          shiftTypesProvider.overrideWith((ref) async => []),
          friendListProvider.overrideWith(
            (ref) => fixtures.AuditFriendNotifier(),
          ),
          notificationProvider.overrideWith(
            (ref) => fixtures.AuditNotificationNotifier(),
          ),
          groupRepositoryProvider.overrideWithValue(
            _PreviewRepository(scenario.counts),
          ),
          profileImageBytesProvider.overrideWith(
            (ref, url) async => portraits[int.parse(url.split('-').last)],
          ),
        ],
      );
      await container.read(authProvider.notifier).checkAuthStatus();
      final capture_key = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: capture_key,
          child: UncontrolledProviderScope(
            container: container,
            child: CupertinoApp(
              debugShowCheckedModeBanner: false,
              theme: AppTheme.lightTheme,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  size: scenario.size,
                  padding: EdgeInsets.only(
                    top: scenario.name == 'normal' ? 47 : 20,
                    bottom: scenario.name == 'normal' ? 34 : 0,
                  ),
                  viewPadding: EdgeInsets.only(
                    top: scenario.name == 'normal' ? 47 : 20,
                    bottom: scenario.name == 'normal' ? 34 : 0,
                  ),
                  disableAnimations: true,
                ),
                child: child!,
              ),
              home: const MainTabPage(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('main-tab-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('group-room-footer-button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('group-room-api-list')), findsOneWidget);
      // Image.memory가 실제 픽셀 디코딩을 완료하도록 기다린 뒤 캡처한다.
      await tester.runAsync(
        () => Future.wait([
          for (final portrait in portraits)
            precacheImage(MemoryImage(portrait), capture_key.currentContext!),
        ]),
      );
      await tester.pumpAndSettle();
      final rows = <Map<String, Object>>[];
      for (final count in scenario.counts) {
        final card = find.byKey(ValueKey('group-room-card-group-$count'));
        expect(card, findsOneWidget);
        final profiles = find.descendant(
          of: card,
          matching: find.byType(ProfileImage),
        );
        final shown = count.clamp(0, 4);
        expect(profiles, findsNWidgets(shown));
        expect(
          find.descendant(of: card, matching: find.byType(Image)),
          findsNWidgets(shown),
        );
        expect(
          find.descendant(of: card, matching: find.text('$count명 · 멤버')),
          findsOneWidget,
        );
        final first = tester.getRect(profiles.first);
        final last = tester.getRect(profiles.last);
        expect(first.width, 30);
        expect(first.height, 30);
        expect(last.left - first.left, (shown - 1) * 22.0);
        expect(
          find.descendant(of: card, matching: find.textContaining('+')),
          findsNothing,
        );
        rows.add({
          'member_count': count,
          'avatar_count': shown,
          'avatar_diameter': 34,
          'image_diameter': first.width,
          'avatar_stack_width': 34 + (shown - 1) * 22,
          'adjacent_overlap': 12,
        });
      }
      expect(tester.takeException(), isNull);
      measurements[scenario.name] = rows;
      await tester.runAsync(() async {
        final boundary =
            capture_key.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final capture = await boundary.toImage(pixelRatio: 2);
        final bytes = await capture.toByteData(format: ui.ImageByteFormat.png);
        await File(
          'output/group_avatar_stack_preview_2026-12-07/${scenario.name}.png',
        ).writeAsBytes(bytes!.buffer.asUint8List());
        capture.dispose();
      });
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      container.dispose();
    }
    await tester.runAsync(
      () => File(
        'output/group_avatar_stack_preview_2026-12-07/measurements.json',
      ).writeAsString(const JsonEncoder.withIndent('  ').convert(measurements)),
    );
    await tester.binding.setSurfaceSize(null);
  });
}

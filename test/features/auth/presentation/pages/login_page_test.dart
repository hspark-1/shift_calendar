// ignore_for_file: non_constant_identifier_names

import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_mate/core/theme/app_theme.dart';
import 'package:shift_mate/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:shift_mate/features/auth/data/services/google_login_service.dart';
import 'package:shift_mate/features/auth/data/services/naver_login_service.dart';
import 'package:shift_mate/features/auth/domain/entities/user.dart';
import 'package:shift_mate/features/auth/domain/entities/profile_image_upload.dart';
import 'package:shift_mate/features/auth/presentation/pages/login_page.dart';

class _PendingGoogleAuthRepository implements AuthRepository {
  final google_login_completer = Completer<AuthResponse>();

  @override
  Future<String?> getAccessToken() async => null;

  @override
  Future<User> getProfile() => throw UnimplementedError();

  @override
  Future<bool> isLoggedIn() async => false;

  @override
  Future<AuthResponse> loginWithApple() => throw UnimplementedError();

  @override
  Future<AuthResponse> loginWithGoogle() => google_login_completer.future;

  @override
  Future<AuthResponse> loginWithKakao() => throw UnimplementedError();

  @override
  Future<AuthResponse> loginWithNaver() => throw UnimplementedError();

  @override
  Future<void> logout() async {}

  @override
  Future<void> deleteAccount(User user) async {}

  @override
  Future<AuthToken> refreshToken() => throw UnimplementedError();

  @override
  Future<User> updateProfile({
    String? name,
    String? timezone,
    String? profile_image_url,
    ProfileImageUpload? profile_image,
    String? phone,
    String? phone_verification_token,
    String? idempotency_key,
    String? job_type,
    String? workplace,
  }) => throw UnimplementedError();

  @override
  Future<User> completeProfile({
    required String name,
    required String timezone,
    required String phone,
    required String phone_verification_token,
    required String idempotency_key,
    ProfileImageUpload? profile_image,
    String? job_type,
    String? workplace,
  }) => throw UnimplementedError();
}

class _FailedNaverAuthRepository extends _PendingGoogleAuthRepository {
  @override
  Future<AuthResponse> loginWithNaver() async {
    await NaverLoginService().loginWithNaver();
    throw StateError('네이버 SDK 실패가 서버 인증으로 진행되면 안 됩니다.');
  }
}

Future<({int width, int height})> readAssetSize(String asset_path) async {
  final asset_data = await rootBundle.load(asset_path);
  final codec = await ui.instantiateImageCodec(
    asset_data.buffer.asUint8List(
      asset_data.offsetInBytes,
      asset_data.lengthInBytes,
    ),
  );
  final frame = await codec.getNextFrame();
  final image = frame.image;
  final result = (width: image.width, height: image.height);

  image.dispose();
  codec.dispose();
  return result;
}

Finder findAssetImage(String asset_path) {
  return find.byWidgetPredicate(
    (widget) =>
        widget is Image &&
        widget.image is AssetImage &&
        (widget.image as AssetImage).assetName == asset_path,
  );
}

void main() {
  testWidgets('네이버 네이티브 연결 유실은 짧은 안내만 표시하고 다시 로그인할 수 있다', (tester) async {
    var sdk_calls = 0;
    final channel = const MethodChannel('naver_login_flutter');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      expect(call.method, 'logIn');
      sdk_calls++;
      return {
        'status': 'error',
        'errorMessage':
            'Network error. Error Domain=NSURLErrorDomain Code=-1005 URL=https://nid.naver.com/oauth2.0/token private-diagnostic',
      };
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(
            _FailedNaverAuthRepository(),
          ),
        ],
        child: const CupertinoApp(home: LoginPage()),
      ),
    );
    await tester.pumpAndSettle();
    for (var attempt = 1; attempt <= 2; attempt++) {
      await tester.tap(find.byKey(const Key('naver_login_button')));
      await tester.pumpAndSettle();
      expect(
        find.text('네이버에 연결할 수 없습니다. 네트워크 상태를 확인한 후 다시 시도해주세요.'),
        findsOneWidget,
      );
      expect(find.textContaining('NSURLErrorDomain'), findsNothing);
      expect(find.textContaining('private-diagnostic'), findsNothing);
      expect(find.textContaining('https://nid.naver.com'), findsNothing);
      expect(find.byType(CupertinoActivityIndicator), findsNothing);
      expect(sdk_calls, attempt);
      await tester.tap(find.text('확인'));
      await tester.pumpAndSettle();
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('카카오·네이버·Google 원형 아이콘을 순서대로 같은 행에 표시한다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const ProviderScope(
        child: CupertinoApp(home: LoginPage(apple_login_enabled: false)),
      ),
    );
    await tester.pumpAndSettle();

    final kakao_finder = find.byKey(const Key('kakao_login_button'));
    final naver_finder = find.byKey(const Key('naver_login_button'));
    final google_finder = find.byKey(const Key('google_login_button'));
    final page_center = tester.getCenter(find.byType(CupertinoPageScaffold));

    expect(tester.getSize(kakao_finder), const Size.square(64));
    expect(tester.getSize(naver_finder), const Size.square(64));
    expect(tester.getSize(google_finder), const Size.square(64));
    expect(
      tester.getCenter(kakao_finder).dy,
      tester.getCenter(naver_finder).dy,
    );
    expect(
      tester.getCenter(naver_finder).dy,
      tester.getCenter(google_finder).dy,
    );
    expect(
      tester.getTopLeft(naver_finder).dx - tester.getTopRight(kakao_finder).dx,
      AppTheme.spacing_sm,
    );
    expect(
      tester.getTopLeft(google_finder).dx - tester.getTopRight(naver_finder).dx,
      AppTheme.spacing_sm,
    );
    expect(
      (tester.getCenter(kakao_finder).dx + tester.getCenter(google_finder).dx) /
          2,
      closeTo(page_center.dx, 0.01),
    );
    expect(
      tester.getCenter(find.byKey(const Key('social_login_buttons'))).dx,
      closeTo(page_center.dx, 0.01),
    );
    expect(find.byKey(const Key('apple_login_button')), findsNothing);

    final kakao_image = tester.widget<Image>(
      findAssetImage('assets/icons/kakao.png'),
    );
    final naver_image = tester.widget<Image>(
      findAssetImage('assets/icons/naver.png'),
    );
    final google_image = tester.widget<Image>(
      findAssetImage('assets/icons/google.png'),
    );
    expect(kakao_image.fit, BoxFit.cover);
    expect(kakao_image.excludeFromSemantics, isTrue);
    expect(
      tester.getSize(findAssetImage('assets/icons/kakao.png')),
      const Size.square(64),
    );
    expect(naver_image.fit, BoxFit.cover);
    expect(naver_image.excludeFromSemantics, isTrue);
    expect(
      tester.getSize(findAssetImage('assets/icons/naver.png')),
      const Size.square(64),
    );
    expect(google_image.fit, BoxFit.cover);
    expect(google_image.excludeFromSemantics, isTrue);
    expect(
      tester.getSize(findAssetImage('assets/icons/google.png')),
      const Size.square(64),
    );

    final semantics = tester.ensureSemantics();
    expect(find.bySemanticsLabel('카카오 로그인'), findsOneWidget);
    expect(find.bySemanticsLabel('네이버 로그인'), findsOneWidget);
    expect(find.bySemanticsLabel('Google 로그인'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('390px에서 카카오·네이버·Google·Apple을 한 줄에 순서대로 표시한다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const ProviderScope(
        child: CupertinoApp(home: LoginPage(apple_login_enabled: true)),
      ),
    );
    await tester.pumpAndSettle();

    final kakao_finder = find.byKey(const Key('kakao_login_button'));
    final naver_finder = find.byKey(const Key('naver_login_button'));
    final google_finder = find.byKey(const Key('google_login_button'));
    final apple_finder = find.byKey(const Key('apple_login_button'));
    final page_center = tester.getCenter(find.byType(CupertinoPageScaffold));
    final button_centers = [
      tester.getCenter(kakao_finder),
      tester.getCenter(naver_finder),
      tester.getCenter(google_finder),
      tester.getCenter(apple_finder),
    ];

    for (final button_finder in [
      kakao_finder,
      naver_finder,
      google_finder,
      apple_finder,
    ]) {
      expect(tester.getSize(button_finder), const Size.square(64));
    }
    expect(button_centers[0].dy, button_centers[1].dy);
    expect(button_centers[1].dy, button_centers[2].dy);
    expect(button_centers[2].dy, button_centers[3].dy);
    for (var index = 1; index < button_centers.length; index++) {
      expect(
        button_centers[index].dx - button_centers[index - 1].dx,
        tester.getSize(kakao_finder).width + AppTheme.spacing_sm,
      );
    }
    expect(
      (button_centers.first.dx + button_centers.last.dx) / 2,
      closeTo(page_center.dx, 0.01),
    );
    expect(
      tester.getCenter(find.byKey(const Key('social_login_buttons'))).dx,
      closeTo(page_center.dx, 0.01),
    );
    expect(findAssetImage('assets/icons/google.png'), findsOneWidget);
    expect(findAssetImage('assets/icons/apple.png'), findsOneWidget);
    expect(
      tester.getSize(findAssetImage('assets/icons/apple.png')),
      const Size.square(64),
    );

    final semantics = tester.ensureSemantics();
    expect(find.bySemanticsLabel('카카오 로그인'), findsOneWidget);
    expect(find.bySemanticsLabel('네이버 로그인'), findsOneWidget);
    expect(find.bySemanticsLabel('Google 로그인'), findsOneWidget);
    expect(find.bySemanticsLabel('Apple 로그인'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('헤더와 소셜 버튼을 고정 간격의 중앙 콘텐츠 그룹으로 배치한다', (tester) async {
    final screen_height = 844.0;
    await tester.binding.setSurfaceSize(Size(390, screen_height));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const ProviderScope(
        child: CupertinoApp(home: LoginPage(apple_login_enabled: true)),
      ),
    );
    await tester.pumpAndSettle();

    final description_finder = find.text('교대 근무 일정을 쉽게 관리하고\n친구들과 공유하세요');
    final kakao_finder = find.byKey(const Key('kakao_login_button'));
    final terms_finder = find.text('로그인 시 이용약관 및 개인정보처리방침에 동의합니다.');

    final header_to_buttons_gap =
        tester.getTopLeft(kakao_finder).dy -
        tester.getBottomLeft(description_finder).dy;
    final bottom_margin = screen_height - tester.getBottomLeft(terms_finder).dy;

    expect(header_to_buttons_gap, AppTheme.spacing_lg);
    expect(bottom_margin, greaterThanOrEqualTo(120));
  });

  testWidgets('높이가 작은 화면에서는 로그인 콘텐츠를 스크롤할 수 있다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 360));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const ProviderScope(
        child: CupertinoApp(home: LoginPage(apple_login_enabled: true)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(SingleChildScrollView), findsOneWidget);
    expect(find.byKey(const Key('google_login_button')), findsOneWidget);
    expect(find.text('로그인 시 이용약관 및 개인정보처리방침에 동의합니다.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('좁은 화면에서는 순서를 유지해 자동 줄바꿈한다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(280, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const ProviderScope(
        child: CupertinoApp(home: LoginPage(apple_login_enabled: true)),
      ),
    );
    await tester.pumpAndSettle();

    final kakao_center = tester.getCenter(
      find.byKey(const Key('kakao_login_button')),
    );
    final naver_center = tester.getCenter(
      find.byKey(const Key('naver_login_button')),
    );
    final google_center = tester.getCenter(
      find.byKey(const Key('google_login_button')),
    );
    final apple_center = tester.getCenter(
      find.byKey(const Key('apple_login_button')),
    );

    expect(kakao_center.dy, naver_center.dy);
    expect(naver_center.dy, google_center.dy);
    expect(kakao_center.dx, lessThan(naver_center.dx));
    expect(naver_center.dx, lessThan(google_center.dx));
    expect(apple_center.dy, greaterThan(google_center.dy));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Google 로그인 중 모든 소셜 버튼을 비활성화하고 취소 오류는 표시하지 않는다', (tester) async {
    final repository = _PendingGoogleAuthRepository();
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [authRepositoryProvider.overrideWithValue(repository)],
        child: const CupertinoApp(home: LoginPage(apple_login_enabled: true)),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('google_login_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));

    for (final button_key in [
      'kakao_login_button',
      'naver_login_button',
      'google_login_button',
      'apple_login_button',
    ]) {
      final button_finder = find.byKey(Key(button_key));
      final button = tester.widget<CupertinoButton>(button_finder);
      final opacity = tester.widget<AnimatedOpacity>(
        find.descendant(
          of: button_finder,
          matching: find.byType(AnimatedOpacity),
        ),
      );
      expect(button.onPressed, isNull);
      expect(opacity.opacity, 0.45);
    }
    expect(find.byType(CupertinoActivityIndicator), findsOneWidget);

    repository.google_login_completer.completeError(
      const GoogleLoginCanceledException(),
    );
    await tester.pumpAndSettle();

    expect(find.byType(CupertinoAlertDialog), findsNothing);
    expect(find.byType(CupertinoActivityIndicator), findsNothing);
  });

  testWidgets('로그인 전 개인정보처리방침 링크로 공개 정책 URL을 연다', (tester) async {
    Uri? opened_url;
    await tester.pumpWidget(
      ProviderScope(
        child: CupertinoApp(
          home: LoginPage(
            launch_privacy_policy: (url) async {
              opened_url = url;
              return true;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('privacy_policy_link')));
    await tester.pumpAndSettle();

    expect(opened_url, Uri.parse('https://www.shiftmate.co.kr/privacy'));
    expect(find.byType(CupertinoAlertDialog), findsNothing);
    expect(find.byKey(const Key('google_login_button')), findsOneWidget);
  });

  for (final throws_exception in [false, true]) {
    testWidgets('정책 링크 열기 실패 안내 및 재시도 (예외: $throws_exception)', (tester) async {
      var request_count = 0;
      await tester.pumpWidget(
        ProviderScope(
          child: CupertinoApp(
            home: LoginPage(
              launch_privacy_policy: (_) async {
                request_count++;
                if (throws_exception) {
                  throw PlatformException(code: 'open_failed');
                }
                return false;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('privacy_policy_link')));
      await tester.pumpAndSettle();

      expect(find.text('페이지 열기 실패'), findsOneWidget);
      expect(find.text('로그인 실패'), findsNothing);
      expect(request_count, 1);
      await tester.tap(find.text('확인'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('privacy_policy_link')));
      await tester.pumpAndSettle();
      expect(request_count, 2);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('작은 화면과 큰 글자에서도 정책 링크에 접근할 수 있다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var opened = false;
    await tester.pumpWidget(
      ProviderScope(
        child: CupertinoApp(
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: LoginPage(
              apple_login_enabled: true,
              launch_privacy_policy: (_) async {
                opened = true;
                return true;
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final link = find.byKey(const Key('privacy_policy_link'));
    await tester.ensureVisible(link);
    await tester.pumpAndSettle();
    await tester.tap(link);
    await tester.pumpAndSettle();
    expect(opened, isTrue);
    for (final key in ['google', 'apple', 'kakao', 'naver']) {
      expect(find.byKey(Key('${key}_login_button')), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('정책 열기 대기 중 화면이 사라지면 실패 안내를 띄우지 않는다', (tester) async {
    final pending_launch = Completer<bool>();
    await tester.pumpWidget(
      ProviderScope(
        child: CupertinoApp(
          home: LoginPage(launch_privacy_policy: (_) => pending_launch.future),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('privacy_policy_link')));
    await tester.pumpWidget(const CupertinoApp(home: SizedBox.shrink()));
    pending_launch.complete(false);
    await tester.pumpAndSettle();
    expect(find.byType(CupertinoAlertDialog), findsNothing);
    expect(tester.takeException(), isNull);
  });

  test('소셜 로그인 원형 이미지 네 개의 규격을 유지한다', () async {
    TestWidgetsFlutterBinding.ensureInitialized();

    for (final asset_path in [
      'assets/icons/kakao.png',
      'assets/icons/naver.png',
      'assets/icons/google.png',
      'assets/icons/apple.png',
    ]) {
      expect(await readAssetSize(asset_path), (width: 176, height: 176));
    }
  });
}

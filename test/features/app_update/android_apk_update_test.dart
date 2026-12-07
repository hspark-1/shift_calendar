// ignore_for_file: non_constant_identifier_names, constant_identifier_names

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shift_mate/core/network/api_client.dart';
import 'package:shift_mate/features/app_update/application/apk_update_controller.dart';
import 'package:shift_mate/features/app_update/application/app_update_controller.dart';
import 'package:shift_mate/features/app_update/data/android_apk_installer.dart';
import 'package:shift_mate/features/app_update/data/apk_download_repository.dart';
import 'package:shift_mate/features/app_update/data/app_update_repository.dart';
import 'package:shift_mate/features/app_update/domain/apk_update_channel.dart';
import 'package:shift_mate/features/app_update/domain/apk_update_error.dart';
import 'package:shift_mate/features/app_update/domain/app_update_policy.dart';
import 'package:shift_mate/features/app_update/presentation/apk_update_panel.dart';
import 'package:shift_mate/features/app_update/presentation/app_update_gate.dart';

const signer =
    'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
const apk_hash =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';

Map<String, dynamic> apkJson({
  int minimum = 2,
  int build = 5,
  String version = '1.2.0',
  int? release_build,
  int size = 4,
}) => {
  'schema_version': 2,
  'platform': 'ANDROID',
  'minimum_compatibility_version': minimum,
  'latest_compatibility_version': minimum,
  'latest_version': version,
  'latest_build_number': build,
  if (release_build != null) 'latest_release_build_number': release_build,
  'update_method': 'APK',
  'update_url':
      'https://www.shiftmate.co.kr/download/ShiftMate-$version-$build-android.apk',
  'apk_size_bytes': size,
  'apk_sha256': apk_hash,
  'apk_package_name': shiftmate_android_package,
  'apk_signing_certificate_sha256': signer,
  'message': '최신 앱으로 업데이트해 주세요.',
};

Map<String, dynamic> noneJson() => {
  'schema_version': 2,
  'platform': 'ANDROID',
  'minimum_compatibility_version': 0,
  'update_method': 'NONE',
  for (final key in ApkUpdateMetadata.field_names) key: null,
  'message': '현재 제공되는 업데이트가 없습니다.',
};

Map<String, dynamic> legacyJson() => {
  'schema_version': 1,
  'platform': 'ANDROID',
  'minimum_compatibility_version': 2,
  'update_url':
      'https://play.google.com/store/apps/details?id=com.hspark.shiftmate',
  'message': '업데이트해 주세요.',
};

AppUpdatePolicy parse(Map<String, dynamic> json) => AppUpdatePolicy.fromJson(
  json,
  expected_platform: 'ANDROID',
  allow_apk: true,
);

class PolicyAdapter implements HttpClientAdapter {
  Map<String, dynamic> policy;
  final requests = <RequestOptions>[];

  PolicyAdapter(this.policy);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? request_stream,
    Future<void>? cancel_future,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(
      jsonEncode({'success': true, 'data': policy}),
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class DownloadAdapter implements HttpClientAdapter {
  List<int> bytes = [1, 2, 3, 4];
  int status = 200;
  String? content_length = '4';
  String? content_encoding;
  Stream<Uint8List>? stream;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? request_stream,
    Future<void>? cancel_future,
  ) async {
    requests.add(options);
    final headers = {
      if (content_length != null)
        Headers.contentLengthHeader: [content_length!],
      if (content_encoding != null) 'content-encoding': [content_encoding!],
    };
    final selected_stream = stream;
    return selected_stream == null
        ? ResponseBody.fromBytes(bytes, status, headers: headers)
        : ResponseBody(selected_stream, status, headers: headers);
  }

  @override
  void close({bool force = false}) {}
}

class FakeInstaller extends AndroidApkInstaller {
  final Directory dir;
  final calls = <String>[];
  bool permission = true;
  int build = 4;
  String certificate = signer;
  ApkUpdateError? verification_error;
  String? file_path;

  FakeInstaller(this.dir);

  @override
  Future<InstalledApkInfo> getInstalledAppInfo() async => InstalledApkInfo(
    package_name: shiftmate_android_package,
    version: '1.2.0',
    build_number: build,
    signing_certificate_sha256: certificate,
  );

  @override
  Future<String> prepareDownload(int size_bytes) async {
    calls.add('prepare');
    final file = await File('${dir.path}/update.apk').create();
    file_path = file.path;
    return file.path;
  }

  @override
  Future<bool> canRequestInstall() async => permission;

  @override
  Future<void> openInstallSourceSettings() async {
    calls.add('settings');
  }

  @override
  Future<void> verifyApk(String path, ApkUpdateMetadata target) async {
    calls.add('verify');
    expect(await File(path).length(), target.size_bytes);
    if (verification_error != null) {
      throw ApkUpdateException(verification_error!);
    }
  }

  @override
  Future<void> requestInstall(String path, ApkUpdateMetadata target) async {
    calls.add('install');
    await verifyApk(path, target);
  }

  @override
  Future<void> discardFile(String path) async {
    calls.add('discard');
    final file = File(path);
    if (await file.exists()) await file.delete();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('직접 배포만 schema 2를 해석하고 필수/선택 버전을 분리한다', () {
    final optional = parse(apkJson());
    expect(optional.requiresUpdate(2), isFalse);
    expect(optional.apk!.hasNewerBuild(4), isTrue);
    expect(optional.apk!.hasNewerBuild(5), isFalse);
    expect(optional.apk!.hasNewerBuild(6), isFalse);
    expect(parse(apkJson(minimum: 3)).requiresUpdate(2), isTrue);
    expect(parse(optional.toJson()).apk, optional.apk);
    final none = parse(noneJson());
    expect(none.requiresUpdate(0), isFalse);
    expect(none.apk, isNull);
    expect(none.toJson(), noneJson());
    expect(
      () => AppUpdatePolicy.fromJson(apkJson(), expected_platform: 'ANDROID'),
      throwsFormatException,
    );
    expect(
      () => AppUpdatePolicy.fromJson(
        apkJson(),
        expected_platform: 'IOS',
        allow_apk: true,
      ),
      throwsFormatException,
    );
  });

  test('표시용 빌드 번호 초기화와 실제 versionCode 증가는 독립이다', () {
    final policy = parse(apkJson(version: '1.3.0', build: 8, release_build: 1));
    final target = policy.apk!;
    expect(target.display_build_number, 1);
    expect(target.build_number, 8);
    expect(target.hasNewerBuild(7), isTrue);
    expect(target.hasNewerBuild(8), isFalse);
    expect(target.hasNewerBuild(9), isFalse);
    expect(target.url.path, '/download/ShiftMate-1.3.0-8-android.apk');
    expect(policy.requiresUpdate(2), isFalse);
    expect(parse(policy.toJson()).apk, target);
    expect(parse(apkJson(build: 7)).apk!.display_build_number, 7);
    expect(
      parse({
        ...apkJson(build: 7),
        'latest_release_build_number': null,
      }).apk!.display_build_number,
      7,
    );
    for (final candidate in [
      apkJson(version: '1.3.0', build: 9, release_build: 2),
      apkJson(version: '1.3.1', build: 10, release_build: 1),
    ]) {
      expect(parse(candidate).apk!.hasNewerBuild(8), isTrue);
    }
    expect(
      () => parse({
        ...apkJson(version: '1.3.0', build: 8, release_build: 1),
        'update_url':
            'https://www.shiftmate.co.kr/download/ShiftMate-1.3.0-1-android.apk',
      }),
      throwsFormatException,
    );
  });

  test('설치된 APK의 표시 번호는 빌드 메타데이터로 독립 관리한다', () async {
    const channel = MethodChannel('test/apk_update_release_build');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'getInstalledAppInfo');
      return {
        'package_name': shiftmate_android_package,
        'version': '1.3.0',
        'build_number': 8,
        'signing_certificate_sha256': signer,
      };
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final installed = await const AndroidApkInstaller(
      channel: channel,
      release_build_number: 1,
    ).getInstalledAppInfo();
    expect(installed.version, '1.3.0');
    expect(installed.display_build_number, 1);
    expect(installed.build_number, 8);
    installed.validateTarget(
      parse(apkJson(version: '1.3.0', build: 9, release_build: 2)).apk!,
    );
    expect(
      () => installed.validateTarget(
        parse(apkJson(version: '1.3.1', build: 8, release_build: 1)).apk!,
      ),
      throwsA(isA<ApkUpdateException>()),
    );
    for (final invalid in [0, -1, 2147483648]) {
      final fallback = await AndroidApkInstaller(
        channel: channel,
        release_build_number: invalid,
      ).getInstalledAppInfo();
      expect(fallback.display_build_number, 8);
    }
    // 별도 define으로 실행할 때 실제 기본 생성자에 전달되는 값도 검증한다.
    const expected = int.fromEnvironment(
      'EXPECTED_ANDROID_RELEASE_BUILD_NUMBER',
      defaultValue: 8,
    );
    final configured = await const AndroidApkInstaller(
      channel: channel,
    ).getInstalledAppInfo();
    expect(configured.display_build_number, expected);
  });

  test('APK DTO 불완전/타입/해시/패키지/URL/정수 경계 실패', () {
    final changes = <Map<String, dynamic>>[
      {'schema_version': 2.0},
      {'platform': 'IOS'},
      {'latest_build_number': 0},
      {'latest_build_number': 2147483648},
      {'latest_build_number': '5'},
      {'latest_release_build_number': 0},
      {'latest_release_build_number': -1},
      {'latest_release_build_number': 2147483648},
      {'latest_release_build_number': 1.0},
      {'latest_release_build_number': '1'},
      {'latest_version': '01.2.0'},
      {'latest_version': '1.2.0\n'},
      {'minimum_compatibility_version': 3},
      {'apk_size_bytes': 0},
      {'apk_size_bytes': max_apk_size_bytes + 1},
      {'apk_size_bytes': 4.0},
      {'apk_sha256': 'a'},
      {'apk_signing_certificate_sha256': signer.toUpperCase()},
      {'apk_package_name': 'com.other.app'},
      {'message': ' '},
      {'message': '가' * 301},
      {'update_method': 'STORE'},
      {
        'update_url':
            'http://www.shiftmate.co.kr/download/ShiftMate-1.2.0-5-android.apk',
      },
      {
        'update_url':
            'https://www.shiftmate.co.kr:443/download/ShiftMate-1.2.0-5-android.apk',
      },
      {
        'update_url':
            'https://www.shiftmate.co.kr.evil.test/download/ShiftMate-1.2.0-5-android.apk',
      },
      {
        'update_url':
            'https://www.shiftmate.co.kr/download/ShiftMate-1.2.0-5-android.apk?x=1',
      },
      {
        'update_url':
            'https://www.shiftmate.co.kr/download/ShiftMate-1.2.0-5-android.apk#x',
      },
      {
        'update_url':
            'https://user@www.shiftmate.co.kr/download/ShiftMate-1.2.0-5-android.apk',
      },
      {
        'update_url':
            'https://www.shiftmate.co.kr/download/../download/ShiftMate-1.2.0-5-android.apk',
      },
      {
        'update_url':
            'https://www.shiftmate.co.kr/download/ShiftMate-1.2.0-6-android.apk',
      },
      {
        'update_url':
            'https://www.shiftmate.co.kr/download/%53hiftMate-1.2.0-5-android.apk',
      },
    ];
    for (final change in changes) {
      expect(
        () => parse({...apkJson(), ...change}),
        throwsFormatException,
        reason: '$change',
      );
    }
    for (final key in ApkUpdateMetadata.field_names) {
      expect(() => parse(apkJson()..remove(key)), throwsFormatException);
      expect(() => parse(noneJson()..remove(key)), throwsFormatException);
    }
    expect(
      () => parse({...noneJson(), 'minimum_compatibility_version': 1}),
      throwsFormatException,
    );
    expect(
      () => parse({...noneJson(), 'apk_sha256': apk_hash}),
      throwsFormatException,
    );
    expect(
      () => parse({...noneJson(), 'latest_release_build_number': 1}),
      throwsFormatException,
    );
    expect(
      parse({...noneJson(), 'latest_release_build_number': null}).apk,
      isNull,
    );
  });

  test('직접 채널 query 및 캐시 격리, v1 초기 fallback과 v2 이후 하향 방지', () async {
    final adapter = PolicyAdapter(legacyJson());
    final dio = ApiClient.createDio()..httpClientAdapter = adapter;
    final legacy = AppUpdateRepository(dio: dio, platform: 'ANDROID');
    await legacy.savePolicy(await legacy.fetchPolicy());
    final direct = AppUpdateRepository(
      dio: dio,
      platform: 'ANDROID',
      direct_apk: true,
    );
    expect((await direct.readCachedPolicy())!.schema_version, 1);
    expect((await direct.fetchPolicy()).schema_version, 1);
    expect(adapter.requests.last.queryParameters, {
      'platform': 'ANDROID',
      'update_channel': 'APK',
    });
    expect(adapter.requests.last.headers.containsKey('Authorization'), isFalse);
    adapter.policy = apkJson(minimum: 3, build: 8, release_build: 1);
    await direct.savePolicy(await direct.fetchPolicy());
    expect((await legacy.readCachedPolicy())!.schema_version, 1);
    final restarted = AppUpdateRepository(
      dio: dio,
      platform: 'ANDROID',
      direct_apk: true,
    );
    expect((await restarted.readCachedPolicy())!.requiresUpdate(2), isTrue);
    expect((await restarted.readCachedPolicy())!.apk!.display_build_number, 1);
    expect((await restarted.readCachedPolicy())!.apk!.build_number, 8);
    adapter.policy = legacyJson();
    await expectLater(restarted.fetchPolicy(), throwsFormatException);
    final controller = AppUpdateController(
      repository: restarted,
      compatibility_version: 2,
    );
    addTearDown(controller.dispose);
    await controller.check();
    expect(controller.state.update_required, isTrue);
    expect(controller.state.check_failed, isTrue);
    adapter.policy = noneJson();
    await controller.check();
    expect(controller.state.update_required, isFalse);
    expect((await restarted.readCachedPolicy())!.apk, isNull);
    expect(adapter.requests.first.queryParameters, {'platform': 'ANDROID'});
  });

  testWidgets('선택 업데이트는 표시 번호가 작아져도 실제 versionCode가 크면 활성화된다', (tester) async {
    final installer = FakeInstaller(Directory.systemTemp)..build = 7;
    final adapter = PolicyAdapter(
      apkJson(version: '1.3.0', build: 8, release_build: 1),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          androidApkInstallerProvider.overrideWithValue(installer),
          appUpdateControllerProvider.overrideWith(
            (ref) => AppUpdateController(
              compatibility_version: 2,
              repository: AppUpdateRepository(
                dio: Dio()..httpClientAdapter = adapter,
                platform: 'ANDROID',
                direct_apk: true,
              ),
            ),
          ),
        ],
        child: const CupertinoApp(home: ApkUpdatePage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('현재 v1.2.0 (7)'), findsOneWidget);
    expect(find.textContaining('최신 v1.3.0 (1)'), findsOneWidget);
    expect(
      tester
          .widget<CupertinoButton>(find.widgetWithText(CupertinoButton, '업데이트'))
          .onPressed,
      isNotNull,
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  group('다운로드 및 설치 작업', () {
    late Directory dir;
    late DownloadAdapter adapter;
    late ApkDownloadRepository downloader;
    late FakeInstaller installer;
    late ApkUpdateController controller;
    late ApkUpdateMetadata? latest;
    late int refresh_count;

    setUp(() async {
      dir = await Directory.systemTemp.createTemp('apk-update-test-');
      adapter = DownloadAdapter();
      downloader = ApkDownloadRepository(adapter: adapter);
      installer = FakeInstaller(dir);
      latest = parse(apkJson()).apk;
      refresh_count = 0;
      controller = ApkUpdateController(
        refresh_policy: () async {
          refresh_count++;
          return latest;
        },
        installer: installer,
        downloader: downloader,
      );
    });

    tearDown(() async {
      controller.dispose();
      downloader.close();
      if (await dir.exists()) await dir.delete(recursive: true);
    });

    test('전체 스트리밍 후 검증하고 정책 재확인 뒤 사용자 설치 화면 요청', () async {
      await controller.startDownload();
      expect(controller.state.phase, ApkUpdatePhase.installer_opened);
      expect(installer.calls, ['prepare', 'verify', 'install', 'verify']);
      expect(refresh_count, 2);
      expect(
        adapter.requests.single.headers.containsKey('Authorization'),
        isFalse,
      );
      expect(adapter.requests.single.headers.containsKey('Cookie'), isFalse);
      expect(adapter.requests.single.followRedirects, isFalse);
      expect(await File(installer.file_path!).readAsBytes(), [1, 2, 3, 4]);
      await controller.onResume();
      expect(controller.state.phase, ApkUpdatePhase.idle);
      expect(await File(installer.file_path!).exists(), isTrue);
    });

    test('권한 거절 시 검증 파일 유지, 허용 후 명시적 설치', () async {
      installer.permission = false;
      await controller.startDownload();
      expect(controller.state.phase, ApkUpdatePhase.permission_required);
      expect(installer.calls, ['prepare', 'verify']);
      await controller.openPermissionSettings();
      expect(installer.calls.last, 'settings');
      await controller.onResume();
      expect(controller.state.phase, ApkUpdatePhase.permission_required);
      installer.permission = true;
      await controller.onResume();
      expect(controller.state.phase, ApkUpdatePhase.ready);
      expect(installer.calls.contains('install'), isFalse);
      await controller.install();
      expect(controller.state.phase, ApkUpdatePhase.installer_opened);
      expect(refresh_count, 2);
    });

    test('권한 복귀 중 최신 APK가 회수되면 설치하지 않고 삭제', () async {
      installer.permission = false;
      await controller.startDownload();
      latest = null;
      installer.permission = true;
      await controller.onResume();
      await controller.install();
      expect(controller.state.phase, ApkUpdatePhase.failed);
      expect(controller.state.error, ApkUpdateError.policy_unavailable);
      expect(installer.calls.contains('install'), isFalse);
      expect(await File(installer.file_path!).exists(), isFalse);
    });

    test('서명 또는 실제 설치 빌드가 다르면 다운로드하지 않음', () async {
      installer.certificate = apk_hash;
      await controller.startDownload();
      expect(controller.state.error, ApkUpdateError.signature_mismatch);
      installer.certificate = signer;
      installer.build = 5;
      await controller.startDownload();
      expect(controller.state.error, ApkUpdateError.no_newer_build);
      expect(adapter.requests, isEmpty);
    });

    test('손상·다른 패키지/서명/버전은 검증 실패 후 정리', () async {
      for (final error in [
        ApkUpdateError.integrity_failed,
        ApkUpdateError.signature_mismatch,
        ApkUpdateError.package_mismatch,
        ApkUpdateError.version_mismatch,
      ]) {
        installer.verification_error = error;
        await controller.startDownload();
        expect(controller.state.phase, ApkUpdatePhase.failed);
        expect(controller.state.error, error);
        expect(await File(installer.file_path!).exists(), isFalse);
        expect(installer.calls.contains('install'), isFalse);
      }
    });

    test('크기 초과/미달 및 Content-Length, content-encoding 불일치', () async {
      adapter.content_length = null;
      for (final bytes in [
        [1, 2],
        [1, 2, 3, 4, 5],
      ]) {
        adapter.bytes = bytes;
        await controller.startDownload();
        expect(controller.state.error, ApkUpdateError.integrity_failed);
        expect(await File(installer.file_path!).exists(), isFalse);
      }
      adapter.bytes = [1, 2, 3, 4];
      adapter.content_length = '3';
      await controller.startDownload();
      expect(controller.state.error, ApkUpdateError.integrity_failed);
      adapter.content_length = '4';
      adapter.content_encoding = 'gzip';
      await controller.startDownload();
      expect(controller.state.error, ApkUpdateError.integrity_failed);
      expect(installer.calls.contains('install'), isFalse);
    });

    test('302/404/503 응답은 파일 검증이나 설치로 연결하지 않는다', () async {
      for (final status in [302, 404, 503]) {
        adapter.status = status;
        await controller.startDownload();
        expect(controller.state.error, ApkUpdateError.network);
        expect(await File(installer.file_path!).exists(), isFalse);
      }
      expect(installer.calls.contains('verify'), isFalse);
    });

    test('중복 시작 합치고 취소 후 파일 정리 및 재시도', () async {
      final listening = Completer<void>();
      final chunks = StreamController<Uint8List>(onListen: listening.complete);
      adapter.stream = chunks.stream;
      final pending = controller.startDownload();
      await listening.future;
      await controller.startDownload();
      controller.cancelDownload();
      await pending.timeout(const Duration(seconds: 2));
      await chunks.close();
      expect(controller.state.phase, ApkUpdatePhase.canceled);
      expect(adapter.requests, hasLength(1));
      expect(await File(installer.file_path!).exists(), isFalse);
      adapter.stream = null;
      await controller.startDownload();
      expect(controller.state.phase, ApkUpdatePhase.installer_opened);
    });

    test('동일하지 않은 새 정책이 도착하면 진행 중 다운로드 중단', () async {
      final listening = Completer<void>();
      final chunks = StreamController<Uint8List>(onListen: listening.complete);
      adapter.stream = chunks.stream;
      final pending = controller.startDownload();
      await listening.future;
      controller.onPolicyChanged(parse(apkJson(build: 6)).apk);
      await pending.timeout(const Duration(seconds: 2));
      await chunks.close();
      expect(controller.state.error, ApkUpdateError.policy_unavailable);
      expect(await File(installer.file_path!).exists(), isFalse);
      expect(installer.calls.contains('install'), isFalse);
    });
  });

  testWidgets('작은 화면·글자 확대에서 필수 APK 업데이트 게이트와 설치 버튼', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final dir = Directory.systemTemp;
    final installer = FakeInstaller(dir);
    final adapter = PolicyAdapter(apkJson(minimum: 3));
    final policy_controller = AppUpdateController(
      compatibility_version: 2,
      repository: AppUpdateRepository(
        dio: Dio()..httpClientAdapter = adapter,
        platform: 'ANDROID',
        direct_apk: true,
      ),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          directApkChannelProvider.overrideWithValue(true),
          androidApkInstallerProvider.overrideWithValue(installer),
          appUpdateControllerProvider.overrideWith((ref) => policy_controller),
        ],
        child: CupertinoApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(2)),
            child: AppUpdateGate(child: child!),
          ),
          home: const CupertinoPageScaffold(child: Text('기존 앱 화면')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('업데이트가 필요해요'), findsOneWidget);
    expect(find.text('기존 앱 화면'), findsNothing);
    expect(find.text('현재 v1.2.0 (4)'), findsOneWidget);
    await tester.ensureVisible(find.text('업데이트'));
    expect(tester.takeException(), isNull);
    adapter.policy = noneJson();
    await tester.ensureVisible(find.text('다시 확인'));
    await tester.tap(find.text('다시 확인'));
    await tester.pumpAndSettle();
    expect(find.text('기존 앱 화면'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}

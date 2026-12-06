// ignore_for_file: non_constant_identifier_names, constant_identifier_names

// 격리된 Android 에뮬레이터 전용 테스트 진입점.
// 실제 운영 앱 main.dart 및 APK URL 검증에는 영향을 주지 않는다.
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shift_mate/core/theme/app_theme.dart';
import 'package:shift_mate/features/app_update/application/apk_update_controller.dart';
import 'package:shift_mate/features/app_update/application/app_update_controller.dart';
import 'package:shift_mate/features/app_update/data/android_apk_installer.dart';
import 'package:shift_mate/features/app_update/data/apk_download_repository.dart';
import 'package:shift_mate/features/app_update/data/app_update_repository.dart';
import 'package:shift_mate/features/app_update/domain/app_update_policy.dart';
import 'package:shift_mate/features/app_update/presentation/apk_update_panel.dart';
import 'package:shift_mate/features/app_update/presentation/app_update_gate.dart';

class QaPolicyRepository extends AppUpdateRepository {
  final AppUpdatePolicy policy;

  QaPolicyRepository(this.policy)
    : super(dio: Dio(), platform: 'ANDROID', direct_apk: true);

  @override
  Future<AppUpdatePolicy?> readCachedPolicy() async => null;

  @override
  Future<void> savePolicy(AppUpdatePolicy policy) async {}

  @override
  Future<AppUpdatePolicy> fetchPolicy() async => policy;
}

/// 파일은 ADB로 에뮬레이터 앱 전용 cache에 넣는다. 네트워크/TLS 우회 없음.
class FixtureAdapter implements HttpClientAdapter {
  final File fixture;

  FixtureAdapter(this.fixture);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? request_stream,
    Future<void>? cancel_future,
  ) async {
    return ResponseBody(
      fixture.openRead().map(Uint8List.fromList),
      200,
      headers: {
        Headers.contentLengthHeader: ['${await fixture.length()}'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const size = int.fromEnvironment('QA_APK_SIZE');
  const hash = String.fromEnvironment('QA_APK_SHA256');
  const signer = String.fromEnvironment('QA_APK_SIGNER');
  const installer = AndroidApkInstaller();
  final policy = AppUpdatePolicy.fromJson(
    {
      'schema_version': 2,
      'platform': 'ANDROID',
      'minimum_compatibility_version': 2,
      'latest_compatibility_version': 2,
      'latest_version': '1.2.0',
      'latest_build_number': 5,
      'update_method': 'APK',
      'update_url':
          'https://www.shiftmate.co.kr/download/ShiftMate-1.2.0-5-android.apk',
      'apk_size_bytes': size,
      'apk_sha256': hash,
      'apk_package_name': shiftmate_android_package,
      'apk_signing_certificate_sha256': signer,
      'message': '에뮬레이터 전용 APK 설치 검증',
    },
    expected_platform: 'ANDROID',
    allow_apk: true,
  );
  final info = await installer.getInstalledAppInfo();
  if (info.build_number != 4 || info.signing_certificate_sha256 != signer) {
    throw StateError(
      'QA harness must be installed as build 4 with the fixture signer',
    );
  }
  final path = await installer.prepareDownload(size);
  debugPrint('APK_QA_FIXTURE_PATH=$path');
  debugPrint('APK_QA_INSTALLED_BUILD=${info.build_number}');
  final fixture = File(path);
  runApp(
    ProviderScope(
      overrides: [
        appUpdateControllerProvider.overrideWith(
          (ref) => AppUpdateController(repository: QaPolicyRepository(policy)),
        ),
        apkUpdateControllerProvider.overrideWith((ref) {
          final downloader = ApkDownloadRepository(
            adapter: FixtureAdapter(fixture),
          );
          ref.onDispose(downloader.close);
          final controller = ApkUpdateController(
            refresh_policy: () async => policy.apk,
            installer: installer,
            downloader: downloader,
          );
          ref.listen(appUpdateControllerProvider, (previous, next) {
            if (!next.checking && !next.check_failed) {
              controller.onPolicyChanged(next.policy?.apk);
            }
          });
          ApkUpdatePhase? previous_phase;
          controller.addListener((next) {
            if (previous_phase != next.phase) {
              debugPrint(
                'APK_QA_PHASE=${next.phase.name} ERROR=${next.error?.name ?? "-"}',
              );
              previous_phase = next.phase;
            }
          });
          return controller;
        }),
      ],
      child: CupertinoApp(
        theme: AppTheme.lightTheme,
        builder: (context, child) => AppUpdateGate(child: child!),
        home: const ApkUpdatePage(),
      ),
    ),
  );
}

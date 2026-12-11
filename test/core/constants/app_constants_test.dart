// ignore_for_file: constant_identifier_names, non_constant_identifier_names

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shift_mate/core/constants/app_constants.dart';
import 'package:shift_mate/core/constants/api_constants.dart';
import 'package:shift_mate/features/app_update/domain/app_update_policy.dart';

void main() {
  test('공용 pubspec 표시 버전과 앱 설정 버전이 일치한다', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final version = RegExp(
      r'^version:\s*(\d+\.\d+\.\d+)\+\d+\s*$',
      multiLine: true,
    ).firstMatch(pubspec);
    expect(version, isNotNull);
    expect(AppConstants.app_version, version!.group(1));
  });

  test('Android 업데이트 v0 실행은 direct flavor 및 Debug 로컬 정책을 명시한다', () {
    final config =
        jsonDecode(File('.vscode/launch.json').readAsStringSync())
            as Map<String, dynamic>;
    final launches = (config['configurations'] as List<dynamic>)
        .cast<Map<String, dynamic>>();
    final android = launches.where(
      (item) => (item['name'] as String).contains('(Android '),
    );
    expect(android, isNotEmpty);
    for (final launch in android) {
      final args = (launch['toolArgs'] as List<dynamic>).cast<String>();
      final flavor_index = args.indexOf('--flavor');
      expect(flavor_index, greaterThanOrEqualTo(0));
      expect(args[flavor_index + 1], anyOf('direct', 'store'));
      // flutter run은 build apk와 달리 --build-number를 지원하지 않는다.
      expect(args.any((arg) => arg.startsWith('--build-number')), isFalse);
      final env = launch['env'] as Map<String, dynamic>;
      final build_number =
          env['ORG_GRADLE_PROJECT_SHIFTMATE_DEBUG_BUILD_NUMBER'] as String;
      expect(int.tryParse(build_number), greaterThan(0));
    }
    final v0 = android.singleWhere(
      (item) => (item['name'] as String).endsWith('local update test v0)'),
    );
    final args = (v0['toolArgs'] as List<dynamic>).cast<String>();
    expect(args[args.indexOf('--flavor') + 1], 'direct');
    expect(args, contains('--dart-define=USE_LOCAL_API=true'));
    expect(args, contains('--dart-define=DEBUG_API_COMPATIBILITY_VERSION=0'));
    for (final item in launches.where(
      (item) => (item['name'] as String).contains('(iOS '),
    )) {
      expect(item['toolArgs'], isNot(contains('--flavor')));
      expect(
        (item['env'] as Map<String, dynamic>).containsKey(
          'ORG_GRADLE_PROJECT_SHIFTMATE_DEBUG_BUILD_NUMBER',
        ),
        isFalse,
      );
    }
  });

  test('로컬 Debug API 주소 override를 로컬 실행에서만 선택한다', () {
    const local = bool.fromEnvironment('USE_LOCAL_API');
    expect(
      ApiConstants.base_url,
      local ? ApiConstants.base_url_local : ApiConstants.base_url_dev,
    );
    const override = String.fromEnvironment('LOCAL_API_BASE_URL');
    if (override.isNotEmpty) {
      expect(ApiConstants.base_url_local, override);
    }
  });

  test('Android direct Release QA만 호환1을 허용하고 정상 빌드는 호환3을 사용한다', () {
    int resolve({
      bool debug = false,
      bool release = true,
      bool direct = true,
      int debug_override = 3,
      bool qa = false,
    }) => AppConstants.resolveApiCompatibilityVersion(
      debug_mode: debug,
      release_mode: release,
      android_direct: direct,
      debug_override: debug_override,
      qa_compatibility_v1: qa,
    );

    final build6 = resolve(qa: true);
    final current_build = resolve();
    expect(build6, 1);
    expect(current_build, 3);
    expect(resolve(direct: false, qa: true), 3); // iOS 및 Store Release
    expect(resolve(release: false, qa: true), 3); // Profile
    expect(
      resolve(debug: true, release: false, debug_override: 0, qa: true),
      0,
    );
    expect(
      resolve(debug: true, release: false, debug_override: -1, qa: true),
      3,
    );
    expect(
      resolve(debug: true, release: false, debug_override: 2, qa: true),
      2,
    );
    final policy = AppUpdatePolicy(
      platform: 'ANDROID',
      minimum_compatibility_version: 3,
      update_url: null,
      message: 'update',
    );
    expect(policy.requiresUpdate(build6), isTrue);
    expect(policy.requiresUpdate(2), isTrue);
    expect(policy.requiresUpdate(current_build), isFalse);
  });

  test('빌드 옵션에 맞는 앱 호환 번호를 사용한다', () {
    const expected_version = int.fromEnvironment(
      'EXPECTED_API_COMPATIBILITY_VERSION',
      defaultValue: 3,
    );
    expect(AppConstants.api_compatibility_version, expected_version);
  });

  test('Debug 빌드는 Stage Kakao Native App Key를 선택한다', () {
    const expected_stage_key = String.fromEnvironment(
      'KAKAO_NATIVE_APP_KEY_STAGE',
    );

    expect(expected_stage_key, isNotEmpty);
    expect(AppConstants.kakao_native_app_key, expected_stage_key);
    expect(
      AppConstants.kakao_native_app_key_define_name,
      'KAKAO_NATIVE_APP_KEY_STAGE',
    );
  });
}

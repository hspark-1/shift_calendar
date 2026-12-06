// ignore_for_file: non_constant_identifier_names

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Android Kakao OAuth 콜백은 설치된 SDK의 Activity를 사용한다', () {
    const callback = 'com.kakao.sdk.flutter.AuthCodeCustomTabsActivity';
    final manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();
    final activities = RegExp(
      r'<activity\b[^>]*>.*?</activity>',
      dotAll: true,
    ).allMatches(manifest);
    final handler = activities
        .singleWhere(
          (match) => match.group(0)!.contains('android:name="$callback"'),
        )
        .group(0)!;

    expect(handler, contains('android:exported="true"'));
    expect(handler, contains('android.intent.action.VIEW'));
    expect(handler, contains('android.intent.category.DEFAULT'));
    expect(handler, contains('android.intent.category.BROWSABLE'));
    expect(handler, contains('android:host="oauth"'));
    expect(handler, contains(r'android:scheme="kakao${KAKAO_NATIVE_APP_KEY}"'));
    expect(
      manifest,
      isNot(contains('com.kakao.sdk.flutter.AuthCodeHandlerActivity')),
    );

    // Flutter SDK 업데이트 시 callback의 클래스와 네이티브 등록을 함께 확인한다.
    final package_config = File('.dart_tool/package_config.json').absolute;
    final config =
        jsonDecode(package_config.readAsStringSync()) as Map<String, dynamic>;
    final common = (config['packages'] as List)
        .cast<Map<String, dynamic>>()
        .singleWhere(
          (package) => package['name'] == 'kakao_flutter_sdk_common',
        );
    final root_uri = common['rootUri'] as String;
    final sdk_root = package_config.uri.resolve(
      root_uri.endsWith('/') ? root_uri : '$root_uri/',
    );
    final sdk_manifest = File.fromUri(
      sdk_root.resolve('android/src/main/AndroidManifest.xml'),
    ).readAsStringSync();
    final sdk_source = File.fromUri(
      sdk_root.resolve(
        'android/src/main/kotlin/com/kakao/sdk/flutter/AuthCodeCustomTabsActivity.kt',
      ),
    ).readAsStringSync();

    expect(
      sdk_manifest,
      contains('android:name=".AuthCodeCustomTabsActivity"'),
    );
    expect(sdk_source, contains('class AuthCodeCustomTabsActivity'));
  });
}

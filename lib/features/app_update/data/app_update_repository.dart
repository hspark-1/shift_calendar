// ignore_for_file: non_constant_identifier_names

import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_error_handler.dart';
import '../domain/app_update_policy.dart';

class AppUpdateRepository {
  final Dio dio;
  final String platform;
  final bool direct_apk;
  bool _saw_v2 = false;
  final Future<SharedPreferences> Function() preferences_loader;

  AppUpdateRepository({
    required this.dio,
    required this.platform,
    this.direct_apk = false,
    Future<SharedPreferences> Function()? preferences_loader,
  }) : preferences_loader = preferences_loader ?? SharedPreferences.getInstance;

  // Stage/운영/로컬 정책을 서로 공유하지 않는다.
  String get _legacyCacheKey =>
      'app_update_policy_v1:${dio.options.baseUrl}:$platform';

  String get cache_key => direct_apk
      ? 'app_update_policy_apk:${dio.options.baseUrl}:$platform'
      : _legacyCacheKey;

  Future<AppUpdatePolicy?> readCachedPolicy() async {
    final preferences = await preferences_loader();
    final selected_key = direct_apk && !preferences.containsKey(cache_key)
        ? _legacyCacheKey
        : cache_key;
    final raw = preferences.getString(selected_key);
    if (raw == null) return null;
    try {
      final policy = AppUpdatePolicy.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
        expected_platform: platform,
        allow_apk: direct_apk && selected_key == cache_key,
      );
      _saw_v2 = policy.schema_version == 2;
      return policy;
    } on Object {
      if (selected_key == cache_key) await preferences.remove(cache_key);
      return null;
    }
  }

  Future<void> savePolicy(AppUpdatePolicy policy) async {
    if (policy.schema_version == 2) _saw_v2 = true;
    final preferences = await preferences_loader();
    await preferences.setString(cache_key, jsonEncode(policy.toJson()));
  }

  Future<AppUpdatePolicy> fetchPolicy() async {
    final cancel_token = CancelToken();
    try {
      final response = await dio
          .get<dynamic>(
            ApiConstants.app_version_policy,
            queryParameters: {
              'platform': platform,
              if (direct_apk) 'update_channel': 'APK',
            },
            options: Options(
              followRedirects: false,
              receiveTimeout: const Duration(seconds: 5),
              headers: {'Cache-Control': 'no-cache'},
            ),
            cancelToken: cancel_token,
          )
          .timeout(
            const Duration(seconds: 5),
            onTimeout: () {
              cancel_token.cancel('app_update_policy_timeout');
              throw TimeoutException('앱 호환 정책 조회 시간 초과');
            },
          );
      final body = response.data;
      if (body is! Map<String, dynamic> ||
          body['success'] != true ||
          body['data'] is! Map<String, dynamic>) {
        throw const FormatException('유효하지 않은 앱 호환 정책 응답입니다.');
      }
      final policy = AppUpdatePolicy.fromJson(
        body['data'] as Map<String, dynamic>,
        expected_platform: platform,
        allow_apk: direct_apk,
      );
      if (_saw_v2 && policy.schema_version != 2) {
        throw const FormatException('APK 정책 스키마가 변경되었습니다.');
      }
      if (policy.schema_version == 2) _saw_v2 = true;
      return policy;
    } on DioException catch (error) {
      throw handleApiError(error);
    }
  }
}

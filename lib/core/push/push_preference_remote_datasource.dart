// ignore_for_file: non_constant_identifier_names

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../constants/api_constants.dart';
import '../network/account_request_scope.dart';
import '../network/api_client.dart';
import 'push_preferences.dart';

final pushPreferenceRemoteDataSourceProvider =
    Provider<PushPreferenceRemoteDataSource>(
      (ref) => PushPreferenceRemoteDataSource(ref.watch(dioProvider)),
    );

enum PushPreferenceFailureKind { unsupported, rejected, uncertain }

class PushPreferenceFailure implements Exception {
  final PushPreferenceFailureKind kind;
  const PushPreferenceFailure(this.kind);
}

class PushPreferenceRemoteDataSource {
  final Dio _dio;
  PushPreferenceRemoteDataSource(this._dio);

  Future<PushPreference> getPreference(AccountRequestScope scope) async {
    final response = await _request(scope);
    try {
      return PushPreference.fromResponse(response.data);
    } on FormatException {
      throw const PushPreferenceFailure(PushPreferenceFailureKind.uncertain);
    }
  }

  /// PUT completion is used only to serialize transport; its body is ignored.
  Future<void> setPreference(AccountRequestScope scope, bool enabled) async {
    await _request(scope, enabled: enabled);
  }

  Future<Response<dynamic>> _request(
    AccountRequestScope scope, {
    bool? enabled,
  }) async {
    try {
      return enabled == null
          ? await _dio.get(
              ApiConstants.push_preferences,
              options: scope.options,
              cancelToken: scope.cancel_token,
            )
          : await _dio.put(
              ApiConstants.push_preferences,
              data: {'push_enabled': enabled},
              options: scope.options.copyWith(responseType: ResponseType.plain),
              cancelToken: scope.cancel_token,
            );
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      if (status == 404 || status == 405) {
        throw const PushPreferenceFailure(
          PushPreferenceFailureKind.unsupported,
        );
      }
      if (status == 400 || status == 401 || status == 403 || status == 409) {
        throw const PushPreferenceFailure(PushPreferenceFailureKind.rejected);
      }
      throw const PushPreferenceFailure(PushPreferenceFailureKind.uncertain);
    }
  }
}

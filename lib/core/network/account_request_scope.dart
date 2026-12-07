// ignore_for_file: non_constant_identifier_names, constant_identifier_names

import 'dart:convert';

import 'package:dio/dio.dart';

/// Opt-in guard for account-bound background requests. JWT payload inspection is
/// only a client-side mismatch check; the server still verifies authorization.
class AccountRequestScope {
  static const extra_key = 'account_request_scope';

  final String user_id;
  final CancelToken cancel_token = CancelToken();

  AccountRequestScope(this.user_id);

  Options get options => Options(extra: {extra_key: this});

  bool accepts(String? token) {
    if (cancel_token.isCancelled || token == null) return false;
    try {
      final parts = token.split('.');
      if (parts.length != 3) return false;
      final payload = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
      );
      return payload is Map && payload['user_id'] == user_id;
    } catch (_) {
      return false;
    }
  }

  void cancel() => cancel_token.cancel('Account session ended');
}

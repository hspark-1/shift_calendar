// ignore_for_file: non_constant_identifier_names

import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class PendingInvitation {
  const PendingInvitation({
    required this.token,
    required this.received_at,
    this.account_id,
  });

  final String token;
  final DateTime received_at;
  final String? account_id;

  PendingInvitation forAccount(String account_id) => PendingInvitation(
    token: token,
    received_at: received_at,
    account_id: account_id,
  );
}

class InvitationStore {
  const InvitationStore({required this.storage_key});

  final String storage_key;

  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );

  Future<PendingInvitation?> read() async {
    final value = await _storage.read(key: storage_key);
    if (value == null) return null;
    final decoded = jsonDecode(value);
    if (decoded is! Map<String, dynamic>) return null;
    final token = decoded['token'];
    final account_id = decoded['account_id'];
    final received_at = decoded['received_at'];
    if (token is! String ||
        token.isEmpty ||
        account_id != null && account_id is! String ||
        received_at is! String) {
      return null;
    }
    final timestamp = DateTime.tryParse(received_at);
    if (timestamp == null) return null;
    return PendingInvitation(
      token: token,
      received_at: timestamp,
      account_id: account_id as String?,
    );
  }

  Future<void> write(PendingInvitation? invitation) {
    if (invitation == null) return _storage.delete(key: storage_key);
    return _storage.write(
      key: storage_key,
      value: jsonEncode({
        'token': invitation.token,
        'account_id': invitation.account_id,
        'received_at': invitation.received_at.toUtc().toIso8601String(),
      }),
    );
  }
}

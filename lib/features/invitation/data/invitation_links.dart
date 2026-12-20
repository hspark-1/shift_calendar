// ignore_for_file: constant_identifier_names, non_constant_identifier_names

import 'dart:async';

import 'package:flutter/services.dart';

const invitation_web_host = 'www.shiftmate.co.kr';

class InvitationLinkParser {
  const InvitationLinkParser({
    required this.https_host,
    required this.kakao_app_key,
  });

  final String https_host;
  final String kakao_app_key;

  static final _invalid_token_character = RegExp(r'[\s/\\?#%\x00-\x1f\x7f]');

  String? parse(String raw_link) {
    if (raw_link.length > 4096) return null;
    final prefix = 'https://$https_host/invite/';
    if (raw_link.startsWith(prefix)) {
      final segment = raw_link.substring(prefix.length);
      if (segment.contains(RegExp(r'[/\\?#]'))) return null;
      try {
        return _validToken(Uri.decodeComponent(segment));
      } on ArgumentError {
        return null;
      } on FormatException {
        return null;
      }
    }

    final url = Uri.tryParse(raw_link);
    if (kakao_app_key.isEmpty ||
        url == null ||
        url.scheme != 'kakao$kakao_app_key' ||
        url.authority != 'kakaolink' ||
        url.path.isNotEmpty ||
        url.hasFragment) {
      return null;
    }
    try {
      final query = url.queryParametersAll;
      final actions = query['action'];
      final tokens = query['invite_token'];
      if (actions?.length != 1 ||
          actions!.single != 'invite' ||
          tokens?.length != 1) {
        return null;
      }
      return _validToken(tokens!.single);
    } on FormatException {
      return null;
    } on ArgumentError {
      return null;
    }
  }

  String? _validToken(String token) {
    if (token.isEmpty ||
        token.length > 1024 ||
        token == '.' ||
        token == '..' ||
        _invalid_token_character.hasMatch(token)) {
      return null;
    }
    return token;
  }
}

Stream<String> platformInvitationLinks() {
  const channel = MethodChannel('shiftmate/invitation_links');
  late final StreamController<String> controller;

  Future<void> takeLink() async {
    try {
      final link = await channel.invokeMethod<String>('takeLink');
      if (link != null && !controller.isClosed) controller.add(link);
    } on MissingPluginException {
      // Unsupported platforms have no inbound native links.
    } on PlatformException {
      // An invitation URL can be opened again if delivery fails.
    }
  }

  controller = StreamController(
    onListen: () {
      channel.setMethodCallHandler((call) async {
        if (call.method == 'linkAvailable') await takeLink();
      });
      unawaited(takeLink());
    },
    onCancel: () {
      channel.setMethodCallHandler(null);
      unawaited(controller.close());
    },
  );
  return controller.stream;
}

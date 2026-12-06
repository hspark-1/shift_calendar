// ignore_for_file: non_constant_identifier_names

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Flutter가 Android 빌드의 실제 flavor로 지정하는 값만 사용한다.
bool get isDirectApkChannel =>
    !kIsWeb &&
    defaultTargetPlatform == TargetPlatform.android &&
    appFlavor == 'direct';

final directApkChannelProvider = Provider<bool>((ref) => isDirectApkChannel);

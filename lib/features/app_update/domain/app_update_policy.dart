// ignore_for_file: non_constant_identifier_names, constant_identifier_names

const _max_policy_integer = 2147483647;
const max_apk_size_bytes = 536870912;
const shiftmate_android_package = 'com.hspark.shiftmate';

/// 스토어 버전과 독립적인 API 호환 정책. 최소값과 같은 앱은 허용한다.
class AppUpdatePolicy {
  final int schema_version;
  final String platform;
  final int minimum_compatibility_version;
  final Uri? update_url;
  final String message;
  final ApkUpdateMetadata? apk;

  const AppUpdatePolicy({
    this.schema_version = 1,
    required this.platform,
    required this.minimum_compatibility_version,
    required this.update_url,
    required this.message,
    this.apk,
  });

  factory AppUpdatePolicy.fromJson(
    Map<String, dynamic> json, {
    required String expected_platform,
    bool allow_apk = false,
  }) {
    if (json['schema_version'] == 2 &&
        allow_apk &&
        expected_platform == 'ANDROID') {
      return _parseApkPolicy(json);
    }
    final minimum = json['minimum_compatibility_version'];
    final raw_url = json['update_url'];
    final raw_message = json['message'];
    if (json['schema_version'] != 1 ||
        json['platform'] != expected_platform ||
        !const ['IOS', 'ANDROID'].contains(expected_platform) ||
        minimum is! int ||
        minimum < 0 ||
        minimum > _max_policy_integer ||
        (raw_message != null &&
            (raw_message is! String || raw_message.length > 300)) ||
        (raw_url != null && raw_url is! String)) {
      throw const FormatException('유효하지 않은 앱 호환 정책입니다.');
    }
    final url = raw_url is String ? Uri.tryParse(raw_url) : null;
    if ((raw_url != null && !isValidStoreUrl(url, expected_platform)) ||
        (minimum > 0 && url == null)) {
      throw const FormatException('유효하지 않은 업데이트 주소입니다.');
    }
    return AppUpdatePolicy(
      platform: expected_platform,
      minimum_compatibility_version: minimum,
      update_url: url,
      message: raw_message is String && raw_message.trim().isNotEmpty
          ? raw_message.trim()
          : '안정적인 서비스 이용을 위해 최신 앱으로 업데이트해 주세요.',
    );
  }

  static AppUpdatePolicy _parseApkPolicy(Map<String, dynamic> json) {
    final minimum = json['minimum_compatibility_version'];
    final message = json['message'];
    final method = json['update_method'];
    if (json['schema_version'] is! int ||
        json['platform'] != 'ANDROID' ||
        minimum is! int ||
        minimum < 0 ||
        minimum > _max_policy_integer ||
        message is! String ||
        message.trim().isEmpty ||
        message.trim().length > 300 ||
        !const ['APK', 'NONE'].contains(method)) {
      throw const FormatException('유효하지 않은 APK 정책입니다.');
    }
    ApkUpdateMetadata? apk;
    if (method == 'NONE') {
      if (minimum != 0 ||
          json['latest_release_build_number'] != null ||
          ApkUpdateMetadata.field_names.any(
            (key) => !json.containsKey(key) || json[key] != null,
          )) {
        throw const FormatException('유효하지 않은 중지 정책입니다.');
      }
    } else {
      apk = ApkUpdateMetadata.fromJson(json, minimum: minimum);
    }
    return AppUpdatePolicy(
      schema_version: 2,
      platform: 'ANDROID',
      minimum_compatibility_version: minimum,
      update_url: apk?.url,
      message: message.trim(),
      apk: apk,
    );
  }

  bool requiresUpdate(int compatibility_version) =>
      compatibility_version < minimum_compatibility_version;

  Map<String, dynamic> toJson() => {
    'schema_version': schema_version,
    'platform': platform,
    'minimum_compatibility_version': minimum_compatibility_version,
    'update_url': update_url?.toString(),
    'message': message,
    if (schema_version == 2) ...{
      'update_method': apk == null ? 'NONE' : 'APK',
      ...?apk?.toJson(),
      if (apk == null)
        for (final key in ApkUpdateMetadata.field_names) key: null,
    },
  };

  static bool isValidStoreUrl(Uri? url, String platform) {
    if (url == null ||
        url.scheme != 'https' ||
        url.userInfo.isNotEmpty ||
        (url.hasPort && url.port != 443) ||
        url.hasFragment) {
      return false;
    }
    if (platform == 'IOS') {
      return url.host == 'apps.apple.com' &&
          !url.hasQuery &&
          RegExp(
            r'^/(?:[a-z]{2}/)?app/(?:[^/]+/)?id6831957246/?$',
          ).hasMatch(url.path);
    }
    return platform == 'ANDROID' &&
        url.host == 'play.google.com' &&
        url.path == '/store/apps/details' &&
        url.queryParameters['id'] == shiftmate_android_package;
  }
}

/// 검증된 정책에서만 만들 수 있는 다운로드 대상.
class ApkUpdateMetadata {
  static const field_names = [
    'latest_compatibility_version',
    'latest_version',
    'latest_build_number',
    'update_url',
    'apk_size_bytes',
    'apk_sha256',
    'apk_package_name',
    'apk_signing_certificate_sha256',
  ];

  final int compatibility_version;
  final String version;

  /// 실제 Android versionCode이며 URL/설치 검증에 사용한다.
  final int build_number;
  final int? release_build_number;
  final Uri url;
  final int size_bytes;
  final String sha256;
  final String package_name;
  final String signing_certificate_sha256;

  const ApkUpdateMetadata._({
    required this.compatibility_version,
    required this.version,
    required this.build_number,
    required this.release_build_number,
    required this.url,
    required this.size_bytes,
    required this.sha256,
    required this.package_name,
    required this.signing_certificate_sha256,
  });

  factory ApkUpdateMetadata.fromJson(
    Map<String, dynamic> json, {
    required int minimum,
  }) {
    final compatibility = json['latest_compatibility_version'];
    final version = json['latest_version'];
    final build = json['latest_build_number'];
    final release_build = json['latest_release_build_number'];
    final raw_url = json['update_url'];
    final size = json['apk_size_bytes'];
    final hash = json['apk_sha256'];
    final package = json['apk_package_name'];
    final signer = json['apk_signing_certificate_sha256'];
    final version_pattern = RegExp(
      r'^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$',
    );
    final hash_pattern = RegExp(r'^[0-9a-f]{64}$');
    if (compatibility is! int ||
        compatibility < minimum ||
        compatibility < 0 ||
        compatibility > _max_policy_integer ||
        version is! String ||
        version_pattern.stringMatch(version) != version ||
        build is! int ||
        build <= 0 ||
        build > _max_policy_integer ||
        (release_build != null &&
            (release_build is! int ||
                release_build <= 0 ||
                release_build > _max_policy_integer)) ||
        size is! int ||
        size <= 0 ||
        size > max_apk_size_bytes ||
        hash is! String ||
        hash_pattern.stringMatch(hash) != hash ||
        package != shiftmate_android_package ||
        signer is! String ||
        hash_pattern.stringMatch(signer) != signer ||
        raw_url !=
            'https://www.shiftmate.co.kr/download/ShiftMate-$version-$build-android.apk') {
      throw const FormatException('유효하지 않은 APK 정보입니다.');
    }
    return ApkUpdateMetadata._(
      compatibility_version: compatibility,
      version: version,
      build_number: build,
      release_build_number: release_build as int?,
      url: Uri.parse(raw_url as String),
      size_bytes: size,
      sha256: hash,
      package_name: shiftmate_android_package,
      signing_certificate_sha256: signer,
    );
  }

  int get display_build_number => release_build_number ?? build_number;

  bool hasNewerBuild(int installed_build) => build_number > installed_build;

  Map<String, dynamic> toJson() => {
    'latest_compatibility_version': compatibility_version,
    'latest_version': version,
    'latest_build_number': build_number,
    if (release_build_number != null)
      'latest_release_build_number': release_build_number,
    'update_url': url.toString(),
    'apk_size_bytes': size_bytes,
    'apk_sha256': sha256,
    'apk_package_name': package_name,
    'apk_signing_certificate_sha256': signing_certificate_sha256,
  };

  @override
  bool operator ==(Object other) =>
      other is ApkUpdateMetadata &&
      compatibility_version == other.compatibility_version &&
      version == other.version &&
      build_number == other.build_number &&
      release_build_number == other.release_build_number &&
      url == other.url &&
      size_bytes == other.size_bytes &&
      sha256 == other.sha256 &&
      package_name == other.package_name &&
      signing_certificate_sha256 == other.signing_certificate_sha256;

  @override
  int get hashCode => Object.hash(
    compatibility_version,
    version,
    build_number,
    release_build_number,
    url,
    size_bytes,
    sha256,
    package_name,
    signing_certificate_sha256,
  );
}

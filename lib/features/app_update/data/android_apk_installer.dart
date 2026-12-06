// ignore_for_file: non_constant_identifier_names

import 'package:flutter/services.dart';

import '../domain/apk_update_error.dart';
import '../domain/app_update_policy.dart';

class InstalledApkInfo {
  final String package_name;
  final String version;

  /// Android OS 설치 순서를 결정하는 실제 versionCode.
  final int build_number;
  final int? release_build_number;
  final String signing_certificate_sha256;

  const InstalledApkInfo({
    required this.package_name,
    required this.version,
    required this.build_number,
    this.release_build_number,
    required this.signing_certificate_sha256,
  });

  int get display_build_number => release_build_number ?? build_number;

  void validateTarget(ApkUpdateMetadata target) {
    if (package_name != target.package_name) {
      throw const ApkUpdateException(ApkUpdateError.package_mismatch);
    }
    if (!target.hasNewerBuild(build_number)) {
      throw const ApkUpdateException(ApkUpdateError.no_newer_build);
    }
    if (signing_certificate_sha256 != target.signing_certificate_sha256) {
      throw const ApkUpdateException(ApkUpdateError.signature_mismatch);
    }
  }
}

class AndroidApkInstaller {
  final MethodChannel channel;
  final int release_build_number;

  const AndroidApkInstaller({
    this.channel = const MethodChannel('com.hspark.shiftmate/apk_update'),
    this.release_build_number = const int.fromEnvironment(
      'ANDROID_RELEASE_BUILD_NUMBER',
    ),
  });

  Future<T?> _invoke<T>(
    String method, [
    Map<String, dynamic>? arguments,
  ]) async {
    try {
      return await channel.invokeMethod<T>(method, arguments);
    } on PlatformException catch (error) {
      final mapped = ApkUpdateError.values.where(
        (value) => value.name == error.code,
      );
      throw ApkUpdateException(
        mapped.firstOrNull ?? ApkUpdateError.installer_unavailable,
      );
    } on MissingPluginException {
      throw const ApkUpdateException(ApkUpdateError.installer_unavailable);
    }
  }

  Future<InstalledApkInfo> getInstalledAppInfo() async {
    final info = await _invoke<Map>('getInstalledAppInfo');
    if (info == null ||
        info['package_name'] != shiftmate_android_package ||
        info['version'] is! String ||
        info['build_number'] is! int ||
        (info['build_number'] as int) <= 0 ||
        info['signing_certificate_sha256'] is! String ||
        !RegExp(
          r'^[0-9a-f]{64}$',
        ).hasMatch(info['signing_certificate_sha256'] as String)) {
      throw const ApkUpdateException(ApkUpdateError.installer_unavailable);
    }
    return InstalledApkInfo(
      package_name: shiftmate_android_package,
      version: info['version'] as String,
      build_number: info['build_number'] as int,
      release_build_number:
          release_build_number > 0 && release_build_number <= 2147483647
          ? release_build_number
          : null,
      signing_certificate_sha256: info['signing_certificate_sha256'] as String,
    );
  }

  Future<String> prepareDownload(int size_bytes) async {
    final path = await _invoke<String>('prepareDownload', {
      'size_bytes': size_bytes,
    });
    if (path == null || path.isEmpty) {
      throw const ApkUpdateException(ApkUpdateError.insufficient_storage);
    }
    return path;
  }

  Future<bool> canRequestInstall() async =>
      await _invoke<bool>('canRequestInstall') == true;

  Future<void> openInstallSourceSettings() async {
    await _invoke<void>('openInstallSourceSettings');
  }

  Future<void> verifyApk(String path, ApkUpdateMetadata target) async {
    await _invoke<void>('verifyApk', {'path': path, ...target.toJson()});
  }

  /// 이 Future는 설치 완료가 아니라 시스템 설치 화면 실행 요청의 결과다.
  Future<void> requestInstall(String path, ApkUpdateMetadata target) async {
    await _invoke<void>('requestInstall', {'path': path, ...target.toJson()});
  }

  Future<void> discardFile(String path) async {
    await _invoke<void>('discardFile', {'path': path});
  }
}

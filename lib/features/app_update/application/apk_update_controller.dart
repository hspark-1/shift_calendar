// ignore_for_file: non_constant_identifier_names, constant_identifier_names

import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/android_apk_installer.dart';
import '../data/apk_download_repository.dart';
import '../domain/apk_update_error.dart';
import '../domain/app_update_policy.dart';
import 'app_update_controller.dart';

final androidApkInstallerProvider = Provider<AndroidApkInstaller>(
  (ref) => const AndroidApkInstaller(),
);

final installedApkInfoProvider = FutureProvider<InstalledApkInfo>(
  (ref) => ref.watch(androidApkInstallerProvider).getInstalledAppInfo(),
);

final apkUpdateControllerProvider =
    StateNotifierProvider<ApkUpdateController, ApkUpdateState>((ref) {
      final downloader = ApkDownloadRepository();
      ref.onDispose(downloader.close);
      final policy = ref.watch(appUpdateControllerProvider.notifier);
      final controller = ApkUpdateController(
        refresh_policy: () async {
          await policy.check();
          final state = ref.read(appUpdateControllerProvider);
          if (state.check_failed || state.policy?.schema_version != 2) {
            throw const ApkUpdateException(ApkUpdateError.policy_unavailable);
          }
          return state.policy?.apk;
        },
        installer: ref.watch(androidApkInstallerProvider),
        downloader: downloader,
      );
      ref.listen(appUpdateControllerProvider, (previous, next) {
        if (!next.checking && !next.check_failed && next.initialized) {
          controller.onPolicyChanged(next.policy?.apk);
        }
      });
      return controller;
    });

enum ApkUpdatePhase {
  idle,
  checking,
  downloading,
  verifying,
  permission_required,
  ready,
  launching,
  installer_opened,
  failed,
  canceled,
}

class ApkUpdateState {
  final ApkUpdatePhase phase;
  final ApkUpdateMetadata? target;
  final int received_bytes;
  final ApkUpdateError? error;

  const ApkUpdateState({
    this.phase = ApkUpdatePhase.idle,
    this.target,
    this.received_bytes = 0,
    this.error,
  });

  bool get busy => const [
    ApkUpdatePhase.checking,
    ApkUpdatePhase.downloading,
    ApkUpdatePhase.verifying,
    ApkUpdatePhase.launching,
  ].contains(phase);

  double get progress => target == null
      ? 0
      : (received_bytes / target!.size_bytes).clamp(0, 1).toDouble();
}

/// 전역에서 단 하나의 다운로드/설치 준비 작업만 실행한다.
class ApkUpdateController extends StateNotifier<ApkUpdateState> {
  final Future<ApkUpdateMetadata?> Function() refresh_policy;
  final AndroidApkInstaller installer;
  final ApkDownloadRepository downloader;

  CancelToken? _cancel_token;
  String? _path;
  ApkUpdateMetadata? _target;
  bool _running = false;
  bool _cancel_requested = false;
  bool _policy_changed = false;
  bool _handed_to_installer = false;

  ApkUpdateController({
    required this.refresh_policy,
    required this.installer,
    required this.downloader,
  }) : super(const ApkUpdateState());

  void _setPhase(
    ApkUpdatePhase phase, {
    int received = 0,
    ApkUpdateError? error,
  }) {
    if (mounted) {
      state = ApkUpdateState(
        phase: phase,
        target: _target,
        received_bytes: received,
        error: error,
      );
    }
  }

  void _ensureCurrent() {
    if (!mounted || _cancel_requested) {
      throw const ApkUpdateException(ApkUpdateError.canceled);
    }
    if (_policy_changed) {
      throw const ApkUpdateException(ApkUpdateError.policy_unavailable);
    }
  }

  Future<void> _discard() async {
    final path = _path;
    _path = null;
    if (path != null && !_handed_to_installer) {
      try {
        await installer.discardFile(path);
      } on Object catch (error) {
        debugPrint('apk_update_cleanup_failed: ${error.runtimeType}');
      }
    }
    _handed_to_installer = false;
  }

  Future<void> _handleFailure(Object error) async {
    final mapped = _cancel_requested || !mounted
        ? ApkUpdateError.canceled
        : _policy_changed
        ? ApkUpdateError.policy_unavailable
        : error is ApkUpdateException
        ? error.error
        : ApkUpdateError.installer_unavailable;
    await _discard();
    _target = null;
    _setPhase(
      mapped == ApkUpdateError.canceled
          ? ApkUpdatePhase.canceled
          : ApkUpdatePhase.failed,
      error: mapped,
    );
  }

  Future<void> startDownload() async {
    if (_running ||
        !mounted ||
        state.phase == ApkUpdatePhase.installer_opened) {
      return;
    }
    _running = true;
    _cancel_requested = false;
    _policy_changed = false;
    _target = null;
    _setPhase(ApkUpdatePhase.checking);
    try {
      await _discard();
      final target = await refresh_policy();
      _ensureCurrent();
      if (target == null) {
        throw const ApkUpdateException(ApkUpdateError.no_newer_build);
      }
      _target = target;
      final installed = await installer.getInstalledAppInfo();
      installed.validateTarget(target);
      _ensureCurrent();
      _path = await installer.prepareDownload(target.size_bytes);
      _ensureCurrent();
      final token = CancelToken();
      _cancel_token = token;
      _setPhase(ApkUpdatePhase.downloading);
      await downloader.download(
        target: target,
        path: _path!,
        cancel_token: token,
        on_progress: (received) {
          if (mounted && !_cancel_requested && !_policy_changed) {
            // 화면을 매 네트워크 chunk마다 다시 그리지 않는다.
            if ((received * 100 ~/ target.size_bytes) !=
                    (state.received_bytes * 100 ~/ target.size_bytes) ||
                received == target.size_bytes) {
              _setPhase(ApkUpdatePhase.downloading, received: received);
            }
          }
        },
      );
      _ensureCurrent();
      _setPhase(ApkUpdatePhase.verifying);
      await installer.verifyApk(_path!, target);
      _ensureCurrent();
      if (await installer.canRequestInstall()) {
        _ensureCurrent();
        await _launch();
      } else {
        _ensureCurrent();
        _setPhase(ApkUpdatePhase.permission_required);
      }
    } on Object catch (error) {
      await _handleFailure(error);
    } finally {
      _cancel_token = null;
      _running = false;
    }
  }

  /// 설치 직전 최신 정상 정책이 동일 대상을 제공하는지 재검사한다.
  Future<void> _launch() async {
    _setPhase(ApkUpdatePhase.launching);
    final fresh = await refresh_policy();
    _ensureCurrent();
    final target = _target;
    final path = _path;
    if (target == null || fresh != target || path == null) {
      throw const ApkUpdateException(ApkUpdateError.policy_unavailable);
    }
    if (!await installer.canRequestInstall()) {
      _ensureCurrent();
      _setPhase(ApkUpdatePhase.permission_required);
      return;
    }
    _ensureCurrent();
    // 네이티브에서 다시 크기/해시/서명/현재 설치 버전을 확인한 뒤 사용자 승인 UI 요청.
    await installer.requestInstall(path, target);
    _handed_to_installer = true;
    _setPhase(ApkUpdatePhase.installer_opened);
  }

  Future<void> openPermissionSettings() async {
    if (_running || state.phase != ApkUpdatePhase.permission_required) return;
    _running = true;
    try {
      await installer.openInstallSourceSettings();
    } on Object catch (error) {
      await _handleFailure(error);
    } finally {
      _running = false;
    }
  }

  Future<void> install() async {
    if (_running ||
        !mounted ||
        !const [
          ApkUpdatePhase.ready,
          ApkUpdatePhase.permission_required,
        ].contains(state.phase)) {
      return;
    }
    _running = true;
    try {
      await _launch();
    } on Object catch (error) {
      await _handleFailure(error);
    } finally {
      _running = false;
    }
  }

  /// 권한 화면/설치 화면에서 복귀한 경우. 설치 성공 여부는 다음 실제 버전 조회로만 판단.
  Future<void> onResume() async {
    if (!mounted || _running) return;
    if (state.phase == ApkUpdatePhase.installer_opened) {
      // OS에서 파일을 계속 읽을 수 있어 즉시 삭제하지 않는다.
      _path = null;
      _handed_to_installer = false;
      _target = null;
      _setPhase(ApkUpdatePhase.idle);
    } else if (state.phase == ApkUpdatePhase.permission_required) {
      try {
        if (await installer.canRequestInstall() &&
            mounted &&
            state.phase == ApkUpdatePhase.permission_required) {
          _setPhase(ApkUpdatePhase.ready);
        }
      } on Object {
        // 사용자가 권한을 허용하지 않았을 때 현재 안내를 유지한다.
      }
    }
  }

  void onPolicyChanged(ApkUpdateMetadata? target) {
    if (!mounted ||
        _target == null ||
        _target == target ||
        _handed_to_installer) {
      return;
    }
    _policy_changed = true;
    _cancel_token?.cancel('policy_changed');
    if (!_running) {
      _running = true;
      _setPhase(ApkUpdatePhase.checking);
      unawaited(
        _handleFailure(
          const ApkUpdateException(ApkUpdateError.policy_unavailable),
        ).whenComplete(() => _running = false),
      );
    }
  }

  void cancelDownload() {
    if (!mounted || state.phase != ApkUpdatePhase.downloading) return;
    _cancel_requested = true;
    _cancel_token?.cancel('user_canceled');
  }

  Future<void> abandon() async {
    if (!mounted || _running) return;
    _running = true;
    try {
      await _discard();
      _target = null;
      _setPhase(ApkUpdatePhase.idle);
    } finally {
      _running = false;
    }
  }

  @override
  void dispose() {
    _cancel_requested = true;
    _cancel_token?.cancel('disposed');
    if (!_running) unawaited(_discard());
    super.dispose();
  }
}

// ignore_for_file: non_constant_identifier_names

import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../application/apk_update_controller.dart';
import '../application/app_update_controller.dart';

/// 필수 업데이트 게이트와 직접 배포용 설정에서 공유하는 진행/설치 UI.
class ApkUpdatePanel extends ConsumerWidget {
  final bool required_update;

  const ApkUpdatePanel({super.key, required this.required_update});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final policy_state = ref.watch(appUpdateControllerProvider);
    final update_state = ref.watch(apkUpdateControllerProvider);
    final installed = ref.watch(installedApkInfoProvider);
    final controller = ref.read(apkUpdateControllerProvider.notifier);
    final target = policy_state.policy?.apk;
    final active_target = update_state.target ?? target;
    final installed_info = installed.valueOrNull;
    final newer =
        target != null &&
        installed_info != null &&
        target.hasNewerBuild(installed_info.build_number);
    final matching_signer =
        target != null &&
        target.signing_certificate_sha256 ==
            installed_info?.signing_certificate_sha256;
    final phase = update_state.phase;
    final progress = update_state.progress;
    final network_unavailable =
        policy_state.check_failed || policy_state.policy?.schema_version != 2;
    final can_start =
        newer &&
        matching_signer &&
        !policy_state.checking &&
        !update_state.busy &&
        phase != ApkUpdatePhase.installer_opened;

    String? status;
    if (phase == ApkUpdatePhase.downloading && active_target != null) {
      status =
          '다운로드 중 ${(progress * 100).floor()}% · '
          '${_size(update_state.received_bytes)} / ${_size(active_target.size_bytes)}';
    } else {
      status = switch (phase) {
        ApkUpdatePhase.checking => '업데이트 정보 확인 중',
        ApkUpdatePhase.verifying => '설치 파일 확인 중',
        ApkUpdatePhase.permission_required =>
          '이 앱의 설치 출처를 허용해 주세요. 설정에서 허용한 후 돌아와 설치할 수 있어요.',
        ApkUpdatePhase.ready => '설치 준비가 완료됐어요.',
        ApkUpdatePhase.launching => '설치 파일을 다시 확인하고 있어요.',
        ApkUpdatePhase.installer_opened =>
          'Android 설치 화면에서 설치를 완료해 주세요. 취소했다면 앱으로 돌아와 다시 시도할 수 있어요.',
        ApkUpdatePhase.failed ||
        ApkUpdatePhase.canceled => update_state.error?.message,
        _ => null,
      };
    }
    if (status == null) {
      if (policy_state.checking || installed.isLoading) {
        status = '업데이트 정보 확인 중';
      } else if (installed.hasError) {
        status = '현재 설치된 앱의 버전을 확인하지 못했어요.';
      } else if (network_unavailable) {
        status = '업데이트 정보를 확인하지 못했어요. 다시 확인해 주세요.';
      } else if (target != null && !matching_signer) {
        status = '현재 앱과 서명이 다른 설치 파일은 설치할 수 없어요.';
      } else if (!newer) {
        status = required_update
            ? '설치 가능한 새 버전이 아직 제공되지 않았어요.'
            : '현재 제공되는 새 업데이트가 없어요.';
      }
    }

    final can_check =
        !policy_state.checking &&
        !update_state.busy &&
        phase != ApkUpdatePhase.installer_opened;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (installed_info != null)
          Text(
            '현재 v${installed_info.version} (${installed_info.display_build_number})',
            textAlign: TextAlign.center,
            style: AppTheme.of(context).body_medium,
          ),
        if (newer && active_target != null) ...[
          const SizedBox(height: AppTheme.spacing_sm),
          Text(
            '최신 v${active_target.version} (${active_target.display_build_number}) · ${_size(active_target.size_bytes)}',
            textAlign: TextAlign.center,
            style: AppTheme.of(context).body_large,
          ),
        ],
        if (phase == ApkUpdatePhase.downloading) ...[
          const SizedBox(height: AppTheme.spacing_md),
          Semantics(
            label: '다운로드 진행률',
            value: '${(progress * 100).floor()}%',
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Stack(
                children: [
                  SizedBox(
                    height: 8,
                    width: double.infinity,
                    child: ColoredBox(
                      color: AppTheme.of(context).outline_variant_color,
                    ),
                  ),
                  FractionallySizedBox(
                    widthFactor: progress,
                    child: SizedBox(
                      height: 8,
                      child: ColoredBox(
                        color: AppTheme.of(context).primary_color,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        if (update_state.busy && phase != ApkUpdatePhase.downloading)
          const Padding(
            padding: EdgeInsets.all(AppTheme.spacing_sm),
            child: CupertinoActivityIndicator(),
          ),
        if (status != null) ...[
          const SizedBox(height: AppTheme.spacing_md),
          Semantics(
            liveRegion: phase != ApkUpdatePhase.downloading,
            child: Text(
              status,
              textAlign: TextAlign.center,
              style: AppTheme.of(context).body_medium,
            ),
          ),
        ],
        const SizedBox(height: AppTheme.spacing_md),
        if (phase == ApkUpdatePhase.permission_required) ...[
          CupertinoButton.filled(
            minimumSize: AppTheme.button_min_size,
            onPressed: controller.openPermissionSettings,
            child: const Text('설치 출처 설정 열기'),
          ),
          const SizedBox(height: AppTheme.spacing_sm),
          CupertinoButton(
            minimumSize: AppTheme.button_min_size,
            onPressed: controller.install,
            child: const Text('권한 확인 및 설치'),
          ),
          const SizedBox(height: AppTheme.spacing_sm),
          CupertinoButton(
            minimumSize: AppTheme.button_min_size,
            onPressed: controller.abandon,
            child: const Text('취소'),
          ),
        ] else if (phase == ApkUpdatePhase.ready) ...[
          CupertinoButton.filled(
            minimumSize: AppTheme.button_min_size,
            onPressed: controller.install,
            child: const Text('설치'),
          ),
          const SizedBox(height: AppTheme.spacing_sm),
          CupertinoButton(
            minimumSize: AppTheme.button_min_size,
            onPressed: controller.abandon,
            child: const Text('취소'),
          ),
        ] else if (phase == ApkUpdatePhase.downloading) ...[
          CupertinoButton(
            minimumSize: AppTheme.button_min_size,
            onPressed: controller.cancelDownload,
            child: const Text('다운로드 취소'),
          ),
        ] else if (!update_state.busy &&
            phase != ApkUpdatePhase.installer_opened)
          CupertinoButton.filled(
            minimumSize: AppTheme.button_min_size,
            onPressed: can_start ? controller.startDownload : null,
            child: Text(
              phase == ApkUpdatePhase.failed || phase == ApkUpdatePhase.canceled
                  ? '다시 다운로드'
                  : '업데이트',
            ),
          ),
        if (phase == ApkUpdatePhase.installer_opened)
          CupertinoButton(
            minimumSize: AppTheme.button_min_size,
            onPressed: () async {
              await controller.onResume();
              if (context.mounted) {
                ref.invalidate(installedApkInfoProvider);
                await ref.read(appUpdateControllerProvider.notifier).check();
              }
            },
            child: const Text('설치 후 다시 확인'),
          )
        else
          CupertinoButton(
            minimumSize: AppTheme.button_min_size,
            onPressed: can_check
                ? () async {
                    ref.invalidate(installedApkInfoProvider);
                    await ref
                        .read(appUpdateControllerProvider.notifier)
                        .check();
                  }
                : null,
            child: policy_state.checking
                ? const CupertinoActivityIndicator()
                : const Text('다시 확인'),
          ),
      ],
    );
  }

  String _size(int bytes) => bytes < 1024 * 1024
      ? '${(bytes / 1024).toStringAsFixed(0)} KB'
      : '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}

class ApkUpdatePage extends ConsumerStatefulWidget {
  const ApkUpdatePage({super.key});

  @override
  ConsumerState<ApkUpdatePage> createState() => _ApkUpdatePageState();
}

class _ApkUpdatePageState extends ConsumerState<ApkUpdatePage> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      ref.invalidate(installedApkInfoProvider);
      unawaited(ref.read(appUpdateControllerProvider.notifier).check());
    });
  }

  @override
  Widget build(BuildContext context) {
    final busy = ref.watch(
      apkUpdateControllerProvider.select((value) => value.busy),
    );
    final controller = ref.read(apkUpdateControllerProvider.notifier);
    return PopScope(
      canPop: !busy,
      onPopInvokedWithResult: (did_pop, _) {
        if (did_pop) unawaited(controller.abandon());
      },
      child: CupertinoPageScaffold(
        backgroundColor: AppTheme.of(context).background_color,
        navigationBar: const CupertinoNavigationBar(middle: Text('업데이트')),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppTheme.spacing_lg),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ExcludeSemantics(
                      child: Icon(
                        CupertinoIcons.arrow_down_circle,
                        size: 64,
                        color: AppTheme.of(context).primary_color,
                      ),
                    ),
                    SizedBox(height: AppTheme.spacing_md),
                    Text(
                      '업데이트 확인',
                      style: AppTheme.of(context).heading_medium,
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: AppTheme.spacing_lg),
                    ApkUpdatePanel(required_update: false),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

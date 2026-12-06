// ignore_for_file: non_constant_identifier_names, constant_identifier_names

enum ApkUpdateError {
  policy_unavailable,
  no_newer_build,
  network,
  insufficient_storage,
  integrity_failed,
  signature_mismatch,
  package_mismatch,
  version_mismatch,
  permission_denied,
  installer_unavailable,
  canceled;

  String get message => switch (this) {
    policy_unavailable => '업데이트 정보를 확인하지 못했어요. 다시 확인해 주세요.',
    no_newer_build => '설치 가능한 새 버전이 아직 제공되지 않았어요.',
    network => '다운로드를 완료하지 못했어요. 네트워크를 확인하고 다시 시도해 주세요.',
    insufficient_storage => '저장 공간이 부족해요. 공간을 확보한 후 다시 시도해 주세요.',
    integrity_failed => '설치 파일을 확인하지 못했어요. 다시 다운로드해 주세요.',
    signature_mismatch => '현재 앱과 서명이 다른 설치 파일은 설치할 수 없어요.',
    package_mismatch => 'ShiftMate 설치 파일이 아니어서 설치할 수 없어요.',
    version_mismatch => '설치 파일의 버전 정보가 일치하지 않아요.',
    permission_denied => '이 앱의 설치 출처 허용이 필요해요.',
    installer_unavailable => 'Android 설치 화면을 열지 못했어요. 다시 시도해 주세요.',
    canceled => '다운로드를 취소했어요.',
  };
}

class ApkUpdateException implements Exception {
  final ApkUpdateError error;

  const ApkUpdateException(this.error);
}

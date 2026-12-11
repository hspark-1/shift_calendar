// ignore_for_file: constant_identifier_names, non_constant_identifier_names

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show appFlavor;

/// 앱 전역 상수
class AppConstants {
  AppConstants._();

  /// 앱 이름
  static const String app_name = 'ShiftMate';

  /// 앱 버전
  static const String app_version = '1.3.0';

  /// 외관 설정은 기본 활성화. 필요 시 라이트로 되돌리는 빌드 게이트.
  static const bool dark_mode_enabled = bool.fromEnvironment(
    'APP_DARK_MODE_ENABLED',
    defaultValue: true,
  );

  /// 서버 API 호환 규격. 스토어 버전·빌드 번호와 독립적으로 관리한다.
  /// 일반 Release/Profile은 3이며, 직접 배포 Android Release의
  /// 구버전 QA APK에만 명시적으로 호환 번호 1을 허용한다.
  static const int _current_api_compatibility_version = 3;
  static const int _debug_api_compatibility_version = int.fromEnvironment(
    'DEBUG_API_COMPATIBILITY_VERSION',
    defaultValue: _current_api_compatibility_version,
  );
  static const bool _android_direct_qa_compatibility_v1 = bool.fromEnvironment(
    'ANDROID_DIRECT_QA_BUILD6_COMPATIBILITY_V1',
  );

  static final int api_compatibility_version = resolveApiCompatibilityVersion(
    debug_mode: kDebugMode,
    release_mode: kReleaseMode,
    android_direct:
        !kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android &&
        appFlavor == 'direct',
    debug_override: _debug_api_compatibility_version,
    qa_compatibility_v1: _android_direct_qa_compatibility_v1,
  );

  static int resolveApiCompatibilityVersion({
    required bool debug_mode,
    required bool release_mode,
    required bool android_direct,
    required int debug_override,
    required bool qa_compatibility_v1,
  }) {
    if (debug_mode) {
      return debug_override >= 0 && debug_override <= 2147483647
          ? debug_override
          : _current_api_compatibility_version;
    }
    // 정상 출시 및 다른 플랫폼에서 임의 호환 번호 상승/강하가 발생하지 않는다.
    if (release_mode && android_direct && qa_compatibility_v1) {
      return 1;
    }
    return _current_api_compatibility_version;
  }

  /// 카카오 Stage Native App Key (--dart-define으로 전달)
  static const String _kakao_stage_native_app_key = String.fromEnvironment(
    'KAKAO_NATIVE_APP_KEY_STAGE',
    defaultValue: '',
  );

  /// 카카오 Production Native App Key (--dart-define으로 전달)
  static const String _kakao_release_native_app_key = String.fromEnvironment(
    'KAKAO_NATIVE_APP_KEY',
    defaultValue: '',
  );

  /// Debug는 Stage, Profile/Release는 Production 키를 사용한다.
  static String get kakao_native_app_key =>
      kDebugMode ? _kakao_stage_native_app_key : _kakao_release_native_app_key;

  /// 현재 빌드에서 필수인 Dart define 이름.
  static String get kakao_native_app_key_define_name =>
      kDebugMode ? 'KAKAO_NATIVE_APP_KEY_STAGE' : 'KAKAO_NATIVE_APP_KEY';

  /// Google iOS OAuth client ID (--dart-define으로 전달)
  static const String google_ios_client_id = String.fromEnvironment(
    'GOOGLE_IOS_CLIENT_ID',
    defaultValue: '',
  );

  /// Google Web application OAuth client ID (--dart-define으로 전달)
  /// Android와 iOS ID Token의 서버 audience로 사용한다.
  static const String google_server_client_id = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue: '',
  );

  /// 기본 타임존
  static const String default_timezone = 'Asia/Seoul';

  /// 그룹 API 단계별 활성화 플래그.
  ///
  /// Stage 계약 검증이 끝나기 전에는 빌드 종류와 관계없이 기본 비활성화한다.
  static const bool group_api_enabled = bool.fromEnvironment(
    'GROUP_API_ENABLED',
    defaultValue: false,
  );
  static const bool group_p1_enabled = bool.fromEnvironment(
    'GROUP_P1_ENABLED',
    defaultValue: false,
  );

  /// 그룹 수정의 시간대 입력만 임시로 숨긴다.
  static const bool group_edit_timezone_enabled = bool.fromEnvironment(
    'GROUP_EDIT_TIMEZONE_ENABLED',
    defaultValue: false,
  );

  /// 서버 계정 전체 푸시 수신 설정. 서버 선배포 후 명시 활성화한다.
  static const bool push_preferences_ui_enabled = bool.fromEnvironment(
    'PUSH_PREFERENCES_UI_ENABLED',
    defaultValue: true,
  );

  /// 게시판 신고, 작성자 숨기기 및 차단 관리의 앱 노출을 제어한다.
  static const bool support_board_moderation_enabled = bool.fromEnvironment(
    'SUPPORT_BOARD_MODERATION_ENABLED',
    defaultValue: false,
  );

  /// Apple 로그인 기능 플래그.
  ///
  /// 서버의 challenge/login/callback 계약과 Apple Developer 설정이 모두
  /// 준비된 빌드에서만 true로 주입한다.
  static const bool apple_login_enabled = bool.fromEnvironment(
    'APPLE_LOGIN_ENABLED',
    defaultValue: false,
  );

  /// 로컬 저장소 키
  static const String storage_key_token = 'access_token';
  static const String storage_key_refresh_token = 'refresh_token';
  static const String storage_key_user = 'user_data';
  static const String storage_key_shift_pattern = 'shift_pattern';
}

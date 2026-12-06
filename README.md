# ShiftMate

교대 근무 일정 관리 및 친구 일정 공유를 위한 Flutter 애플리케이션입니다.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Android 배포 채널

Android는 `direct`(자사 APK 직접 배포)와 `store`(스토어 배포)를 분리합니다.
Android 실행·빌드 시에는 채널을 명시하고 iOS는 기존 명령을 사용합니다. VS Code/Cursor Android 로컬 업데이트 테스트는 `ShiftMate (Android direct debug local update test v0)`를 선택합니다(현재 QA 실기기의 versionCode6을 Gradle Debug 환경변수로 보존). `flutter run`에는 `--build-number`를 사용하지 않습니다.

신규 Android 출시 시 `--build-number`는 실제 내부 versionCode로, 이전에 발급한 최고 번호보다 커야 합니다. 표시용 번호는 `--dart-define=ANDROID_RELEASE_BUILD_NUMBER=1`처럼 별도로 지정합니다. 버전별 번호 초기화 및 서버 URL 호환 기준은 [Android versionCode 관리 가이드](_docs/APP_VERSION_POLICY.md#android-versioncode-관리)를 따릅니다. 아래 기존 빌드 명령은 과거 QA 재현 예시이며 새 출시 번호로 사용하지 않습니다.

```bash
ORG_GRADLE_PROJECT_SHIFTMATE_DEBUG_BUILD_NUMBER=6 flutter run --flavor direct --dart-define-from-file=.env --dart-define=USE_LOCAL_API=true --dart-define=DEBUG_API_COMPATIBILITY_VERSION=0 -d <Android-device-id>
flutter build apk --release --flavor direct --dart-define-from-file=.env --build-name=1.2.0 --build-number=4
```

직접 배포 업데이트 계약/인수는 [Android APK 업데이트 구현 계획](_docs/ANDROID_APK_UPDATE_FRONTEND_IMPLEMENTATION_PLAN.md)을 참고하세요. 현재 Debug 서명 Release APK는 제한된 QA용이며 정식 키 전환·서버 정책 활성화는 별도 작업입니다.

Android 구버전 강제 업데이트 QA용 호환1 빌드6은 아래 플래그를 **이 테스트 명령에만** 추가합니다. 기본 Release는 호환2입니다.

```bash
flutter build apk --release --no-pub --flavor direct --dart-define-from-file=.env --dart-define=ANDROID_DIRECT_QA_BUILD6_COMPATIBILITY_V1=true --build-name=1.2.0 --build-number=6
```

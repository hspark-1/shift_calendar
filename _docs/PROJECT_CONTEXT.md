# 프로젝트 컨텍스트

## 문의 게시판 공식 답변 푸시 (2026-12-20, ADR-0170)

- **Behavior change** 앱의 게시판 관리에서 관리자가 다른 계정의 문의에 새 공식 답변을 등록하면 서버가 작성자에게 `SUPPORT_REPLY` 알림을 생성한다. 작성자의 추가 설명과 관리자 본인의 문의에 단 답변은 알림 생성에서 제외된다. 앱은 기존 `NOTIFICATIONS` 푸시를 수신하고 알림 탭을 연다. 고정 안내 문구는 문의 게시판의 **내 문의**로 안내한다. [서버 계약](../../shift_calendar_server/_docs/SUPPORT_BOARD_SERVER_GUIDE.md#공식-답변-알림)
- **Behavior change(FE)** 가입 완료 계정이 앱으로 복귀하면 `AuthWrapper`에서 기존 미읽음 개수 API를 조회한다. 전체 푸시 OFF이거나 Firebase가 비활성인 환경에서도 복귀 시 배지에 반영된다. 목록 조회로 읽음 처리한 뒤 도착한 이전 개수 응답은 `NotificationNotifier`가 폐기한다. `SUPPORT_REPLY`는 기존 일반 알림 카드에 서버 문구를 표시한다. [미읽음 배지와 답변 알림](PUSH_NOTIFICATION_GUIDE.md#미읽음-배지와-문의-답변)
- **Behavior change(ADR-0171)** 지원을 표시한 앱의 새 공식 답변 알림에는 **답변 보기**가 표시된다. 작성자 권한으로 해당 답변을 조회해 문의 상세 상단에 보여주고, **전체 대화 보기**로 일반 상세를 확인한다. 뒤로가기로 알림 탭에 돌아온다. 응답 계약·권한·구버전 배포 기준은 [서버·Flutter 작업계획](SUPPORT_REPLY_NOTIFICATION_ACTION_PLAN.md)을 따른다.

## 카카오톡 초대 출시 앱 1.4.1(1) (2026-12-20, ADR-0169)

- 공용 표시 버전은 1.4.1(1), 앱 API 호환 번호는 4다. Android 직접 배포는 실제 `versionCode` 12를 사용한다. 기존 호환 3 앱의 강제 업데이트는 채널별 서버 최소값이 4일 때 적용된다. [출시 기록](releases/1.4.1.md) · [앱 업데이트 정책](APP_VERSION_POLICY.md#2026-12-20-1411--api-호환-4)

## 카카오톡 초대 운영 활성화 (2026-12-20, ADR-0167)

- **Behavior change** Profile·Release가 센터의 인증 초대 API에 연결된다. 카카오 친구·그룹 템플릿은 유형별 운영 빌드 설정에서 읽고, 보류한 링크는 운영 전용 보안 저장 키를 사용한다. 서버가 `INVITATIONS_DISABLED`를 반환하면 공유·확인 화면에 사용 불가를 표시한다.
- 현행 서버의 공개 안내는 `GET /invite/{token}`으로 제공한다. 배포된 www 정적 안내가 호출하는 `POST /invitation-status`에 대응하는 공개 API가 현행 서버에 없다. [운영 활성화와 플랫폼 검증](KAKAO_INVITE_FLUTTER_PLAN.md#11-운영-활성화) · [www 연결](app_store_web/DEPLOY_GUIDE.md#2026-12-20-운영-초대-안내-연결)

## 친구·그룹 초대 오버레이 (2026-12-15, ADR-0166)

- **Behavior change(UI)** 앱이 활성화되고 가입 및 업데이트 확인을 마치면, 친구·그룹 화면이나 작성 폼 및 저장 중 모달 위에 초대 확인을 연다. 초대는 [전용 Navigator](../lib/features/invitation/presentation/invitation_overlay.dart)에서 표시되므로 X나 시스템 뒤로가기로 초대만 닫을 수 있고, 기존 화면의 저장 및 닫기 결과도 자체 Navigator로 전달된다.
- 초대에서 캘린더나 받은 요청으로 이동할 때는 [메인 탭](../lib/core/navigation/main_tab_page.dart)이 앞에 남은 루트 화면이 닫힌 뒤 목적지를 연다. 오버레이의 역할·의존성·사용 예와 테스트는 [초대 오버레이](KAKAO_INVITE_FLUTTER_PLAN.md#10-초대-오버레이)에 있다.

## 카카오톡 그룹 초대 중앙 모달 (2026-12-15, ADR-0165)

- **Behavior change(UI)** 그룹 캘린더 초대 링크를 열면 현재 화면 위 중앙 카드에서 그룹 이름, 초대한 사람, 인원, 참여 상태와 후속 버튼을 확인한다. 친구 초대와 같은 제목·닫기·기본 버튼을 사용하고, 창이 짧으면 본문을 스크롤한다.
- 참여 성공과 이미 가입된 그룹은 기존 그룹 탭과 캘린더 경로로 연결한다. 받은 지정 초대가 있으면 받은 그룹 초대 화면을 연다. [파일과 모의 실행](KAKAO_INVITE_FLUTTER_PLAN.md#9-그룹-초대-중앙-모달)

## 카카오톡 친구 초대 중앙 모달 (2026-12-15, ADR-0164)

- **Behavior change(UI)** 카카오톡 친구 초대를 열면 `친구 추가`라는 제목의 중앙 카드에서 프로필, 친구 관계 상태와 후속 버튼을 확인한다. 이미 친구인 경우 `이미 친구입니다`와 `친구 캘린더 열기`를 표시한다. 닫기 버튼으로 원래 화면에 돌아갈 수 있고, 가용 높이가 짧으면 본문을 스크롤한다.
- 등록된 번호가 있으면 기존 가입 완료 게이트를 통과한 친구 초대 상세에서 `friend.phone_last4`를 받아 프로필 이름 아래에 `•••• 1234` 형식으로 작게 표시한다. 응답에 네 자리 숫자가 없으면 해당 줄을 생략한다. [서버 초대 계약](../../shift_calendar_server/_docs/INVITATION_LINKS_GUIDE.md#api-계약)
- [탭 탐색](../lib/core/navigation/main_tab_page.dart)이 가입과 앱 준비 확인 후 초대 오버레이에서 `CupertinoDialogRoute`를 연다. 초대 화면은 친구 검색의 `FriendModalHeader`, `FriendModalProfile`, `FriendModalPrimaryButton`을 재사용한다. 기존 친구 목록에 초대 상대가 있으면 캘린더로 연결하고, 목록에 없으면 친구 탭 목록을 연다. [파일 역할과 모의 실행](KAKAO_INVITE_FLUTTER_PLAN.md#8-친구-초대-중앙-모달)

## Flutter Stage 초대 API 연결 (2026-12-20, ADR-0168)

- **Behavior change** 기본 iOS·Android Debug가 Stage 주소를 사용할 때 [API repository](../lib/features/invitation/data/api_invitation_repository.dart)가 기존 인증 Dio와 `AccountRequestScope`를 통해 초대를 발급·조회·처리한다. 발급 응답의 토큰과 이름은 기존 카카오 SDK 공유 요청에 전달한다. 로컬 API 주소를 사용하는 Debug에서는 실제 초대를 비활성화한다.
- 실제 친구 메뉴는 `KAKAO_FRIEND_INVITE_TEMPLATE_ID_STAGE`, 그룹 메뉴는 `KAKAO_GROUP_INVITE_TEMPLATE_ID_STAGE`가 각각 필요하다. 환경 설정, 계약, 파일 역할과 검증 명령은 [Stage 초대 API 연결](KAKAO_INVITE_FLUTTER_PLAN.md#7-stage-초대-api-연결)을 따른다.

## 카카오톡 초대 Phase 4 모의 구현 (2026-12-15, ADR-0162)

- **Behavior change** Android 공용 Activity의 HTTPS·`kakaolink` 필터와 iOS Scene이 초대를 네이티브 채널로 전달한다. `ShiftMateApp`이 파싱하고 가입 완료된 `MainTabPage`가 업데이트 검사·앱 활성·초대 오버레이 준비 상태를 확인해 한 번만 확인 화면을 연다. 기존 카카오 `oauth` 콜백은 기존 SDK에서 처리한다.
- Debug의 `INVITATION_MOCK_ENABLED=true`에서 `sm-mock-` 초대 조회·친구 요청·그룹 참여 상태와 카카오 공유 대역을 사용한다. 파일별 역할, 의존성과 실행 예는 [모의 구현과 실행](KAKAO_INVITE_FLUTTER_PLAN.md#6-모의-구현과-실행)에 있다.
- iPhone에서 모의 메뉴를 보려면 VS Code의 `ShiftMate (iOS debug invitation mock)`으로 새로 실행한다. 초대 옵션은 컴파일 시 읽는다. 친구 탭 오른쪽 상단의 친구 추가 아이콘과 그룹 정보의 `친구 초대`에서 확인한다. [VS Code 실행 구성](../.vscode/launch.json)

## 카카오톡 초대 Phase 4 Flutter 계획 (2026-12-14)

- [Phase 4 개발 계획](KAKAO_INVITE_FLUTTER_PLAN.md)은 Phase 3 스텝 6의 운영 링크·플랫폼 설정과 Stage 미완료 항목을 인계한다. 기존 `AuthWrapper`, `AppUpdateGate`, Riverpod, `Navigator` 및 친구·그룹 기능에 의존한다. 링크 최초·재수신, 가입 복원, 모의 친구·그룹 화면, 공통 카카오 공유의 구현 순서와 Stage 인수 체크리스트로 사용한다.
- 앱은 Phase 2의 인증 상세 조회·친구 요청·그룹 수락 계약을 연결한다. `/invitation-status`는 웹 안내에 사용한다. 현재 친구 요청의 `addressee_user_id`와 계정 지정 그룹 초대는 기존 계약이다. Stage API와 실제 템플릿 연결은 모의 개발 후, 운영 발송은 실제 vhost·API·앱의 토큰 로그 검증 후 진행한다.

## 카카오톡 초대 Phase 3 웹·인프라 계획 (2026-12-14)

- [Phase 3 작업 계획](KAKAO_INVITE_WEB_INFRA_PLAN.md)은 공통 초대 안내, 직접 배포 APK 설치 안내, 카카오 메시지 이미지, Android App Links·iOS Universal Links, Nginx 로그 보호의 구현 순서와 Stage 인수 기준을 정의한다. 기존 www 배포 가이드, 인접 서버의 APK 정책 API와 Phase 2 공개 검증 계약, 실제 Android 서명 및 iOS 앱 식별자에 의존한다. Phase 3 착수와 Phase 4 앱 링크 인계에 사용한다.
- Android 1.4.0(내부 빌드 11)의 서버 반영은 별도 출시 작업이다. 다운로드 안내는 기존 APK 정책 API의 버전·크기·URL을 표시하며, Phase 3에서는 API 응답과 화면·다운로드의 일치를 확인한다. 웹·이미지·Nginx 설정은 병행 착수하고 Phase 2 공개 검증기는 Stage에서 연결한다.
- [스텝 1 환경 확인 및 공개 조회 계약안](KAKAO_INVITE_WEB_STEP1.md)은 Stage API·실제 Nginx vhost·Alloy 수집 설정에 근거한다. Stage 웹 후보와 `POST /invitation-status`의 요청·응답 예, Phase 2 Express 업스트림, 단계별 로그 인수 기준을 담고 있다. 스텝 2에서 상태별 모의 응답을 만들고 Stage에서 실제 API를 연결할 때 사용한다.
- 스텝 2에서 정적 초대 안내와 APK 설치 안내를 구현했다. 초대 안내는 같은 origin의 공개 조회로 초대 유형을 확인하고 설치 후 초대 메시지 재클릭을 안내한다. APK 안내는 schema 2의 공식 URL을 검증하고 사용자가 버튼을 누르면 다운로드한다. 승인된 앱 연결 호스트는 배포본의 `data-app-link-origin`으로 설정한다. 자산별 역할과 Nginx 경로, 롤백은 [웹 배포 가이드](app_store_web/DEPLOY_GUIDE.md#2026-12-14-초대apk-설치-안내-페이지)에 기록했다.
- 스텝 4의 [앱 연결 파일과 Nginx 설정](app_store_web/DEPLOY_GUIDE.md#2026-12-14-앱-연결-파일과-nginx-설정)은 현재 인증서로 확인한 앱 식별자, 웹 vhost용 고정 경로 로그, 실제 800×400 카카오 원본과 정적 경로를 제공한다. Phase 2 공개 상태 조회가 준비되면 환경별 vhost에서 해당 프록시를 활성화한다. `stage-www.shiftmate.co.kr`과 `stage-open.shiftmate.co.kr`은 DNS·TLS 준비가 필요한 후보 주소다.
- `www.shiftmate.co.kr`에 안내 화면을 공개할 때는 [단일 HTML 배포본](app_store_web/DEPLOY_GUIDE.md#2026-12-14-배포용-단일-html-두-파일)을 사용한다. `build_standalone.py`는 개발 원본 HTML·CSS·JS와 앱 아이콘에서 `standalone/invite.html`, `standalone/download.html`을 생성하고 CSP 해시를 계산한다. API 프록시와 앱 연결 JSON·카카오 공유 PNG의 기존 공개 경로를 사용한다.
- [스텝 5 검증 결과](KAKAO_INVITE_WEB_STEP5.md)는 실제 공개 HTML·연결 JSON·APK와 Stage API 검증을 기록한다. 두 HTML과 연결 JSON이 공개됐고, 운영자가 `/download/release`를 적용한 뒤 설치 화면에 버전·크기·APK 다운로드 버튼이 표시되는 것을 확인했다. 기존 HTML location을 복제하지 않고 데이터 경로를 연결하는 방법과 로그 설정은 [기존 www 적용 순서](app_store_web/DEPLOY_GUIDE.md#2026-12-14-기존-www에-api와-로그-연결)를 사용한다.
- **Behavior change(Android)** [공용 AndroidManifest](../android/app/src/main/AndroidManifest.xml)의 `MainActivity`가 `https://www.shiftmate.co.kr/invite/` 아래의 링크를 `autoVerify`로 등록한다. direct·store 빌드가 같은 필터를 사용한다. 공개 `assetlinks.json`은 HTTP 200으로 응답했고 배포 패키지·서명 지문과 일치했다.
- **Behavior change(iOS)** [Runner 권한](../ios/Runner/Runner.entitlements)에 `applinks:www.shiftmate.co.kr`을 등록했다. `/invite/{token}`의 허용 범위는 공개 AASA에서 지정한다. 두 플랫폼에서 토큰 전달, 로그인 후 복원 및 초대 화면 이동은 Phase 4 앱 처리와 실기기 인수에서 검증한다.

## 1.4.0(1) iOS IPA와 Android 내부 번호 11 빌드 (2026-12-14)

- UI 간격·다크 화면 변경을 포함한 공용 버전은 `1.4.0+1`이다. iOS 앱·위젯은 1.4.0(1), Android direct는 1.4.0(1) 표시와 실제 versionCode 11을 사용한다. API 호환 번호는 3이다.
- 생성 파일은 [App Store IPA](../build/ios/releases/1.4.0-1/ipa/ShiftMate.ipa)와 [Android APK](../build/android/releases/1.4.0-11/ShiftMate-1.4.0-11-android.apk)다. [1.4.0 빌드 기록](releases/1.4.0.md)에 재현 명령, 파일·메타데이터 역할, 서명 및 해시 검증, 롤백을 기록했다.

## Flutter 공용 간격과 다크 표면 (2026-12-14, ADR-0159)

- **Behavior change(UI)** 로그인·가입·프로필, 캘린더와 일정·근무 입력, 친구·그룹·알림, 설정·출근 알람, 업데이트와 문의 게시판에 공용 간격을 적용한다. 같은 그룹 안에는 8dp, 본문 좌우 여백과 일반 카드의 사방에는 16dp, 큰 섹션 사이에는 24dp를 기본으로 한다. 버튼은 본문과 시트에서 최소 48dp의 높이를 확보하고 나란히 놓인 액션 사이에는 8dp를 둔다. Cupertino 상단 바의 고정 높이, 달력 날짜 격자, 작은 배지와 행 구분선에는 해당 컴포넌트의 크기 정책을 적용한다.
- 다크 화면은 바닥 `#121417`, 기본 카드 `#1C1F24`, 시트와 하단 탭 `#262A31` 순서로 밝아진다. 제목과 일반 본문은 `#E6E8EB`, 보조 본문은 `#A0A6AE`, 표시용 파랑은 `#86ADD1`을 사용한다. 본문·보조·주요 액션 글자의 대비를 실제 배경과 대조한다. 근무 배지의 글자색은 겹쳐 보이는 실제 배경과 비교하고, 저장된 근무색과 소셜 로그인 자산은 해당 기능의 원본을 사용한다.
- 파일 역할과 사용 예 — `AppTheme.page_insets`는 16dp 수평 여백, `AppTheme.card_insets`는 16dp 사방 패딩, `AppTheme.button_min_size`는 48×48dp 최소 제약이다. 시트와 다크 하단 바는 `AppTheme.of(context).elevated_surface_color`를 사용한다. 근무 입력 카드의 `ShiftTypeSelectionGrid`는 48dp 버튼이 들어가는 열 수를 계산하고, 여러 줄이 가용 높이를 넘으면 카드 안에서 스크롤된다.
- 화면 점검 시 라이트·다크, 320–430dp 휴대폰, 가로·태블릿, 짧은 창과 키보드가 있는 상태에서 버튼과 스크롤 접근을 확인한다. 화면 모드 설정은 ADR-0145, 근무 표시 테두리는 ADR-0158, 검증과 롤백은 [작업 로그](WORKLOG.md#2026-12-14-앱-전체-간격과-다크-모드-검토)를 따른다.

## 시스템 화면 확대와 글자 배율 (2026-12-13, ADR-0154)

- **Behavior change(UI)** ShiftMate의 Flutter 화면은 기기별 기본 표시 크기에 맞춰 배치하고 시스템 글자 배율을 1.0으로 고정한다. Android는 `DENSITY_DEVICE_STABLE / DENSITY_DEFAULT`를 기준으로 사용한다. iOS는 화면의 `nativeBounds`와 UIKit `scale`을 사용하며, 화면 패널보다 큰 표준 UIKit 캔버스를 사용하는 1080×1920 Plus와 1080×2340 mini에는 각각 414×736pt와 375×812pt를 적용한다. 현재 앱 창 크기는 기준 배율로 환산하므로 분할 창과 폴더블의 가용 공간을 반영한다.
- `ShiftMateApp → CupertinoApp.builder → AppDisplayViewport → AppUpdateGate → Navigator` 순서로 앱 전체에 적용한다. Flutter의 레이아웃 제약과 `MediaQuery`를 같은 좌표계로 변환하고 `FittedBox`에서 실제 창에 그린다. 안전영역, 키보드, 시스템 제스처 영역, 힌지 좌표를 함께 환산한다. 피커 손잡이의 끌기 시작점과 이동량은 시트 내부 좌표를 쓴다. 네이티브 기준값을 읽지 못하면 현재 창의 기본 제약으로 표시하고 글자 배율 1.0을 적용한다.
- 파일 역할·의존성·사용 예 — [공용 viewport](../lib/core/widgets/app_display_viewport.dart)는 Flutter `MediaQuery`, `FittedBox`와 `shiftmate/display_metrics` 채널을 사용한다. 앱 시작 시 `readAppDisplayMetrics()` 결과를 `ShiftMateApp(initial_display_metrics: ...)`에 전달한다. [Android 공용 Activity](../android/app/src/main/kotlin/com/hspark/shiftmate/ShiftMateFlutterActivity.kt)는 Flutter Android embedding과 SDK `DisplayMetrics`를 사용하며 store/direct 양쪽 `MainActivity`가 상속한다. iOS [AppDelegate](../ios/Runner/AppDelegate.swift)는 기존 엔진 초기화 콜백에서 같은 채널을 등록하고 UIKit 화면 정보를 제공한다.
- [Viewport 위젯 테스트](../test/core/widgets/app_display_viewport_test.dart)는 Flutter test와 모의 플랫폼 채널을 사용한다. 루트에서 `flutter test --no-pub test/core/widgets/app_display_viewport_test.dart test/widget_test.dart test/features/calendar/presentation/widgets/picker_sheet_drag_test.dart --dart-define=KAKAO_NATIVE_APP_KEY_STAGE=test-stage-key`로 배율 전환, 안전영역 및 터치 회귀를 확인한다. 영향과 롤백은 [WORKLOG](WORKLOG.md)를 따른다.

## 일반 로그아웃의 푸시 정리 의존성 (2026-12-12, ADR-0151)

- `AuthWrapper`가 계정 푸시 설정을 구독하고 ON 또는 레거시 모드 진입 시 권한과 기기 동기화를 요청한다. `PushCoordinator`는 요청 시 현재 모드만 읽는다. 이 구조에서 `AuthNotifier.logout()`는 서버 요청 전에 푸시 세션을 종료할 수 있다.

## 회원가입 중단은 현재 기기 로그아웃으로 처리 (2026-12-12, ADR-0150)

- **Behavior change** 가입 화면의 '나가기' 확인은 설정과 같은 로그아웃 경로를 사용한다. 기존 `POST /auth/logout`에 현재 리프레시 토큰과 설치 UUID를 전달하고, 서버 응답이 성공하면 해당 토큰의 무효화와 설치 연결 해제를 확인할 수 있다.
- 로그아웃 요청은 본문의 리프레시 토큰으로 처리하며 접근 토큰 갱신을 건너뛴다. 서버 요청 오류 시에도 소셜 SDK와 로컬 토큰을 정리하는 기존 정책을 적용한다. 로컬 정리 성공 시에는 가입 입력과 계정별 캐시를 폐기하고 로그인 화면을 연다. 기기 로그인 정보 정리 실패 시 재시도를 안내한다.

## 휴대폰 인증·가입 중단 리뷰 후속 (2026-12-12, ADR-0148)

- 가입 중단을 확인하면 현재 번호와 중복 기록을 보존한 채 진행 요청/증명을 취소한다. 로컬 토큰 삭제 실패 시 폼을 유지하며, 발송 직전에 폼 입력과 요청 번호를 동기화한다. 성공 시에만 화면 및 계정 캐시를 폐기하고 로그인으로 복귀한다. 로그아웃 계약은 위 ADR-0150을 따른다.
- 동일 화면 내 늦은 `PHONE_ALREADY_EXISTS`는 현재 입력이 아닌 요청 당시 번호에 기록한다. 늦은 일반 오류/성공은 새 입력의 인증 흐름을 덮어쓰지 않는다. 409 및 429 HTTP·멱등 계약은 기존과 같다.
- **Behavior change (ADR-0149):** 번호 변경 후 도착한 챌린지 429의 유효한 Retry-After는 같은 인증 화면의 발송 대기에 반영한다. 현재 번호·인증 단계·오류를 보존하고 기존 대기와 새 대기 중 더 늦은 종료 시각을 사용한다. 취소된 요청이나 폐기된 화면의 대기 갱신은 폐기한다.
- Dio와 AuthRepository의 갱신은 같은 `tokenServiceProvider`의 세션 세대와 원래 refresh token을 확인한다. 로그인/종료 때 세대를 먼저 바꾸고 로그인 저장·갱신 저장·삭제를 직렬화하므로 이전 응답이 로컬 종료를 되돌리거나 다음 로그인 토큰을 덮지 못한다.
- **Behavior change:** 푸시 초기화(권한 요청/기기 동기화 포함)는 가입 완료 후에만 시작하고, 미완료→완료 전환에서도 같은 user ID로 시작한다. 백엔드 API/워커도 미완료 또는 가입 전 동기화한 기기를 제외한다.

## 휴대폰 인증 충돌·입력 및 가입 중단 UX (2026-12-12, ADR-0147)

- **Behavior change (ADR-0152)** 가입·프로필 수정에서 인증번호 받기를 누르면 확인을 시작하며 입력 키패드를 닫는다. 중복 등 오류는 번호 필드 아래에 표시하며, 정상 응답은 인증번호 입력으로 초점을 옮긴다. 재발송 시 인증번호에 이미 초점이 있으면 유지한다.
- **Behavior change:** 같은 가입/프로필 편집 화면에서 백엔드가 `PHONE_ALREADY_EXISTS`로 거절한 번호는 인증 번호 받기 버튼과 Controller의 실제 API 호출에서 모두 차단한다. 다른 유효 번호는 기존 서버/SDK 대기 시간이 끝난 상태라면 즉시 새 시도가 가능하다. 거절한 번호로 되돌려 입력해도 같은 화면 수명 동안 차단 및 기존 안내를 복원하며 화면 종료 후 메모리는 폐기한다. 다른 409 및 429/네트워크 복구 계약은 유지하고 서버 제한을 우회하지 않는다.
- 프로필 번호 입력은 인증 버튼 표시 여부가 바뀌어도 동일한 입력 위젯과 FocusNode를 유지한다. 번호 형식·필수 오류는 편집을 끝내고 포커스가 벗어난 뒤 표시하며 입력값의 검증/저장 제한은 유지한다.
- 가입 화면에 '나가기'와 뒤로가기 중단 확인을 제공한다. 확인 시 진행 중인 전화 인증을 취소하고 `AuthNotifier.cancelProfileSetup()`에서 공통 로그아웃을 실행한다. 가입 저장 중에는 결과 확인 이후에 중단할 수 있다.
- `PhoneVerificationController`의 화면 수명에 기존 `AccountRequestScope`를 연결하여 dispose에서 challenge/verify 전송·401 갱신의 취소 및 늦은 UI/Firebase 콜백 보호를 유지한다. 이미 발송/처리 중인 요청은 소급 취소할 수 없다. 신규 DB/env/API DTO·운영 배포 변경 없음. [인증 구현/회귀](PHONE_VERIFICATION_FLUTTER_PLAN.md), [WORKLOG](WORKLOG.md).

## 1.3.1(1) Android/iOS 배포 파일 준비 (2026-12-08, ADR-0146)

- 공용 pubspec 1.3.1+1, AppConstants 표시1.3.1, API 호환3 유지. Android direct 실제 versionCode10/표시1, iOS 앱·위젯 1.3.1(1). 1.3.0 바이너리 이후 가입 완료 복구(ADR-0144), 앱 전체 다크모드와 설정 메뉴 간소화(ADR-0145) 포함. 기존 운영 .env(그룹 API/P1·Apple 활성)·서명/계정·DB/API/기존 운영 정책 유지.
- Android [APK](../build/android/releases/1.3.1-10/ShiftMate-1.3.1-10-android.apk) 65,954,710 bytes, SHA-256 `087bf2750a99d8387bad7422db2624f863fe585d9dfc33f1363340b7b406dcc3`, 기존 공개9와 동일 signer SHA, 실제 package/내부10/비-debuggable/3ABI·운영 API/Firebase 및 이전 Naver 리소스·다크 런치 리소스 확인. 해당 디렉터리 `apk-metadata.json`(실제 증빙), `android-apk-policy-candidate.json`(공개 확인 이후 direct 최신 내부10/표시1/해시·크기·서명/호환3 후보). 발급10 재사용 금지.
- iOS [IPA](../build/ios/releases/1.3.1-1/ipa/ShiftMate.ipa) 27,091,796 bytes, SHA-256 `3123b4a88a98f46d759f043358c956262db2e288a17a33bdbd78d2ea2138e75d`; 표준 경로 동일. Archive/dSYM 및 Apple Distribution/App Store profile·앱/위젯·App Groups/production push·운영 설정 검증 완료. `ipa-metadata.json` 실제 증빙, `ios-app-policy-candidate.json` 최소3 유지 참조; Archive/ExportOptions/Packaging log는 기존 Xcode 빌드에 의존. 기존 1.3.0(1) APK9/IPA 보존 및 해시 일치.
- 검증: 전체 Flutter854 pass/기존 skip1, 운영 그룹 API/P1·Apple 플래그 집중103 pass, 변경 Dart68개 정적 분석0/포맷 변경0. 버전 일치 테스트 및 기존 3버튼 전용 로그인 fixture Apple=false 명시(운영 flag 활성에도 독립·별도 4버튼 검증 유지). 공개 APK9/호환3 및 IOS3/Store2/Direct3은 인접 서버 12-07 19:14 KST 실제 배포 기록 확인. 새 APK 공개·전체 검증 이후 direct 최신 메타데이터 갱신, 호환 번호/최소값 추가 인상 없음. iOS 스토어 업로드·실제 기기 설치/공개/서버 변경 미수행.
- 파일 역할/의존성/사용 예: 신규 [1.3.1 출시 기록](releases/1.3.1.md)은 사용자용 릴리스 문구, 실제 배포 파일·검사 및 두 JSON 역할·업로드 이후 인계 절차 정본; 기존 버전 정책/서버 정본 및 실제 산출물에 의존. 롤백: 버전 상수/pubspec·이번 테스트/문서만 원복, 기존 보존본 사용(내부10 새 APK로 재사용 금지). [버전 관리](APP_VERSION_POLICY.md), [서버 전달](APP_VERSION_SERVER_HANDOFF.md), WORKLOG 참조.

## 앱 전체 다크모드 및 기기별 화면 모드 (2026-12-08, ADR-0145)

- **Behavior change(UI):** `APP_DARK_MODE_ENABLED` 기본 true. 최초/미등록/잘못된 저장값에서는 시스템 밝기를 따르며 설정 → 화면 → 다크 모드 설정의 팝업에서 시스템 설정 따르기·라이트·다크 선택. 목록 행에는 메뉴 이름만 표시하고 현재 선택값 보조 문구는 숨긴다. 이전 라이트 고정은 `--dart-define=APP_DARK_MODE_ENABLED=false`로 복원하고 행을 숨긴다. 로컬 SharedPreferences 문자열 `app_appearance_v1`은 계정과 독립되어 로그아웃 및 재실행에도 유지한다. 모드 저장 실패 시 이전 모드 복원 및 오류 안내, 저장 중 중복 선택 방지.
- `main.dart`에서 첫 Flutter frame 전에 저장 모드를 복원해 기존 ProviderScope에 주입하고 `ShiftMateApp`이 OS 밝기/고대비와 선택 모드로 CupertinoApp.theme을 생성한다. 기존 API 업데이트 게이트/AuthWrapper/탭·nested Navigator와 위젯 key를 보존한다. 화면은 `AppTheme.of(context)`의 불변 `AppThemeTokens`를 사용하고 새 UI에서 정적 라이트 색상/스타일 직접 참조 금지. 기존 정적 라이트 상수는 팔레트 및 레거시 회귀 기준에 한정. 공용 간격과 다크 표면은 ADR-0159를 따른다. 에러/성공 등 배경·전경과 고대비 재질에는 의미별 토큰을 적용한다.
- 내/친구/실제 그룹/미리보기 캘린더는 `CalendarDateRole`로 평일/토요일/휴일을 전달하고 shared CalendarMonthView에서 밝기에 맞게 렌더한다. 오늘 캡슐 크기/선택 outline/기간·공개 조건·기존 레이아웃 유지. 다크 인접 월 날짜 opacity 0.7 및 어두운 근무 표시 경계/명도 대비 보정(원본색 유지). `AppTheme.brand_color`는 고정 원본 #0061A4(근무 생성·알람 전달 기본값), 색상 휠/근무 사용자 base_color, color_intensity, 고정 흰색 혼합·API 최종색은 테마와 독립. 사용자 ARGB/농도/공유 권한/DB/API·알람과 위젯 동기화 정책 불변. iOS 위젯은 기존 시스템 colorScheme 유지.
- 파일 역할/의존성/사용 예: [다크모드 계획 및 실제 구현 7절](DARK_MODE_IMPLEMENTATION_PLAN.md#7-구현-결과-2026-12-08-adr-0145)에 신규 app_appearance enum/store/provider, app_theme_tokens, Android values/values-night 런치 색 및 iOS 색 asset, 신규 test/core/theme 및7개 렌더 PNG의 역할·사용 예·검증 명령 기록. 기존 main_tab_page_test.dart·widget_test.dart는 실제 앱 모드/OS 전환·작성 중 일정·선택 날짜/탭/route·API 요청수·계정 전환 보존 및 최초 복원/복구 gate를 검증한다.
- 화면 증거(모의 데이터/실제 위젯 390×844): [월간 다크](../output/dark_mode_preview_2026-12-08/appearance-calendar-dark.png), [상세 다크](../output/dark_mode_preview_2026-12-08/appearance-calendar-detail-dark.png)/[라이트](../output/dark_mode_preview_2026-12-08/appearance-calendar-detail-light.png), [일정 작성 다크](../output/dark_mode_preview_2026-12-08/appearance-event-form-dark.png)/[라이트](../output/dark_mode_preview_2026-12-08/appearance-event-form-light.png), [설정 다크](../output/dark_mode_preview_2026-12-08/appearance-settings-dark.png)/[라이트](../output/dark_mode_preview_2026-12-08/appearance-settings-light.png). 실기기/배포는 별도. 테스트 결과 WORKLOG 참조. 롤백은 false 빌드 gate 또는 이번 UI/테마/네이티브 색 리소스·테스트/문서 diff만 원복한다.
- **Behavior change(UI, 2026-12-14, ADR-0157·0158)** 라이트와 다크 모두 `AppThemeTokens`에서 근무 색상을 캘린더 배경이나 선택일·일정 카드의 색이 합성된 배경과 비교한다. 대비가 2:1 미만이면 근무 배지와 점에 해당 모드의 `outline_color`를 표시하며 선택 버튼과 일정 카드 경계도 그 색으로 보완한다. 배지와 점의 채움색은 근무에 저장한 색과 농도를 사용한다. [결정 기록](DECISIONS.md#adr-0158--근무-표시-테두리-기준을-21로-낮춘다)

## 다른 기기에서 완료된 가입 복구 (2026-12-08, ADR-0144)

- **Behavior change**: 카카오·네이버·Google·Apple 로그인은 모두 `AuthWrapper → ProfileSetupPage`를 사용한다. 가입 완료 요청이 `PROFILE_ALREADY_COMPLETED`로 거절되면 `AuthNotifier`가 기존 `GET /auth/profile`에서 같은 사용자 ID와 `requires_profile_setup: false`를 확인한다.
- 앱은 ‘이미 가입이 완료됐어요’ 안내를 닫은 뒤 서버 프로필을 인증 상태에 반영한다. 기존 `AuthWrapper`가 메인 캘린더를 열며, 제출하지 못한 가입 입력을 프로필 수정 요청으로 재전송하지 않는다. 조회 실패·다른 사용자·미완료 응답은 기존 저장 실패 흐름으로 처리한다.
- 번호 인증과 실제 가입 완료 조건, API·DB 계약은 그대로 적용한다. 코드·테스트·문서의 이번 변경만 원복할 수 있다. 인증/탭 집중 회귀46 pass·전체846 pass/기존 skip1로 확인했다. 12-07 생성한 APK/IPA 이후 추가된 소스 변경으로, 기존 산출물은 재빌드하지 않았다.

## 1.3.0(1) Android/iOS 배포 파일 및 API 호환3 (2026-12-07, ADR-0143)

- 12-08 확인: 아래는 12-07 로컬 빌드 당시 기록이며 인접 서버 12-07 19:14 KST 운영/Stage 배포 기록 기준 iOS/direct 실제 공개·최소3 및 direct 최신9 적용 완료. 1.3.1의 최신 로컬 산출물과 정책은 상단 출시 절을 따른다.

- 사용자 요청으로 공용 pubspec1.3.0+1/AppConstants 표시1.3.0·API 호환3으로 변경했다. Android direct는 표시용1/실제 versionCode9, iOS 앱/위젯은 빌드1이다. Debug override/직접 배포 구형 QA 호환1·기존 운영 env 및 그룹/계정 푸시/기타 기능 값은 유지한다.
- Android 파일 [APK](../build/android/releases/1.3.0-9/ShiftMate-1.3.0-9-android.apk), 65,594,098bytes SHA-256 `728492a7d42f2d76c56844251100c77eabd92d7ec7b6efac995cbf775f2cbb8f`, 실제 내부9 발급(공개 전), 이전 공개8과 동일 서명·manifest·APK 무결성 확인. 신규 APK는 9보다 큰 내부 번호를 사용한다. 해당 폴더 `apk-metadata.json`(실제 증빙), `android-apk-policy-candidate.json`(공개 후 서버 direct 최소3/최신호환3/내부9/표시1+실제 해시/크기/서명) 역할과 사용 예는 출시 기록에 있다.
- iOS 파일 [IPA](../build/ios/releases/1.3.0-1/ipa/ShiftMate.ipa) 27,053,024bytes SHA-256 `c35b80684dfe9f6f042a2a78072b9b685cf19fe1546c0fbfa8de18cf45cd1921`, Archive/dSYM·App Store 배포서명·앱/위젯/운영 설정 검증. 표준 `build/ios/ipa/ShiftMate.ipa`도 동일. 이전 APK8/iOS1.2.0(2) 보존 및 SHA 확인. 새 폴더의 `ipa-metadata.json`(검증 증빙), `ios-app-policy-candidate.json`(출시 확인 이후 최소3 후보) 및 Archive/ExportOptions/Packaging log는 실제 파일과 기존 Xcode에 의존한다. [출시 기록](releases/1.3.0.md) 참조.
- 전체 Flutter844 pass/기존 skip1·변경 Dart4개 분석0건. 새 앱은 기존 최소2/후속 최소3 허용, 기존 호환2는 최소3에서 차단. 기존 서버 정본/12-06 운영 기록 최소2와 최신 APK8은 바꾸지 않았다. Android 공식 APK 공개·전체 GET/해시/서명 확인 및 iOS App Store 실제 제공 후 해당 채널별 최소3 적용. Play Store는 이번 산출물 대상이 아니므로 그대로 둔다. 서버/API/DB·실기기 설치/스토어 업로드/원격 공개/배포 변경 없음.
- 롤백: 이번 버전 상수/pubspec·관련 테스트/문서를 원복하고 기존 보존본을 사용한다. 발급한 내부9는 신규 APK로 재사용하지 않는다. [버전 가이드](APP_VERSION_POLICY.md), [서버 전달값](APP_VERSION_SERVER_HANDOFF.md), [WORKLOG](WORKLOG.md) 참조.

## 그룹 구성원 프로필 사진 및 시간대 편집 숨김 (2026-12-07, ADR-0142)

- **Behavior change(UI):** 실제 그룹 방 목록(`members_preview` 최대4명), 선택일 구성원 카드(공개/비공개 모두), 그룹 정보 멤버 행, 그룹 생성·친구 초대 선택 행의 기존 원형 이니셜 자리에 실제 사용자 프로필 사진을 표시한다. 기존 GroupUserSummary/GroupMember/GroupCalendarMember의 `profile_image_url` 및 FriendModel의 `profileImageUrl`을 공용 `ProfileImage`에 전달한다. 원래 34/44/38/36/38dp 크기·색 배경·테두리·겹침과 이름/역할·잠금/근무 정보는 그대로다. 로딩·빈 URL·오류 시 기존 이니셜을 사용하고 장식성 아바타는 접근성 트리에서 제외한다. 그룹 자체의 사진 필드는 없으므로 그룹 대표 아이콘 및 결정적 미리보기 가상 인물은 변경하지 않는다.
- 이미지 통신: 기존 `ProfileImage`의 같은 origin 관리 이미지 경로 Dio 인증/토큰 갱신·외부 OAuth URL의 토큰 없는 Image.network·실패 fallback·autoDispose/계정 전환 무효화를 그대로 사용한다. 그룹 DTO/서비스/ACL 변경 없음. 그룹 API 가이드 및 인접 서버 groupService의 멤버/목록/캘린더 프로필 응답, 인증 이미지 route/controller를 대조했다.
- **Behavior change(UI/요청):** 그룹 정보 수정의 시간대 라벨·선택 행·보조 설명·공간을 `AppConstants.group_edit_timezone_enabled`(빌드 플래그 `GROUP_EDIT_TIMEZONE_ENABLED`, 기본 false)로 일시 숨긴다. 숨김 상태에서 `GroupEditPage`는 이름만 검증하고 기존 PATCH의 `name`만 전송한다(`timezone` 키 생략, null 문자열/빈 값 전송 없음). 기존 `GroupDetailNotifier` → repository → datasource는 선택적 timezone을 유지하고 서버는 timezone 미전송 시 저장 값을 보존한다. 그룹 생성의 사용자 시간대, 그룹 정보의 시간대 표시, 캘린더의 시간대 변환, P1/그룹 rollout gate 및 권한/저장 오류 정책은 변경하지 않는다. 재노출 예: `--dart-define=GROUP_EDIT_TIMEZONE_ENABLED=true`(그룹 API/P1 활성화는 별도), 기존 `GroupTimezonePicker` 검색/선택/저장 사용.
- 파일 역할/의존성/사용 예: 기존 `group_room_list_view.dart`, `group_calendar_page.dart`, `group_management_page.dart`, `group_create_page.dart`, `group_invite_page.dart`는 기존 원형 안에 `ClipOval(child: ProfileImage(image_url: member.profile_image_url ?? '', fallback: ...))`를 배치한다. `group_edit_page.dart`는 AppConstants 표시 플래그를 입력부와 저장 인자에 같이 적용한다. 신규 `test/features/group/presentation/pages/group_profile_and_edit_test.dart`는 Flutter/Riverpod·모의 repository/FriendService·ProfileImage byte provider와 Dio interceptor에 의존한다. 실제 그룹 5개 화면의 이미지·실패·미등록 fallback/원형 및 권한 문구, 실제 notifier/repository/datasource를 통한 PATCH body와 기존 뉴욕 시간대 보존/재노출 시 서울 선택을 검증한다. 루트에서 `flutter test --no-pub test/features/group/presentation/pages/group_profile_and_edit_test.dart --dart-define=KAKAO_NATIVE_APP_KEY_STAGE=test-stage-key`로 실행한다.
- 범위/롤백: 그룹 사용자 아바타 및 그룹 편집 표시와 관련 검증/문서만 변경. API 계약/DB·route/권한·기존 provider 수명·서버·운영 배포 불변. 시간대 입력은 빌드 플래그로 즉시 재노출할 수 있으며 아바타는 이번 5개 호출부만 원복한다. 검증 결과는 WORKLOG 참조.
- 다인원 그룹 목록 표시 검토(2026-12-07): 서버 목록의 최대4명 응답과 FE `take(4)`를 유지한다. 서버는 OWNER→ADMIN→MEMBER, 가입시각 오름차순, user_id 순을 적용한다. 원형34dp/사진30dp·22dp씩 이동(12dp 겹침), 4명 이상은 최대 폭100dp로 고정된다. 전체 인원 숫자만 증가하며 +N 표시는 없다. [일반](../output/group_avatar_stack_preview_2026-12-07/normal.png)·[소형](../output/group_avatar_stack_preview_2026-12-07/small.png) PNG는 실제 MainTabPage와 그룹 목록·모의 저장소/모의 초상 이미지/번들 폰트를 사용한 2x 검토 산출물이다. 같은 폴더의 `measurements.json`은 인원/사진 수/폭/겹침 측정값이고 `render_test.dart`는 Flutter test/Riverpod/기존 design_update fixture에 의존한다. 사용 예: `flutter test --no-pub --dart-define=GROUP_API_ENABLED=true --dart-define=KAKAO_NATIVE_APP_KEY_STAGE=test-stage-key output/group_avatar_stack_preview_2026-12-07/render_test.dart`. 제품 코드·API/DB/운영 데이터는 변경하지 않았다.

## 개인 일정·친구 설정 레벨 선택 공용 위젯 (2026-12-07, ADR-0141)

- **Behavior change(UI):** 기존 친구 설정의 42dp 높이 세그먼트형 트랙(회색 바탕, 파란 선택 배경, 숫자)을 개인 일정 추가·수정의 공개 범위에도 적용한다. 기존 일정의 연속 CupertinoSlider + 별도 숫자 행을 제거하고 같은 위젯에서 숫자 탭/좌우 드래그로 정수 레벨을 선택한다. 선택 배경은 140ms easeOut으로 움직이며 동작 줄이기에서는 즉시 이동한다. 표시와 터치 위치는 동일한 분할 폭을 사용하고 세로 스크롤 시작은 선택을 변경하지 않는다. 시각 트랙은 기존 42dp, 상하 여유 3dp씩 포함한 조작 영역은 최소48dp이며 큰 글자에서는 높이가 늘어난다. 기존 AppTheme 색상/숫자 스타일을 유지한다.
- 개인 일정은 `min_level: 1, max_level: 5`(생성 기본1), 친구 설정은 `min_level: 0, max_level: 5`를 사용한다. 친구 공개/나만 보기, 나만 보기 시 레벨 숨김·보존, 레거시 일정0 편집 보정, 설명 문장, 저장 전 로컬 편집 및 저장 중 비활성화는 그대로다. 레벨0 친구는 근무표만 볼 수 있으며 공개 여부 판단은 기존 서버의 can_view/private 및 레벨 비교 정책을 따른다. ADR-0055의 데이터 정책은 유지하고 ADR-0050의 연속 슬라이더 UI만 대체한다.
- 파일 역할/의존성/사용 예: `lib/core/widgets/level_selector.dart`의 `LevelSelector`는 Cupertino·AppTheme 및 MediaQuery만 사용하는 제어형 StatelessWidget이다. 예: `LevelSelector(value: _visibility_level, min_level: 1, max_level: 5, semantic_label: '친구 공개 최소 레벨', on_changed: _setVisibilityLevel)`. 호출 화면이 UI state/저장/정책을 소유하며 `on_changed: null`은 탭/드래그/접근성 동작을 모두 비활성화한다. 공용 모듈에서 숫자별 선택/접근성 증감·경계를 제공한다. `PersonalEventFormModal`과 `FriendDetailPage`가 이를 직접 사용하며 feature 간 의존성은 없다.
- 테스트 역할/의존성/실행 예: `test/core/widgets/level_selector_test.dart`는 Flutter WidgetTester·Cupertino·AppTheme·LevelSelector에 의존해 두 범위의 경계/탭/드래그/세로 스크롤/선택 배경/semantics action/비활성/동작 줄이기/작은 화면 및 글자 확대를 검증한다. `flutter test --no-pub test/core/widgets/level_selector_test.dart`로 실행한다. 기존 개인 일정 폼 및 친구 상세 테스트는 같은 모듈 사용·저장값·공개 모드 전환·기존0 보정·수정 흐름을 검증한다. 기존 두 일정 렌더러는 공용 위젯의 실제 선택값을 검사하도록 갱신했으며, 현재 월간 개요의 오늘 상세 진입과 작은 글자 영역/큰 글자에서 동일한 시간 적용 버튼 key를 사용한다. 과거 렌더 PNG는 보존한다.
- 검증/범위: 전체 Flutter838 pass/기존 skip1, 관련55 pass, 실제 일정 흐름 렌더2 pass(17개 폼 조건+7개 공개 범위 조건). 변경 Dart8개 분석 진단0건/포맷 변경0건. UI state 외 provider 수명·route·analytics·서버 API/DTO/DB/env·배포는 변경하지 않는다. 롤백은 이번 공용 파일 및 두 호출부/관련 테스트·렌더러·문서 추가분만 되돌린다.

## 캘린더 오늘 날짜 강조 (2026-12-06, ADR-0134)

- **Behavior change(UI, 최신):** 내·친구·실제 그룹·그룹 미리보기의 공용 `CalendarMonthView`에서 최초 밑줄 및 사용자가 디자인을 거절한 ADR-0133의 진한 원/굵은 제목 폰트를 사용하지 않는다. 기존 날짜 폰트(Cafe24SsurroundAir)와 날짜 의미색을 유지하고 오늘만 16px 숫자와 테두리 없는 가로34×세로26px 캡슐형 옅은 배경으로 강조한다. 평일·토요일은 primary 18%, 일요일 및 각 화면이 이미 공휴일로 판정한 날은 accent red 18%를 앱 기본 배경에 합성한다. 오늘 휴일 숫자는 대비를 확보한 `AppTheme.calendar_today_holiday_color`(#B71C1C), 그 외는 기존 색상. 날짜 숫자와 배경 대비 4.5:1 이상이다.
- **후속 숫자 정렬 수정:** 초기 밑줄은 날짜와 1px 간격+2px 선을 한 Column에 배치해 숫자가 위로 이동했으며, 재디자인 후에도 오늘에만 `TextStyle.height=1.0`과 캡슐 내 세로 padding 2px가 남아 실제 숫자 중심이 같은 행 일반 날짜보다 약 2dp 위였다. 오늘도 일반 날짜처럼 line-height를 상속하고 캡슐 padding은 가로 3px만 사용한다. 숫자 크기·34×26px 배경·근무/선택 레이아웃은 유지하며 임의 위치 이동값을 추가하지 않는다. 실제 번들 폰트 픽셀 잉크 기준 테스트로 1/6/11/28일·글자 배율 1/2/3.2에서 숫자 세로 중심(캡슐/일반 날짜 대비 1dp 이내)을 검증한다.
- 기존 선택일 8% primary tint·2px primary dark 사각 outline, 일반 날짜 14px/글자색, 근무 배지·그룹 점·개인 일정 막대, 셀/행 높이는 유지한다. 오늘 선택과 다른 날짜 선택 모두 오늘 캡슐은 독립적으로 유지한다. `TableCalendar.currentDay`와 선택 셀의 오늘 판단은 동일한 build의 현지 날짜를 사용한다. 오늘 버튼·화면 탐색·상태·조회와 타임존 정책은 불변.
- 파일/사용 예: `calendar_month_view.dart`의 todayBuilder와 selectedBuilder는 같은 날짜 셀을 렌더링, `app_theme.dart`의 휴일 전경 대비 토큰을 사용한다. `test/features/calendar/presentation/widgets/calendar_today_indicator_test.dart`는 Flutter test·intl·공용 표시 위젯·번들 Cafe24 폰트에 의존하고 날짜 의미별 전경/배경·대비·크기, 선택과 독립된 오늘 표시/탭/레이아웃을 검증한다. 사용 예: `flutter test --no-pub test/features/calendar/presentation/widgets/calendar_today_indicator_test.dart --dart-define=KAKAO_NATIVE_APP_KEY_STAGE=test-stage-key`. 기존 페이지 테스트와 `test/helpers/calendar_header_assertions.dart`는 오늘의 캡슐과 숫자 색, 그 외 날짜의 글자색을 검사한다.
- 최신 정렬 반영 미리보기: [월간](../output/calendar_today_alignment_2026-12-06/today_overview.png), [오늘 선택](../output/calendar_today_alignment_2026-12-06/today_selected.png). 정렬 전 [월간](../output/calendar_today_redesign_2026-12-06/today_overview.png)·[오늘 선택](../output/calendar_today_redesign_2026-12-06/today_selected.png)도 비교용으로 보존한다. 기존 실제 MainTabPage 렌더 fixture·Flutter test·번들 폰트·모의 일정만 사용한 390×844(2x) PNG이며 서버/실사용자 데이터/앱 런타임 의존성은 없다. 디자인 검토에 사용한다.
- 범위/롤백: 날짜 선택 시트·OS 위젯·서버/API/DB·라우팅·권한·상태관리·배포 불변. ADR-0005/0012/0016/0105의 오늘 밑줄 및 ADR-0133의 진한 원 표시 기록은 본 정책으로 대체한다. 이번 후속 표시·토큰·테스트/문서/미리보기만 원복하면 앞선 ADR-0133 디자인으로 돌아간다. 결과는 WORKLOG 참조.

## 네이버 로그인 사전검수 재요청 자료 (2026-12-06)

- 사용자 계획: 서비스 유형·메뉴별 기능 설명/화면을 추가하고 네이버 개발자센터의 `휴대전화번호` 조회 권한을 해제한 뒤 재검수한다. ShiftMate는 교대근무/개인 일정 관리 및 친구·그룹 공유용 무료 모바일 앱으로, 독립적인 상품 판매·예약·결제 기능은 없다.
- [ShiftMate 검수용 서비스 소개 PDF](../output/pdf/ShiftMate_Naver_Service_Introduction.pdf): 사전검수 첨부용 5쪽 설명 자료(서비스 개요·메뉴·공개 URL, 캘린더·근무표, 친구·개인 일정 권한, 그룹·알림, 네이버 로그인/가입). 기존 `../design/앱 화면 캡쳐/`의 2026-11-08 실제 캡처 4장과 `artifacts/{design_update_2026-11-10,personal_event_visibility_2026-11-12,calendar_overview_2026-11-22,profile_ui_redesign_2026-11-22}`의 테스트 렌더 7장을 출처 유형/날짜를 구분하여 사용한다. 가입 화면 예시 이름·번호는 가려 표시했다. 사용 예: 네이버 로그인 검수 요청의 서비스 소개 자료로 첨부. 앱·서버 런타임 의존성은 없다.
- 확인: FE `NaverLoginService`/`AuthRepositoryImpl`은 네이버 Access Token만 서버에 전달한다. 인접 BE `c9329f7`의 `src/services/naverService.ts`는 제공된 `mobile`만 정규화하여 선택적으로 저장하고 값 미제공 시 `null`을 허용하며, 이메일은 필수다. 회원가입 프로필의 직접 입력 및 Firebase Phone Auth 번호 인증은 별도 절차로 유지한다. 이번에는 권한 해제 계획과 설명 자료만 준비했으며 개발자센터 설정·운영 데이터·앱/서버 코드·배포는 수정하지 않았다. 기존 동의로 번호가 전달되는 경우 BE 수신/저장 경로 자체가 제거된 것은 아니므로, 권한 해제 후 실제 동의와 로그인/가입을 확인한다.
- [네이버 로그인 공식 검수 가이드](https://developers.naver.com/docs/login/verify/verify.md) 기준으로 권한 해제 후 최신 실제 로그인 버튼→제공정보 동의→가입 완료→캘린더 화면을 별도 캡처하고, 선택된 추가 제공 정보의 실제 활용 화면을 확인해 재검수 자료에 추가한다. PDF의 테스트 렌더는 실제 네이버 동의 화면 또는 당일 실기기 인수 증빙을 대신하지 않는다.

## 전체 푸시 알림 계정 수신 설정 (2026-12-06, FE 구현 완료)

- **Behavior change(활성 빌드):** 설정의 공통 알림 섹션에는 `전체 푸시 알림` 스위치 하나만 제공한다. 가입 완료 인증 사용자만 접근. 유형/기기별 설정·별도 OS 권한 행·신규 native bridge 없음. 최초/정상 재조회는 계정 서버 원본을 사용하며 탭한 값은 서버 응답 대기 없이 즉시 낙관적으로 표시한다. 기존 기기 OS 권한은 SDK로 내부 확인하고 ON인데 미허용일 때만 같은 행에 허용 안내를 표시한다. 인앱 알림·미읽음·출근 알람·공유 권한·Firebase Phone Auth는 유지한다.
- **BE 계약 확인:** 인접 BE develop `c9329f7`의 [서버 가이드](../../shift_calendar_server/_docs/PUSH_NOTIFICATION_GUIDE.md), route/controller/OpenAPI로 `GET/PUT /users/me/push-preferences`(API v1), `push_enabled` 실제 bool, `updated_at` UTC ISO/null, row 미존재 ON을 대조했다. BE source/local 테스트 완료, Stage·운영 migration/API/worker 배포·실기기 검증은 미확인이다. DB gate는 별도 `user_push_preferences`/`push_jobs.preference_revision`으로 OFF enqueue/발송/retry와 OFF→ON 과거 재발송을 차단한다.
- **플래그:** `AppConstants.push_preferences_ui_enabled` / `pushPreferencesEnabledProvider`(`PUSH_PREFERENCES_UI_ENABLED`, 현재 작업 트리 기본 true). `--dart-define=PUSH_PREFERENCES_UI_ENABLED=false`로 비활성화할 수 있다. 이번 작업에서 기존 플래그 기본값은 변경하지 않았으며 BE 선배포/인수 확인은 계속 필요하다. 최초 GET의 미지원/네트워크 오류는 임의 ON/OFF로 표시하지 않는다. PUT 실패는 UI를 되돌리지 않는다. 호환 번호/빌드·서버·운영 설정은 변경하지 않는다.
- **데이터 흐름(ADR-0132 낙관적 적용):** 최초 GET → strict domain `PushPreference`; SettingsPage 1행 → `pushPreferenceControllerProvider.notifier.setEnabled(value)` → 동기적으로 화면/foreground mode 갱신 → 백그라운드 계정별 FIFO PUT → 응답 본문/성공·실패는 UI에 반영하지 않음. 저장 스피너/토글 잠금·실패 원복·저장 결과용 추가 GET 없음. 로그인/프로필 완료/복귀/설정 진입의 정상 GET은 유지하되 쓰기 대기 중 조회 생략, 이전 revision의 GET 응답 폐기. 실패 시 서버와 화면 값이 일시 불일치할 수 있고 다음 정상 GET에서 서버 원본 반영. 계정 교체 시 provider dispose 및 취소, 미전송 queue 폐기; 영속 offline queue 없음. 동일 계정 기존 401 refresh는 유지.
- **파일 역할·의존성·사용 예:**
  - `lib/core/push/push_preferences.dart`: GET 응답 bool/UTC timestamp 검증 및 immutable phase/mode/state(낙관적 값 포함). `PushPreference.fromResponse(response.data)` → ready 상태.
  - `lib/core/push/push_preference_remote_datasource.dart`: `dioProvider`/`AccountRequestScope` 의존. `getPreference(scope)` strict 파싱, `setPreference(scope, false)`는 응답 본문 미파싱 및 HTTP 전송 실패 분류.
  - `lib/core/push/push_preference_controller.dart`: Riverpod StateNotifier, 위 datasource/계정 scope 의존; `refresh()`/`setEnabled(false)`로 즉시 상태 갱신, 백그라운드 FIFO 쓰기/GET revision 보호, dispose 시 취소. `push_providers.dart`가 완료 인증 계정으로 controller 수명을 제한한다.
  - `lib/core/network/account_request_scope.dart`: 설치와 계정 세션 구분용 Dio CancelToken+`user_id` 일치 검사. `scope.options`, `scope.cancel_token`을 해당 API에 전달한다. `ApiClient`는 opt-in scope 요청의 dispatch/refresh/retry에서 저장 JWT의 사용자 일치를 확인하며, 새 계정으로 전송/갱신·토큰 삭제하지 않는다(서버 JWT 서명 검증 대체 아님).
  - `PushCoordinator`/`DeviceRemoteDataSource`/AuthWrapper: OS 실측/permission 최초 요청·기기 등록 single-flight 및 계정 cancel, resume의 권한 변화는 5분 debounce 우회. 설치 단위 `push_permission_requested`는 OS 최초 요청 이력만 기록한다. OFF는 local foreground banner 억제, 미읽음/탭 유지. `push_permission_enabled`/token 값에 계정 선호를 복사하지 않는다.
  - `test/core/push/push_preferences_test.dart`: mock Dio/secure storage를 통한 응답/실패/동시성/계정 refresh 인수. `test/core/push/push_lifecycle_test.dart`: 모의 FCM/local notifications/기기 sync/로그아웃의 인수 테스트. `flutter test --no-pub test/core/push`로 실행한다. 기존 settings 및 navigation 테스트는 단일 행/320dp·text2/실제 AuthWrapper lifecycle 회귀를 포함한다.
  - [서버 계획 및 계약](PUSH_NOTIFICATION_SETTINGS_BACKEND_IMPLEMENTATION_PLAN.md), [FE 구현 계획/인수](PUSH_NOTIFICATION_SETTINGS_FRONTEND_IMPLEMENTATION_PLAN.md), [푸시 가이드](PUSH_NOTIFICATION_GUIDE.md), ADR-0131/0132, README의 QA 실행 예를 정본으로 사용한다.
- **범위/롤백:** 이전 FE UI 대비 새 계정 토글만 추가, 서버 DB/운영/네이티브/출시 산출물 변경 없음. UI 플래그 OFF 및 이번 FE 코드/테스트만 원복 가능. 저장된 OFF는 서버에서 유지하고 구버전 worker 롤백 시 발송을 중지한다. 서버가 이미 FCM/APNs에 제출한 메시지는 회수 불가. 자동/실기기 검증 결과는 최신 WORKLOG 참조.

## Android 1.2.0(8) Direct Release 산출물 및 공개 정책 (2026-12-06)

- 표시용 빌드 번호 분리 구현 포함 실제 APK `build/android/releases/1.2.0-8/ShiftMate-1.2.0-8-android.apk` 생성. 표시1.2.0(8)/내부 versionCode8/API 호환2, SHA-256 `0507793ce44045a5b54e679cd97d5e8eb7e9596f2e6c1260c26dcb538a3bd554`, 기존 공개7과 동일 signer·manifest·APK 무결성 확인.
- **내부 번호8 발급·공개 완료**. 다음 신규 APK에는 8보다 큰 번호를 사용한다. 같은 디렉터리 `apk-metadata.json`(산출물 증빙)과 `android-apk-policy-candidate.json`(당시 서버 후보값)은 실제 APK에 의존한다. [출시 기록](releases/1.2.0.md#android-빌드-8-2026-12-06).
- 인접 서버 develop `4a1de67`(표시 번호 계약), `c896042`(최신8 정책), `52c7452`(배포 기록)에서 확인: 20:45 KST Stage/운영 최신8·표시8·최소/최신호환2, 공개 전체 GET 및 SHA/서명/크기 일치. iOS/Play v1 최소2 유지. 현재 작업에서는 이 기록만 대조하며 신규 운영/기기 변경 없음. [서버 배포 기록](../../shift_calendar_server/_docs/APP_VERSION_POLICY.md).

## Android 내부 versionCode와 표시용 빌드 번호 관리 (2026-12-06)

- 최신 버전 출시 시 표시 버전(`versionName`), 버전별 표시용 빌드 번호, Android 내부 `versionCode`, API 호환 번호의 역할을 구분한다. 표시용 빌드는 다른 표시 버전으로 변경할 때 1부터 시작할 수 있지만 실제 `versionCode`는 이전 출시 번호보다 반드시 증가해야 한다.
- 공개 Android 1.2.0(7)/실제 versionCode7 및 1.2.0(8)/실제 versionCode8 이후 1.3.0(1)/실제 versionCode9는 12-07 공개·정책 배포 완료(인접 서버 운영 기록). 1.3.1(1)/실제 versionCode10은 12-08 로컬 발급(공개 전)이다. 신규 발급 전 전체 배포 이력을 확인하며 기존 schema 2 `latest_build_number`와 APK URL의 번호는 내부 versionCode로 계속 관리한다. iOS 및 최소 API 호환 번호는 독립이다.
- [Android versionCode 관리 가이드](APP_VERSION_POLICY.md#android-versioncode-관리) 및 [ADR-0130](DECISIONS.md#adr-0130-android-versioncode와-표시용-빌드-번호를-분리한다)를 신규 빌드/출시 및 서버 정책 변경 전에 확인한다. FE·BE 코드는 구현되었다. 새 Android direct 빌드에는 `--build-number=<내부 versionCode>`와 `--dart-define=ANDROID_RELEASE_BUILD_NUMBER=<표시 번호>`를 별도로 지정한다. 서버 선택 필드 `latest_release_build_number`는 동일한 표시 번호를 제공하고 생략/null 시 기존 번호로 표시한다.

## Android 1.2.0(6) 호환1 / (7) 호환2 강제 업데이트 QA (2026-12-06)

- 사용자 확정 iOS 공개 버전 1.2.0(2), 내장 API 호환2. 로컬 동일 배포 IPA Info.plist/version2·기록 SHA 일치 및 운영 iOS min2 HTTP200 확인. iOS 새 빌드/배포는 하지 않는다.
- Android 구버전 시험 APK `build/android/releases/1.2.0-6/ShiftMate-1.2.0-6-android.apk`는 Direct Release 빌드6/호환1, SHA-256 `d9e7c53d1345fc6c10c69ba778a74f4e7a7661f0d9dbc2f8d089bc69d21a01bf`, 동일 QA signer 및 실제 API34 런타임 `app_update_compatibility_version: 1` 확인. 최초의 호환2 빌드6 파일은 `build/android/releases/1.2.0-6-compat2/`에 원본 보존(현재 QA 대상 아님).
- 기존 공개 빌드7은 동일 signer, Release/호환2, SHA-256 `0b20c41b918aca465d170631069278563647a278201224fb7f1d0d84d48e0f34`. 공개 전체 GET과 원본 일치하므로 재빌드/덮어쓰기하지 않는다.
- 재현은 [ADR-0129](DECISIONS.md#adr-0129-android-직접-배포-구버전-qa의-호환1을-명시적으로-빌드한다)의 `ANDROID_DIRECT_QA_BUILD6_COMPATIBILITY_V1=true` 플래그를 **빌드6 명령에만** 사용. AppConstants의 플랫폼/모드 분기에서 Android Direct Release만 1, 기본2/Debug 기존 override. AppUpdateController는 확정 호환 번호를 상태에 일관되게 전달하고 최초 조회 진단에서 기록한다.
- [서버 QA 전달](ANDROID_APK_UPDATE_SERVER_REQUEST.md#10-빌드6-호환1과-빌드7-호환2-강제-업데이트-qa): `build/android/releases/1.2.0-7/android-apk-qa-policy-min2.json`은 실제 공개7 메타데이터/최소2의 별도 정책 후보. 기존 최소1 QA JSON은 보존. 조회 시 운영 APK 채널 NONE/min0이므로 강제 테스트에는 direct 채널 최소2 적용이 필요하다. 서버 정책은 이 FE 작업에서 변경하지 않는다.

## 기존 Android Release 빌드6 호환2 보존 (이전 비교 테스트, 2026-12-06)

- 이전 사용자 요청의 Direct Release 1.2.0+6/호환2 QA APK는 현재 호환1로 교체하기 전에 원본 보존했다. `build/android/releases/1.2.0-6-compat2/ShiftMate-1.2.0-6-android.apk` (65,577,782 bytes, SHA-256 `3bdad3806badaaee18a67ab78c24c86d9d7e7f985a8e8e427c30568d97b092ce`), `apk-metadata.json`은 파일 증빙이다. [출시 기록](releases/1.2.0.md#이전-android-빌드-6-호환2-보존-2026-12-06-선택-업데이트-비교용).
- Release6→7 선택 업데이트 비교용이며 양 빌드의 호환 번호2는 동일하다. 운영 direct NONE/최소0 확인; 실제 최신7 정책이 제공되면 설정에서 확인하며 강제 QA는 기존 Debug6/호환0을 이용한다. 공개 업로드/실기기 설치나 운영 정책 변경 없음.

## Android APK 업데이트 실기기 QA 빌드7 (2026-12-06)

- 사용자 요청으로 실제 Direct Release 1.2.0+7/호환2를 생성했다. 설치된 Galaxy A31의 Debug6 SHA와 로컬 원본 일치 및 신규7 동일 서명/패키지/versionCode7/CRC를 확인했다.
- APK `build/android/releases/1.2.0-7/ShiftMate-1.2.0-7-android.apk` (65,577,782 bytes, SHA-256 `0b20c41b918aca465d170631069278563647a278201224fb7f1d0d84d48e0f34`). 같은 디렉터리 `android-apk-qa-policy.json`은 실제 파일 메타데이터 및 서버 최소1·최신호환2를 전달하는 JSON(Express 설정에 적용할 값). [빌드7 출시 기록](releases/1.2.0.md#android-빌드-7-2026-12-06-사용자-요청-실기기-qa-대상), [서버 전달값](ANDROID_APK_UPDATE_SERVER_REQUEST.md#9-실제-빌드7-qa-전달값-2026-12-06).
- 현재 기기의 Debug6/호환0 실행 및 강제 업데이트 화면 표시를 확인했다. 로컬 실응답은 schema2/APK/min1/대상3. 서버의 지정 URL은 HEAD404였으며 공개 후 메타데이터를 반영해야 한다. 기기/운영 정책/파일에 추가 변경 없음.

## Android 로컬 v0 업데이트 테스트 실행 구성 (2026-12-06)

- Android는 `ShiftMate (Android direct debug local update test v0)`로 완전히 종료 후 다시 실행한다. `--flavor direct --dart-define=USE_LOCAL_API=true --dart-define=DEBUG_API_COMPATIBILITY_VERSION=0`을 전달하고, 환경변수 `ORG_GRADLE_PROJECT_SHIFTMATE_DEBUG_BUILD_NUMBER=6`으로 Debug versionCode를 지정한다. `flutter run`은 `--build-number`를 지원하지 않는다. iOS 기존 실행은 이름에 iOS만 붙여 유지한다. 일반 Android local/debug도 direct flavor를, Store 테스트는 store flavor를 명시한다.
- 실기기에서 확인한 원인: flavor 누락 실행은 현재 direct/store debug APK를 모두 생성하더라도 과거 no-flavor `app-debug.apk`(1.0.0+6)를 설치했다. 기존 APK와 Galaxy A31 설치 APK의 SHA-256 `374c2a19202aaccf50a7407f6890e5df87eb8b554dd40cac5d5ab338d54f4284` 일치 및 설치 권한 미포함 확인. 이전 산출물은 build/android/qa/legacy-no-flavor/에 보존하고 일반 출력 경로에서 이동했다.
- Galaxy A31 설치 versionCode6와 동일 서명의 새 Debug 빌드6으로 덮어쓰기 가능하도록 실행 설정에 번호를 명시했다. API 호환0과 Android build-number6은 독립적이다. 이후 실제 자체 업데이트 대상은 6보다 높은 versionCode의 검증된 APK여야 하며 기존 빌드4/시험5는 다운그레이드 대상이 아니다.
- 현재 LAN Mac en0 `172.30.1.100`, Galaxy Wi-Fi `172.30.1.51` 확인. 기존 172.30.1.93 조회는 timeout, .100 공개 정책 GET200. `ApiConstants.base_url_local`을 현재 .100으로 갱신하고 필요 시 Debug용 `--dart-define=LOCAL_API_BASE_URL=http://<Mac-IP>:3000/api/v1` override 가능하게 했다.
- 서버 구현 커밋 `08ace92`를 확인했고 로컬 (ANDROID, 일반) schema1/min2/Play URL, (ANDROID, update_channel=APK) schema2/NONE/min0 직접 조회했다. 현재 direct 정상 앱은 강제 차단되지 않는다. 실제 강제 업데이트 테스트는 [서버 요청서](ANDROID_APK_UPDATE_SERVER_REQUEST.md)의 v2 APK 정책(최소1 이상, 실제 6 초과 빌드의 공개 URL·메타데이터) 적용 이후 진행한다. 운영 배포 상태는 추정하지 않는다.

## Android 인앱 APK 업데이트 (2026-12-06, FE 구현·인수)

- 목표: 빌드4(호환2 유지 제안)를 먼저 수동 설치하고 이후 Android 직접 배포 빌드에서는 정책 조회 → 앱 내 APK 다운로드/검증 → Android 사용자 승인 설치 → 재실행 후 정책 확인을 제공한다. iOS/Play 기존 동작 및 API 호환 번호 비교 기준은 유지한다. 빌드 번호만 증가한 경우에는 필수 차단 대신 직접 배포용 설정의 수동 업데이트 확인을 제안한다.
- **현재 확인된 사실**: 기존 FE는 schema 1과 Android Play URL만 허용한다. 서버 로컬 소스 정본은 `src/config/appVersionPolicy.ts`(IOS/ANDROID 최소2)이며 APP_UPDATE_* env는 더 이상 사용하지 않는다. 12-06 조회 기록의 운영 최소값도 양 플랫폼 2다. Nginx의 기존 버전별 HTTPS 다운로드 경로를 재사용한다.
- **채택한 FE 설계**: `platform=ANDROID&update_channel=APK` 요청에만 schema 2(APK 또는 NONE)를 반환하는 호환 확장, v1 요청의 기존 DTO/URL/최소값 유지. APK 전체 해시/크기·패키지명·실제 서명/빌드 검증, Android 사용자 승인 및 직접 배포/Store 변형 분리. 초기 신규 채널 NONE/최소0, 새 APK 검증·수동 전환 후 활성화, 긴급 해제도 정상 v2 응답을 유지한다. DB/인증 변경 없음.
- 신규 문서 역할·의존성·사용 예:
  - [ANDROID_APK_UPDATE_FRONTEND_IMPLEMENTATION_PLAN.md](ANDROID_APK_UPDATE_FRONTEND_IMPLEMENTATION_PLAN.md): 기존 app_update feature·Android 빌드/설정 UI 및 서버 계약에 의존하는 FE 구현 명세. 빌드4 작업 범위/상태 흐름·권한/검증·회귀/실기기 인수·롤백 체크리스트로 사용한다.
  - [ANDROID_APK_UPDATE_SERVER_REQUEST.md](ANDROID_APK_UPDATE_SERVER_REQUEST.md): Express의 기존 version-policy route/config 및 Nginx 배포 경로에 의존하는 서버 요청 정본. 서버 담당자에게 API DTO/검증·릴리스 운영·테스트 및 회신 양식을 전달할 때 사용한다.
- [ADR-0128](DECISIONS.md#adr-0128-android-직접-배포-apk-업데이트-채널을-분리한다) 채택. Android Gradle distribution flavor `direct`와 `store`만 추가했으며 applicationId·iOS 공용 pubspec·API 호환 번호 2는 유지한다. Android CLI는 `--flavor direct|store`를 명시하고 iOS CLI는 그대로 사용한다. Native installer/권한/apksig는 direct 소스 세트에만 있다. 서버 코드/운영 정책·파일·DB, 사용자 실기기는 이 FE 작업에서 변경하지 않는다.
- 새 파일의 역할·의존성·사용 예(실제 경로 및 빌드/QA): [FE 구현 계획의 구현 결과 절](ANDROID_APK_UPDATE_FRONTEND_IMPLEMENTATION_PLAN.md#10-실제-fe-구현과-빌드-명령). 서버 v2 미배포 시 legacy fallback은 계속 허용하지만 direct의 APK 다운로드는 제공되지 않는다.

## Android 카카오 OAuth 복귀 Activity 수정 (2026-12-03)

- 실제 Android 장애는 `ClassNotFoundException: com.kakao.sdk.flutter.AuthCodeHandlerActivity`이다. 잠금 의존성의 Kakao Flutter SDK 1.10.0은 `com.kakao.sdk.flutter.AuthCodeCustomTabsActivity`와 singleTask를 제공한다. `android/app/src/main/AndroidManifest.xml`의 OAuth intent-filter를 이 클래스에 연결하고 키/호스트 및 기존 iOS·서버 토큰 교환은 유지한다. [공식 v1→v2 변경 표](https://developers.kakao.com/docs/en/flutter/migration-v2)와 설치 SDK를 함께 확인한다.
- `test/features/auth/data/services/kakao_android_manifest_test.dart`는 Flutter test·Dart IO·pub package config에 의존하며 manifest의 oauth/scheme/category와 SDK 1.x의 실제 클래스 등록/소스를 대조한다. 저장소 루트에서 `flutter test --no-pub test/features/auth/data/services/kakao_android_manifest_test.dart`로 실행한다. SDK 메이저 변경 시 해당 버전의 callback 구현에 맞춰 다시 검토한다.
- Android 수정 빌드는 `1.2.0+3` (CLI build-number 3)이며 iOS 공용 pubspec·API 호환 번호·기존 서명은 변경하지 않는다. 이전 빌드2는 복귀 오류가 있으므로 Android 추가 배포에는 빌드3을 사용한다. [빌드3 검증 기록](releases/1.2.0.md#android-빌드-3-2026-12-03).

## Android 최초 APK 지원 범위 (2026-12-03, ADR-0127)

- **Behavior change**: Android에서는 출근 알람 권한·예약 목록과 근무 타입의 출근 알람 편집/테스트를 숨긴다. 기존 근무 패턴·캘린더·인앱 알림·FCM·Firebase Phone Auth 경로를 유지한다. iOS는 기존 WidgetKit 및 iOS 26+ AlarmKit 조건을 그대로 적용한다.
- `lib/core/platform/platform_capabilities.dart`의 `PlatformCapabilities.home_screen_widgets`와 `PlatformCapabilities.system_alarms`가 출시 플랫폼을 결정한다. Flutter foundation의 `defaultTargetPlatform` 및 `kIsWeb`에 의존하고, 각각 WidgetSyncCoordinator와 IosShiftAlarmPlatform, 설정 UI 및 ShiftTypeFormModal에서 사용한다. 향후 Android 네이티브 구현을 추가할 때 지원 여부와 실제 OS/권한 검사는 분리한다.
- Android는 `alarm_changes`를 빈 맵으로 저장해 기존 계정의 알람 설정을 단순 근무 편집으로 덮어쓰지 않는다. 기존 근무 시간·색상·코드·이름 CRUD 계약은 유지한다. 시스템 예약은 기기별이며 iOS 위젯·예약 데이터에 Android가 직접 접근하지 않는다.
- Android: applicationId `com.hspark.shiftmate`, minSdk 24, main manifest의 INTERNET·POST_NOTIFICATIONS와 FCM channel `shiftmate_high`를 사용한다. Release는 Production API/Firebase 정의를 사용한다. 현 Gradle Release의 Debug 서명은 설치용 QA이며 공개 배포 서명과 구분한다. FCM 서버/클라이언트의 Android 지원 코드를 확인했으며 실제 로그인·토큰·전달은 별도 인수한다.
- Android QA APK는 사용자 직접 적용한 www 운영 Nginx의 `https://www.shiftmate.co.kr/download/ShiftMate-X.Y.Z-N-android.apk` 버전별 제한 경로를 통해 제공한다. 실제 파일·원본 해시·공개 HEAD·기존 health를 [출시 기록](releases/1.2.0.md)에 대조했다. 정식 Android 서명 및 OAuth 실제 로그인은 아직 인수 전이다.

## iOS 배포용 1.2.0 (2) (2026-12-01)

- 현재 작업 트리의 문의 게시판 변경과 문의 작성 시 기본으로 켜지는 **공개** 스위치를 포함해 iOS App Store용 IPA를 만들었다. 앱과 위젯은 `1.2.0 (2)`, 설정의 표시 버전은 `v1.2.0`, API 호환 번호는 2다.
- `build/ios/ipa/ShiftMate.ipa`는 업로드용 서명 패키지이고 `build/ios/archive/Runner.xcarchive`는 앱·위젯과 디버그 심볼을 포함한다. `1.2.0 (1)`과 `1.1.2 (1)`의 산출물은 각각 `build/ios/releases/1.2.0-1/`과 `build/ios/releases/1.1.2-1/`에 보존했다.
- [1.2.0 출시 기록](releases/1.2.0.md)에는 기존 Flutter·Xcode와 운영 설정 및 Apple 서명을 사용한 빌드 명령, 네이버 SDK 심볼 보완, SHA-256과 롤백 절차가 있다. Xcode나 Transporter에 넘길 파일을 대조할 때 사용한다.

## 게시판 이용 규칙과 신고·차단 메뉴 (2026-12-01, ADR-0125)

- 문의 게시판의 **이용 규칙 보기** 링크로 서버가 제공한 HTTPS 페이지를 연다. 공개 게시판과 내 문의의 상단에 제공하며, 짧은 화면에서는 상단 문서 아이콘으로 연다. 2026-12-06 서버 기본 주소를 `https://www.shiftmate.co.kr/support-board-terms`로 변경했다(로컬 BE 소스; 운영 적용 전). 기존 `builtin-v1` 규칙 내용과 동의 기록을 유지한다. [배포용 HTML](app_store_web/support-board-terms.html)은 서버 내장 본문에 기존 지원/개인정보 HTML 스타일을 적용한 독립 정적 파일이며 www Nginx exact location으로 제공한다. [웹 배포 순서·롤백](app_store_web/DEPLOY_GUIDE.md#2026-12-06-문의-게시판-이용-규칙-신규-정적-페이지-배포-준비). 먼저 HTML을 공개한 뒤 서버를 배포하며, 기존 앱은 재빌드하지 않아도 서버가 내려준 URL로 이동한다.
- 앱의 신고·작성자 숨기기·설정의 차단 관리 메뉴는 `SUPPORT_BOARD_MODERATION_ENABLED`를 따르며 기본 빌드에서 숨긴다. 본인 문의 삭제와 운영자의 게시판 관리는 각각 기존 권한으로 접근한다. [신고·차단 후속 개발](SUPPORT_BOARD_FRONTEND_IMPLEMENTATION_PLAN.md#신고와-차단-후속-개발)

## 문의 게시판 재설계 (2026-11-30, ADR-0124)

- 설정 → 문의 게시판의 **공개 게시판**과 **내 문의**는 상단 탭을 눌러 전환한다. 흰색 헤더에 제목·탭·공개 유형 필터를 고정한다. 연회색 스크롤 영역 안에 문의를 흰색 목록으로 묶고 행은 내부 구분선으로 나눈다. 탭이나 유형을 바꾸면 해당 목록의 처음을 표시한다. 내 문의는 처리 상태와 공개 범위를 목록에서 확인한다. 작성 가능 모드에서 **문의 작성**은 하단에 표시한다.
- 문의 작성은 본문 바로 아래 오른쪽에 **공개** 스위치를 한 줄로 표시한다. 기본으로 켜져 있으며, 끄면 비공개로 접수한다. 공개로 접수하면 상세에서 검토 상태를 확인할 수 있다. 상세에서는 문의 본문과 개발자 답변을 구분하고 본인 문의의 삭제는 상단 **문의 옵션**에 표시한다. 작성 폼에서 키보드를 열면 제출 버튼에 스크롤로 접근할 수 있다. [화면과 사용 흐름](SUPPORT_BOARD_FRONTEND_IMPLEMENTATION_PLAN.md#화면과-사용-흐름)

## 고객 지원 게시판 운영 (2026-11-30, ADR-0123)

- 설정 → 문의 게시판에서 기존 인증 Dio로 현재 계정의 게시판 관리 권한을 확인한다. 권한이 있으면 기존 공개 게시판·내 문의·문의 작성과 함께 ‘게시판 관리’를 제공한다. 관리자 계정도 평소 로그인 흐름과 앱 권한을 사용한다.
- 관리 화면은 처리 대기·전체 목록을 서버 커서로 읽는다. 문의 상세에 유형·공개 상태·처리 상태·접수 및 공개 시각·문의 ID를 표시하고, 대화 이력 앞에서 승인·공식 답변을 처리한다. 공식 답변은 기본 작성자 전용이고 공개된 글에서 공개 답변을 선택할 수 있다. 읽기 전용에서는 관리 조회를 제공하며, 운영 권한이 회수되면 본문과 초안을 닫는다. 검토 상태 변경·숨김·종료·신고 처리는 운영 CLI를 사용한다. [화면·통신 계약](SUPPORT_BOARD_FRONTEND_IMPLEMENTATION_PLAN.md#앱에서-게시판-운영)

## 앱 내 익명 고객 지원 게시판 (2026-11-30, ADR-0122)

- **Behavior change**로 설정에서 앱 내 게시판과 기존 웹 지원을 별도 행으로 제공한다. 2026-12-06부터 앱 내 게시판의 메뉴·화면 제목은 **문의 게시판**, 외부 링크의 표시 명칭은 **고객지원**으로 통일한다. 설정 → 지원의 문의 게시판은 기존 `/support-board` route를 열며, 바로 아래 고객지원과 문의·추가 설명 작성 상단 및 상세 조회 실패 시 고객지원 링크는 기존 `https://www.shiftmate.co.kr/support`를 외부 브라우저로 연다. 링크 열기 실패 안내에도 고객지원을 사용한다. 연결 동작·권한·API는 변경하지 않는다. 공개를 요청한 글은 운영자 승인 뒤 로그인 사용자에게 익명으로 표시한다. 작성자와 개발자는 내 문의에서 비공개 답변과 추가 설명을 주고받을 수 있다. [ADR-0122](DECISIONS.md#adr-0122-고객-지원-게시판은-기본-비공개와-검토-후-공개를-제공한다)
- `SettingsPage`는 로그인·프로필 완료 계정의 ID로 루트에 `SupportBoardPage`를 열며, 공개 게시판과 내 문의로 이어진다. 계정이 바뀌면 열린 게시판 route 및 양식이 닫히고 인증 Dio의 게시판 요청을 취소한다. Riverpod은 조회 범위와 글 ID에 따라 커서를 관리한다. [Flutter 파일 역할과 인수](SUPPORT_BOARD_FRONTEND_IMPLEMENTATION_PLAN.md)
- 앱은 서버의 기능 모드와 약관 버전, 노출·작성 권한을 사용한다. `OFF`·구 서버에서는 설정의 웹 지원을, `READ_ONLY`에서는 읽기와 내 문의 철회를 제공한다. 같은 내용 재시도에는 같은 요청 키를 사용한다. [구현된 서버 계약](../../shift_calendar_server/_docs/SUPPORT_BOARD_SERVER_GUIDE.md)
- ‘기타’는 공개 게시판 필터와 작성에서 `OTHER`로 요청한다. [서버 구현 요청서](SUPPORT_BOARD_OTHER_CATEGORY_SERVER_REQUEST.md)는 기존 Express 라우터·OpenAPI·PostgreSQL의 유형 제약에 의존한다. 목록·작성 API와 DB의 네 번째 유형을 구현하고 Stage에서 앱을 인수할 때 사용한다.
- [백엔드·DB 계획](SUPPORT_BOARD_BACKEND_IMPLEMENTATION_PLAN.md)은 인접 서버의 Express·Sequelize·PostgreSQL, JWT 및 탈퇴 처리에 맞춘 API·증분 SQL·공개 검토·운영 계획이다. 서버 티켓, OpenAPI 인계와 Stage 배포를 준비할 때 사용한다.
- 게시판 데이터는 기존 PostgreSQL에 저장한다. 탈퇴 완료 시 작성자 FK를 `NULL`로 비우고 공개 글의 `익명` 표시와 기존 비공개 범위를 유지하는 설계다. 중복 요청은 DB 고유 제약으로 처리한다. 기존 계정 탈퇴 정책과 게시글 보존 설계의 스토어 적용 여부는 게시판 출시 전에 확인한다. [DB와 트랜잭션](SUPPORT_BOARD_BACKEND_IMPLEMENTATION_PLAN.md#db와-트랜잭션)
- 계정별 시간당 쓰기 한도는 새 문의 10건과 작성자 추가 설명 100건을 PostgreSQL에서 독립적으로 집계한다. 성공한 작성 요청을 같은 키로 다시 보내면 기존 결과를 재사용한다. [API 계약](SUPPORT_BOARD_BACKEND_IMPLEMENTATION_PLAN.md#api-인계-계약-초안)

## iOS 시스템 출근 알람 화면 (2026-11-30, ADR-0120·0121)

- Flutter는 본인 근무표의 근무명·출근 시각·타입 색상과 전체 회차를 계산한다. Swift는 iOS 26 이상에서 시스템 기본음과 Snooze가 없는 일회성 알람을 등록한다. 첫 알람 포함 최대 5회와 30일 시각 범위를 적용한다.
- `ios/Runner/ShiftAlarmIntents.swift`의 보조 Intent와 시스템 중지 기록은 AppIntents·AlarmKit으로 실행된다. 직접 취소 Intent는 현재 예약 ID·등록 세대를 확인하고 같은 근무의 남은 회차를 취소한다. `ios/Runner/ShiftAlarmStore.swift`는 Foundation과 Runner Application Support의 `ShiftAlarm/actions.json`을 사용한다. Intent와 Flutter 브리지가 같은 파일에서 예약 매핑과 취소 결과를 읽는다.
- **Behavior change**로 Debug·Profile·Release의 시스템 보조 버튼이 Swift 백그라운드 취소를 호출한다. 설정에서 사용자가 직접 연 ‘예약된 알람’ 모달은 근무별 예약·취소 상태와 재예약을 제공한다. 근무 타입 폼의 테스트 알람은 제목을 비워서 예약하고 15초·45초 후에 울리며 별도 예약 ID를 사용한다. `SHIFT_ALARM_SECONDARY_ACTION=off`는 보조 버튼을 숨기는 롤백 빌드에 사용한다. [시스템 알람 화면 계획과 인수](SHIFT_ALARM_SYSTEM_UI_IMPLEMENTATION_PLAN.md)

## 설정 행 높이와 한 줄 위젯 (2026-11-24, ADR-0119)

- `SettingsPage`의 공통 설정 행은 기본 글자 크기에서 56 논리px다. 세로 여백을 글자 쪽에 적용해 `출근 알람 권한`의 토글 터치 영역 44 논리px를 행 안에 배치한다. 글자가 여러 줄인 행은 내용에 맞게 커진다.
- WidgetKit 한 줄 위젯은 `ShiftWidgetDayContent.inline_label`로 오늘의 `일정 N개 · 코드`와 내일의 `내일 · 일정 N개 · 코드`를 구성한다. 일정이 0개이거나 미확인이면 건수를 생략하고, 근무가 없으면 `근무 미등록`을 표시한다. VoiceOver는 근무 시간과 실제 일정 건수를 읽는다. [위젯 가이드](IOS_WIDGET_GUIDE.md)

## iOS 배포용 1.1.1 (2) (2026-11-24)

- 로컬 App Store IPA의 앱·위젯 버전은 `1.1.1 (2)`이며, 설정의 표시 버전은 `v1.1.1`이다. API 호환 번호는 2다. 설정 행 높이와 한 줄 위젯 변경을 포함한다.
- [1.1.1 출시 기록](releases/1.1.1.md)은 Flutter·Xcode와 Apple 배포 서명을 사용한 빌드의 재현 명령, 검증 결과, 해시 및 롤백 자료를 정리한다. 로컬 IPA를 Transporter에 전달하기 전에 대상 버전과 해시를 대조할 때 사용한다.
- 1.1.1 (2)는 `build/ios/releases/1.1.1-2/`, 직전 1.1.1 (1)은 `build/ios/releases/1.1.1-1/`, 이전 1.1.0 (10)은 `build/ios/releases/1.1.0-10/`에 보존했다.

## 출근 알람 포함 배포용 1.1.0(10) (2026-11-24)

- 오늘 카드와 출근 알람 설정·예약 목록을 포함한 App Store 배포 파일을 만들었다. 당시 버전은 `1.1.0+10`, API 호환 번호는 2다.
- 빌드 9와 10의 IPA 및 Archive는 각각 `build/ios/releases/1.1.0-9/`, `build/ios/releases/1.1.0-10/`에 보존했다. 재현 명령, 해시, 검증과 롤백은 [1.1.0 출시 기록](releases/1.1.0.md)을 따른다.

## 출근 알람 권한과 편집 (2026-11-24, ADR-0116)

- `ShiftMateApp`의 첫 활성 프레임 → `ShiftAlarmCoordinator.requestInitialAuthorization` → 기존 Swift AlarmKit 채널로 권한을 조회한다. 앱 업데이트 확인과 로그인 전에도 iOS 26 이상의 미결정 권한을 요청한다. 설정의 ‘출근 알람 권한’ 항목은 라벨과 현재 권한을 반영하는 토글을 표시한다. 토글을 누르면 iOS의 앱 설정을 열고, 복귀하면 권한과 예약을 다시 확인한다.
- 설정 → 근무 관리 → ‘예약된 알람’에서 `showUpcomingShiftAlarms(context)`를 호출한다. `shift_alarm/presentation/upcoming_shift_alarms_sheet.dart`는 Cupertino, 공용 `PickerSheetFrame`과 `ShiftAlarmCoordinator.readUpcomingAlarms`에 의존하는 조회 모달이다. 모달을 열 때 실제 AlarmKit의 미래 예약을 현재 계정 저널로 확인해 기기 현지 시간순으로 표시한다. 근무표 API 연결 없이 읽을 수 있다.
- `ShiftTypeFormModal`은 시간을 지정한 타입에서 출근 알람을 표시한다. 첫 알람은 기존 `TimePickerSheet`의 시간·분 휠을 사용한다. ‘반복 횟수’ 필드는 `없음` 또는 `1회`~`4회` 중 선택된 값을 보여 준다. 반복을 선택하면 1~10분 간격을 고를 수 있다.
- **Behavior change(UI, 2026-12-14)** `ShiftAlarmFormSection`의 ‘예상 알람 시간’은 회차를 왼쪽, 시각을 오른쪽에 두고 행 사이에 테마 구분선을 표시한다. 전날 시각에는 ‘전날’을 붙이며, 스크린 리더는 회차와 시각을 한 행으로 읽을 수 있다.
- `calendar/presentation/widgets/shift_type_setting_field.dart`의 `ShiftTypeSettingField`는 `AppTheme`와 Cupertino를 사용하는 공용 입력 필드다. 근무 시간과 알람에서 `label`, `value`, `onPressed`로 같은 스타일을 사용한다. 자정을 넘는 종료 시각에는 `detail`로 ‘다음 날’을 표시한다. 기존 저장값과 API 계약은 [프론트엔드 계획](SHIFT_ALARM_FRONTEND_IMPLEMENTATION_PLAN.md)을 따른다.
- **Behavior change(UI, 2026-12-14)** 근무 타입 폼에서는 ‘테스트 알람’ 버튼, 예약 결과 메시지와 울림 중지 안내를 숨긴다. 출근 알람 설정과 실제 기기 예약 조회는 기존 경로를 사용한다.

## 오늘 버튼과 일정 카드 (2026-11-24, ADR-0117·ADR-0115)

- **후속 이동 애니메이션 수정(2026-12-06, ADR-0135):** 다른 달/페이지의 개요에서 오늘 버튼을 눌러 카드를 열면 `CalendarPageBody`·`CalendarViewport`·`CalendarMonthView`의 개요/상세 배치가 전환되면서 기존 `TableCalendar`와 내부 PageController가 폐기되어 순간 이동했다. 각 페이지 State가 고유한 GlobalKey를 생성하고 `CalendarMonthView.calendar_state_key`에 전달한다. 공용 위젯은 기존 ValueKey TableCalendar 위에 GlobalKey KeyedSubtree를 배치해 레이아웃 변경 시에도 PageController를 재사용한다. 기존 300ms 수평 페이지 이동 및 200ms 높이 변경으로 오늘 카드를 표시하며, 동작 줄이기 환경의 치수별 내부 key는 그대로 유지한다. 페이지 날짜/카드 상태 변경과 원래 API 조회는 단일 기존 콜백에서 처리하므로 타이머·추가 조회·전역 상태는 없다. 내/친구/그룹/그룹 미리보기에 적용, 기존 접근/권한 및 선택일·월 이동 정책은 불변. `test/helpers/calendar_header_assertions.dart`의 `verifyTodayPageSlide`는 실제 PageView controller 동일성, 80ms 소수 페이지 위치, 이동 방향/카드/최종 상태를 검증한다.
- 내·친구·실제 그룹·그룹 미리보기에 공통으로 적용한다. 헤더의 ‘오늘’은 `CalendarLayoutPolicy.pageContainsDate`로 월간 또는 주 단위 페이지에 오늘이 있는지 먼저 확인한다. 오늘이 페이지 밖이면 오늘 페이지로 이동해 오늘 카드를 연다. 페이지 안에 오늘이 있으면 이미 열린 오늘 카드를 아래로 닫거나 오늘 카드를 표시한다. 상세를 열며 달력 형식이 바뀌는 경우에도 오늘 날짜가 표시되도록 한다.
- 표시 범위는 일요일부터 토요일까지 렌더링한 행으로 계산한다. 월간 양끝에 표시되는 인접 월의 날짜도 포함한다. 주 단위 페이지는 `TableCalendar.firstDay`와 같은 기준에서 1·2·3주로 나누고, 월간 개요의 기준 주 스크롤도 같은 범위 계산을 사용한다.
- 날짜 헤더의 X를 제거했다. 오늘 카드 닫기는 페이지의 닫기 요청을 `CalendarScheduleDismissible`에 보내 기존 아래 이동 애니메이션을 재사용한다. 카드의 아래 스와이프와 스크린 리더의 ‘일정 카드 닫기’ 동작을 사용할 수 있다.
- 헤더 동작을 ADR-0105·0106 및 ADR-0107의 과거 설명보다 우선 적용한다. 하단 캘린더 탭 재선택은 오늘로 돌아가 일반 카드를 접는다. 내 캘린더의 근무 입력에서는 헤더 ‘오늘’로 입력 대상일을 오늘로 옮기며 초안과 입력 모드를 보존한다.

## 자동 출근 알람 프론트엔드 구현 (2026-11-24, ADR-0114)

- 로그인·가입 완료 → 근무 타입 폼에서 설정 저장 → 인증 Dio의 본인 근무표 조회 → Riverpod 동기화 → iOS 26 AlarmKit 실제 목록 확인으로 이어진다. 폼 저장 후 서버 설정과 기기 예약 결과를 구분해 표시한다. 기존 iOS 최소 배포 대상은 15다. 구현 조건과 Stage 인수 범위는 [프론트엔드 계획](SHIFT_ALARM_FRONTEND_IMPLEMENTATION_PLAN.md)을 따른다.
- 본인 근무표의 `include_alarm_settings=true`, `alarm_settings_version=1`, 근무가 참조한 `start_time`과 `shift_type_id`를 사용한다. 서버의 알람 기능을 확인할 수 없는 응답은 예약을 변경하지 않고 알람 설정 입력을 제한한다. 대조한 서버 구현은 인접 저장소 `af6d9a7`이다.
- 30일은 실제 UTC 예약 시각 기준이다. 유효한 프로필 시간대를 우선하고, 사용자가 그 값을 지정하지 않았거나 유효하지 않으면 기기 시간대를 사용한다. 저장 계약은 첫 알람 포함 최대 5개와 선행·간격 최대 1,440분을 적용한다. 앱 복귀, 권한·시간대 변경, 근무표·근무 타입 저장 성공 시 동기화한다.
- `SHIFT_ALARMS_ENABLED=false`로 빌드하면 다음 실행이나 복귀에서 출근·테스트 예약 정리를 시도한다. 알람 UUID의 관리 범위를 식별하고 기존 설정을 보존한다. 서버 응답 불확실, 권한 거부, 기기 미실행에서는 정리 결과를 보장할 수 없다. 테스트와 롤백은 WORKLOG와 계획서를 따른다.

## 자동 출근 알람 기능 구현 계획 (2026-11-23)

- 목적·범위는 근무 타입별 출근 알람 설정, iOS 26 이상에서의 실제 30일 예약, 본인 예약 확인이다. 저장소의 현재 Flutter·Express 코드와 PostgreSQL 초기화 DDL을 대조한 구현 전 계획이다.
- [프론트엔드 계획](SHIFT_ALARM_FRONTEND_IMPLEMENTATION_PLAN.md)은 기존 폼·설정·인증과 Swift AlarmKit 연동, 예약 계산·검증·기기 인수 기준을 설명한다. Flutter 캘린더 서비스와 백엔드의 본인 조회 계약에 의존하며, Flutter·iOS 작업을 분담하거나 실기기 PoC 범위를 확인할 때 사용한다.
- [백엔드·DB 계획](SHIFT_ALARM_BACKEND_DB_IMPLEMENTATION_PLAN.md)은 `shift_types` 증분 마이그레이션, 기존 타입 PUT 부분 수정, 본인 근무에 연결된 버전의 시간과 타입 설정을 반환하는 API 옵션, 검증·복구 순서를 설명한다. 인접 `shift_calendar_server`의 Express·Sequelize·PostgreSQL 스키마에 의존하며, DB/API 작업 착수와 Flutter 인계에 사용한다.
- 조회 옵션, 상한, 서머타임 처리와 매핑 유실 복구는 계획서의 협의 항목을 따른다. 정책을 채택할 때 ADR에 기록하고, 이번 문서 검증과 롤백 범위는 WORKLOG에서 확인한다.

## 위젯 수정 포함 배포용 1.1.0(9) (2026-11-22)

- 목적/변경: 사용자 요청으로 ADR-0113의 위젯 시간 문구·일요일 시작이 포함된 App Store IPA를 생성했다. 당시 버전은 `1.1.0+9`, API 호환 번호는 2다. 선행 빌드 8은 `build/ios/releases/1.1.0-8/`에 보존했고 빌드 9는 `build/ios/releases/1.1.0-9/`에서 확인할 수 있다.
- 산출물/역할·의존성/사용 예: `build/ios/releases/1.1.0-9/ipa/ShiftMate.ipa`는 Transporter/Xcode 업로드용 배포 파일(26,622,005bytes, SHA-256 `51ba31b220c58d289436efb7d1aaf370471380c7f1dc6b300c83fc0ad3b49b80`), `build/ios/releases/1.1.0-9/Runner.xcarchive`는 앱/위젯·dSYM/재내보내기 자료다. 기존 Flutter/Xcode·운영 env·Apple 서명에 의존하며 `flutter build ipa --release --no-pub --dart-define-from-file=.env --build-name=1.1.0 --build-number=9 --export-method=app-store`로 Archive53.7초/IPA72.0초에 생성했다. 바이너리·env/인증 파일은 커밋하지 않는다. 기존 releases/1.1.0.md가 최신 제출 문구/검증·미완료 항목의 정본이다.
- 검증/영향: 직전 위젯38회귀·Swift68검사·SwiftUI192렌더/확장 빌드에 이어 새 IPA58검사(앱/위젯 배포서명/profile·App Groups·개인정보 manifest·버전/dSYM·운영설정·호환2·8대비 새 AOT/위젯)를 통과했다. 기존 LaunchImage placeholder 안내1건 유지. 실제 업로드/심사/스토어 배포·새파일 실기기 인수는 별도이며 서버 정책·인증/DB/라우팅 변경은 없다.
- 롤백/기록: pubspec1.1.0+8을 복구하고8 보존본을 사용한다. 임시 검증도구/로그의 역할·의존성/재현은 WORKLOG/릴리스 문서를 따른다. 이번 작업에서 커밋/푸시는 수행하지 않았다.

## 위젯 시간 문구·일요일 시작 (2026-11-22, ADR-0113)

- 목적/Behavior change: 사용자 요청으로 위젯이 자동 생성하는 익일 문구를 홈/잠금·VoiceOver에서 제거하고 종료 제목을 `종료`로 통일한다. 소형 내일/모레 요약의 시간 없는 근무는 이름 대신 `시간 지정 없음`을 표시한다. 본문 근무명·잠금의 시간 없는 타입 이름과 좁은 폭/큰 글자의 코드 우선 대체 표시는 유지한다.
- 흐름/범위: 기존 Dart ShiftWidgetSnapshot.rangeFor는 소유자 시간대의 이번 주 일요일부터42일을 조회한다. Swift weekDates/갤러리 sample은 일~토의 이번 주·다음 주를 계산하므로 실제 날짜/요일·범위·오늘 강조가 함께 이동한다. 스키마1의 구 월요일 캐시도 읽으며 첫 일요일이 미조회면 동기화 필요로 표시하고 다음 정상 동기화에서 교체한다. API/DB·인증·라우팅·일정 집계·서명/버전 변경은 없다. 아래 이전 위젯의 홈 익일/월~일/월요일 시작 설명은 이 결정으로 대체한다.
- 파일/검증/롤백: 기존 Swift 표시/모델·Dart snapshot과 기존 회귀를 수정한다. 기존 WidgetRenderTests에 night/sunday 변형을 추가하며 렌더러/SwiftUI 제품에 의존하고 IOS_WIDGET_GUIDE의 기존 렌더 명령으로 재현한다. 새 파일은 없다. 결과는 WORKLOG를 따른다. 이번 시간 문구·주 시작/조회와 관련 검증·문서만 복원해 롤백한다.

## 1.1.0(8) / API 호환2 심사 제출 파일 (2026-11-22, ADR-0112)

- 사용자 요청/Behavior change: 누적 기능을1752108로 origin/develop에 푸시한 뒤 AppConstants.app_version/pubspec을1.1.0+8, 기본/Release API 호환 번호를2로 맞췄다. 선행1.1.0(7)/호환1과 이전1.0.0(6)은 해시/버전 확인 후 build/ios/releases의버전별 폴더에 보존했다. 변경된 기본 앱은 서버 최소2에서허용/최소3에서차단되며 기존 호환1은최소2에서차단된다. 서버 최소값은 변경하지 않았다. 현재 운영 직접조회는최소1/HTTP200으로 앱2를허용한다. 호환2 앱이 스토어에 제공된 뒤 서버 최소값2를 적용한다.
- 생성/역할·의존성/사용 예: `flutter build ipa --release --no-pub --dart-define-from-file=.env --build-name=1.1.0 --build-number=8 --export-method=app-store` 성공(Archive72.7초·IPA69.9초). 기존 Flutter/Xcode·운영 env/Apple 서명과 lock에 의존한다. build/ios/ipa/ShiftMate.ipa는 Apple Distribution 제출 파일(26,623,166bytes, SHA-256 `fb2b88efac647985437b60b7ae414e841c2017d60421f4618a68eca4c1b612ae`), archive/Runner.xcarchive는 앱/위젯·dSYM/재내보내기 자료다. 바이너리·인증/환경 파일은 커밋하지 않는다. 신규 _docs/releases/1.1.0.md는 변경사항·복사할 한국어 출시 문구/영문 심사 메모·57검사/해시와 미완료 포털/실기기 항목의정본이다. 기존 출시 체크리스트/버전 정책·실제 IPA에 의존하며 업로드 전 이 문서로 대상8을대조한다.
- 검증: 전체 Flutter711 pass/기존 skip1, 호환13 pass·Debug0/음수/상한 초과6 pass, 변경 Dart 진단0. 전체 분석은 기존 미변경4파일 naming info26건 유지. IPA의 ZIP·앱/위젯 배포서명/profile·App Groups/개인정보 manifest·버전/UUID·운영 API/Firebase/OAuth/Stage·로컬부재와 새 AOT 등57검사 통과. 실제코드/서명에서 단일FlutterSceneDelegate·portrait/iPad 호환·최소iOS15/기기군[1]을확인했다. 기존LaunchImage placeholder 안내1건 유지.
- 한계/롤백: 브라우저 제어 중지로 업로드/Connect 처리·빌드선택/메타데이터 저장·최종심사 요청은미수행이며 새빌드 실기기/심사OS·실제WidgetKit 인수도별도다. 로컬 제출 준비를완료한것과심사접수를구분한다. 제출 전 이번릴리스 커밋을복구하고보존본을사용한다. 서버최소값이이미2면호환1복구전에최소값완화가필요하며배포후수정은새빌드/버전으로진행한다. 기존기능롤백은1752108을별도revert한다. 임시검증도구/로그 역할·명령은릴리스문서/WORKLOG를따른다.

## 작은 화면 3주 보기 (2026-11-22, ADR-0111)

- 최신 Behavior change: 사용자 후속 요청으로750 논리px 미만의 표시를2주에서3주로 바꾼다. 내·친구·실제 그룹·미리보기의 카드 닫힘/열림·근무 입력이 CalendarFormat.threeWeeks를 사용하며750px 이상은 기존 월간/선호 포맷을 유지한다. 아래 ADR-0110의2주 표시는 이번3주로 대체한다. 닫힘은 남은 높이를3행에 배분해 일정 막대 공간을 유지하고 열림의 기존52px 행/최소 카드 공간·부족한 높이의 달력 세로 스크롤은 유지한다. 범위는21일, 가로 스와이프는21일, 기존 연월 화살표/오늘·선택일/상세·근무 초안·인증/권한/API/DB·라우팅은 유지한다.
- 패키지 근거/흐름: 설치된 hosted table_calendar3.2.0은 month/twoWeeks/week만 제공한다. 같은 소스와 Apache-2.0 LICENSE/저작권·README를 third_party/table_calendar에 보존하고 앱 pubspec/lock의 해당1개 의존성만 path로 전환했다. 원본14 Dart 중 utils의 enum, CalendarCore의21일 범위/페이지 수/이동·3행, TableCalendarBase의 인덱스/높이, TableCalendar의 기본 포맷 목록4파일만 수정했다. 기존1/2주·월간 계산은 그대로다. pubspec의 폐기된 author 필드를 제거해 분석 경고를 해결했으며 저자/라이선스 고지는 유지한다. pub cache는 수정하지 않았고 다른 패키지는 갱신하지 않았다.
- 앱 배치/초점: CalendarLayoutPolicy.visibleFormat → weekCount/overviewRowHeight → 기존 CalendarMonthView/TableCalendar 경로다. 앱의 기본 포맷 목록에3주를 추가한다. 카드 없는 고정 주 포맷은 TableCalendar와 같은 firstDay(2000-01-01)·일요일 시작의 페이지 기준으로 focused_day가 속한 주 인덱스를 계산해 확대 글자에서도 기준 주를 드러낸다. 월간의 기존 주 인덱스/scroll controller·동작 줄이기 정책은 유지한다.
- 새 파일 역할/의존성/사용 예: 로컬 패키지 lib/table_calendar.dart는 공개 export, lib/src/table_calendar.dart는 표시·선택/콜백, table_calendar_base.dart는 제스처/컨트롤러·높이, widgets/calendar_core.dart는 날짜/페이지/행 계산이다. 나머지 widgets의 calendar_page/calendar_header/cell_content/format_button/custom_icon_button과 customization의4스타일/빌더·shared/utils는 원본 구조를 유지한다. pubspec.yaml은 기존 Flutter/intl/simple_gesture_detector 의존성, LICENSE/원본 README는 배포 고지/사용법, SHIFTMATE_CHANGES.md는 출처/패치/유지보수·롤백 안내다. 예: `TableCalendar(calendarFormat: CalendarFormat.threeWeeks, ...)`. 새 test/features/calendar/presentation/widgets/calendar_three_week_test.dart는 Flutter test·실제 로컬 TableCalendar로21일/3행·21일 전후 스와이프/연도 경계·마지막 행 선택/범위 양끝과 기존 포맷8건을 검사한다. `flutter test --no-pub test/features/calendar/presentation/widgets/calendar_three_week_test.dart`로 재현한다.
- 검증/산출물/롤백: 전체 Flutter710 pass/기존 skip1/fail0, 별도 패키지 회귀8 pass, 앱 변경11 Dart와 로컬 패키지 전체 정적 진단0·포맷/공백 검사를 확인했다. 실제 MainTabPage 렌더1 pass·7조건/예외0이며 기존19PNG/measurements.json을 갱신했다. *_month.png 이름은 카드 없는 overview이며 small/phone375/landscape/large_text는threeWeeks다.320×568 닫힘 행은87.67px다. [3주 예시](../artifacts/calendar_overview_2026-11-22/small_month.png). 실기기 인수는 별도다. 이번 path 의존성/3주 패치·앱 참조/초점·검증/문서 추가분만 복원하고 pub get으로 hosted3.2.0을 복구한다. 상세/출처는 로컬 SHIFTMATE_CHANGES와 WORKLOG를 따른다.

## 작은 화면은 카드 유무와 무관하게 2주 표시 (2026-11-22, ADR-0110)

- Behavior change: 내·친구·실제 그룹·미리보기에서 전체 MediaQuery 화면 높이750 논리px 미만은 카드 닫힘/열림·근무 입력 모두2주 형식을 사용한다.750px 이상은 카드 닫힘의 전체 월간과 열림의 기존 선호 형식을 유지한다. ADR-0105/0106의 닫힘은 모든 높이에서 month라는 설명은 이 작은 화면 예외로 대체한다. 날짜 선택/닫기·상세 유지·근무 초안·권한/비동기 정책은 유지한다.
- 흐름/역할: 기존4페이지 → CalendarLayoutPolicy.visibleFormat의 짧은 화면 우선 → CalendarMonthView → _CalendarOverview(calendar_format). is_month_overview는 기존 이름을 유지하되 카드 없는 확장 배치를 뜻하며2주에도 적용한다. overviewRowHeight는 실제 포맷의2주/월4~6주로 남은 높이를 나누므로 작은 화면의 닫힘에서도 일정 막대 공간을 활용한다. 최소80px/확대 글자 보호값과 세로 스크롤은 유지한다. 월간은 기존 기준 주 offset,2주는 해당 페이지의 첫 행을 드러낸다. 포맷/기준일·오늘 revision 변경 시 다시 계산하며 controller 수명/동작 줄이기 처리는 기존과 같다. 새 API/DB·라우트/provider·패키지/env·파일은 없다.
- 검증/산출물/롤백: 기존 모델/페이지·탭 회귀에서749/750 경계·실제 화면 크기 변경·카드 첫 진입/선택/닫기/오늘·4화면 작은 폭/가로/큰 글자를 확인한다. 기존 render_test.dart는 JSON에 overview_format을 기록하고7조건의 형식을 검증해19PNG/measurements.json을 갱신한다. 기존 *_month.png 파일명은 카드 없는 overview 캡처이며 작은 화면에서는2주다. [320×568 예시](../artifacts/calendar_overview_2026-11-22/small_month.png). 재현은 기존 렌더 명령을 사용하며 정확한 결과는 WORKLOG를 따른다. 이번 포맷/표시 주 수·scroll 보정/관련 테스트·렌더·문서 추가분만 복원하고 이전 미커밋 작업은 보존한다.

## 개인 일정 카드의 날짜·시간 범위 (2026-12-06, ADR-0136/ADR-0109)

- **Behavior change(UI, 최신):** 사용자 요구 정정. 공용 `CalendarEventItem`은 날짜가 다른 시간 일정에 기존 독립 날짜 줄과 시간 줄을 따로 표시하지 않고, 제목 아래 `11.25 18:30 - 11.27 20:00` 형태의 한 범위를 표시한다. 연도는 바뀌어도 표시하지 않는다(예: `12.31 18:30 - 01.02 20:00`). 날짜 같은 시간 일정은 기존 `HH:mm - HH:mm`을 유지한다. 여러 날 종일은 포함 종료일을 기존 `M.d - M.d` 형식으로 표시하고 `종일`을 유지하며 연도를 생략한다. 모든 범위 구분자는 기존 시간 구분자 `-`로 통일한다. 제목·장소/메모·큰 글자에서 줄바꿈·카드 스크롤은 기존대로 유지한다.
- 날짜/범위: 시간 일정은 실제 종료 시각을 표시하므로25일18:30~26일00:00은 `11.25 18:30 - 11.26 00:00`이다. 종일 일정은 API exclusive end_at에서1microsecond를 뺀 포함 종료일로 비교한다.25일0시~26일0시 하루 종일은 날짜 범위를 숨기며25일0시~28일0시는 `11.25 - 11.27`이다. 원본 DTO·현지 시각·캐시·폼/CRUD/삭제 유예·상태/인증/DB 계약 불변.
- 파일/사용 예: 기존 `calendar_schedule_card.dart`의 `CalendarEventItem.formatTimeRange(event)`가 화면 라벨을 구성하고 내 캘린더 편집 행의 접근성 문구는 `formatTimeRange(event, for_semantics: true)`로 동일 날짜/시각을 읽는다. 내/친구 일정 카드 공용 적용; 근무 행/그룹 구성원 칩은 별도 UI이므로 변경하지 않는다. 기존 `calendar_schedule_header_test.dart`에서 날짜8경계×글자1/3.2배, 독립 날짜/시간 중복 없음 및 연도·물결표 미표시를 검사한다. `calendar_page_test.dart`는 실제 카드와 접근성 라벨을 검증한다. 사용 예: `SCHEDULE_HEADER_RENDER_OUTPUT=/private/tmp/shiftmate-event-period-render flutter test --no-pub test/features/calendar/presentation/widgets/calendar_schedule_header_test.dart --dart-define=KAKAO_NATIVE_APP_KEY_STAGE=test-stage-key --plain-name '개인 일정 기간'`. 실제 번들 Cafe24 폰트/Flutter test 캡처만 사용한다. 기존 artifacts/calendar_overview_2026-11-22/event_period.png는 이전 ADR-0109 디자인 검토 이력으로 신규 표시의 증빙이 아니다.
- 롤백: 이번 공용 라벨·접근성·테스트·문서 변경만 원복하면 기존 분리된 날짜/시간 줄과 연도 경계 연도 표시로 돌아간다. 검증 결과는 WORKLOG 참조.

## 근무 위젯에 본인 개인 일정 건수·유무 표시 (2026-11-22, ADR-0108)

- Behavior change: 기존 오늘/내일 kind와 family를 유지하며 소형 근무명 아래 `일정 N개`, 중형2주 날짜별 코드 아래 점/상단 `· 일정` 범례, 잠금 원형의 대상일 옆 점, 직사각형 요약행의 `일정 N`, 한 줄의 대상일 다음 일정 건수를 추가한다. 0건/구 캐시의 미확인/범위 밖은 일정 표시를 숨긴다. 99건 초과는 시각적으로99+이며 VoiceOver는 정확한 건수를 읽는다. 근무 미등록/휴무에도 일정이 있으면 표시한다. iOS16+ 소형은 세로 ViewThatFits에서 실제 필요 높이를 측정하고 좁은 폭/큰 글자에서는 코드·건수와 한 줄 시간으로 축약한다. 근무명·익일/후속일 전체 정보는 VoiceOver로 보존한다.
- 데이터/의존성: 기존 인증 Dio의 CalendarService.getCalendarRange 응답 workShifts+events → WidgetCalendarLoader/CalendarRangeData → ShiftWidgetSnapshot.toJson의 `event_counts` → 기존 App Group/WidgetKit이다. 소유자의 IANA 시간대 자정 경계로 start_at < 다음 자정 AND end_at > 당일 자정을 집계해 exclusive 종료·연속/겹침·DST를 처리한다. 조회42일 안에서 event_id를 중복 제거하되 공유 JSON에는 날짜별 양의 정수만 남긴다. 일정 제목/ID/장소/메모·상세 시각/공개 레벨·프로필/JWT는 전달하지 않는다. 본인 비공개 일정도 건수에 포함하며 친구/그룹 일정은 조회하지 않는다. ADR-0094의 개인 일정 미공유는 이 최소 집계에 한해 개정한다.
- 호환/수명: schema_version1/기존 키에 선택 필드 event_counts를 추가한다. 구 extension은 필드를 무시하고 새 extension은 필드 없는 구 캐시를 일정 미확인(nil)으로 읽어 근무를 보존한다. 빈 맵은 범위 내0건이다. Swift가 날짜/범위/양의 정수를 검증한다. CalendarService provider의 선택 on_changed가 확정된 생성/수정/삭제 응답 검증 후 기존 sync(force:true)를 요청한다. 위젯 조회용 CalendarService는 같은 인증 dioProvider만 공유해 mutation provider→coordinator→mutation provider의 의존성 순환을 피한다. 서비스 해제 뒤 늦은 응답의 갱신 생략·UI 삭제 유예/되돌리기·기존 오류 반환과 계정/요청 revision·직렬 저장/로그아웃 정리·오프라인/자정 정책은 유지한다. 새 API/DB·라우트/인증·App Groups/서명·패키지/env 변경은 없다.
- 파일 역할/검토 산출물: 기존 Dart snapshot/coordinator/CalendarService·Swift 모델/표시·계약 테스트와 인증 fixture를 확장했다. 기존 WidgetRenderTests.swift는 일정0건/구 캐시/다량·큰 글자/좁은 폭을 포함해174PNG를 생성한다. 새 `artifacts/widget_redesign_2026-11-22/compose_events.swift`는 macOS AppKit/실제 SwiftUI PNG를 사용해 `events-overview.png`와 `events-edge-cases.png` 검토판을 만든다. 예: `xcrun swift -module-cache-path /private/tmp/shiftmate-widget-event-swift-cache artifacts/widget_redesign_2026-11-22/compose_events.swift /private/tmp/shiftmate-widget-events-render/renders artifacts/widget_redesign_2026-11-22`. runtime 의존성은 없으며 상세 재현은 IOS_WIDGET_GUIDE를 따른다.
- 검증/한계/롤백: 위젯·일정 서비스/캘린더 페이지·인증 정리 관련 Flutter113 pass, 변경5 Dart 포맷 일치/정적 진단0, Dart→Swift66 checks, SwiftUI174PNG/검토판2개·실제 unsigned extension 빌드 통과. 실제 WidgetKit 합성/단색 재착색·VoiceOver/잠금 가림·구 iOS 실행/실기기 갱신 인수는 별도다. OS가 갱신 시점을 결정한다. 이번 위젯 집계/표시·CalendarService 콜백·검증/문서 추가분만 복원하면 구 근무 전용 동작으로 돌아가며 기존 미커밋 캘린더 작업은 보존한다. 공유 데이터 자체를 제거하려면 기존 세션 정리가 필요하다.

## 캘린더 하단 탭 재선택은 오늘로 이동 (2026-11-22, ADR-0107)

- Behavior change: 캘린더 홈을 보는 중 하단 `캘린더` 탭을 다시 누르면 헤더의 오늘 버튼과 같은 액션을 실행한다. 오늘 월/위치를 드러내고 일반 상세는 접으며, 근무 입력 중에는 모드/초안을 유지한 채 입력 대상일만 오늘로 옮긴다. 다른 탭에서 캘린더로 돌아오는 첫 탭은 보던 월/상세를 유지한다. 친구/알림 재선택과 상세 route에서 첫 route로 돌아오는 기존 정책은 유지한다.
- 흐름/파일 역할: 기존 MainTabPage._onTabPressed의 현재 탭/첫 route/index0 조건 → `_calendar_page_key.currentState?.goToToday()` → 기존 CalendarPageState.goToToday → 날짜/overview focus_revision·캐시 조회/공휴일 경로다. 친구 목록과 동일한 GlobalKey 패턴으로 연결하며 CalendarPageState와 기존 오늘 메서드를 공개했다. 예: 헤더 onToday와 탭 재선택이 같은 메서드를 호출한다. 새 파일/route/provider/API/DB·패키지/analytics는 없다.
- 검증/롤백: 기존 main_tab_page_test.dart에서 탭 복귀/재선택 구분·동일 페이지 유지,320/390px·동작 줄이기의 반복 탭과 오늘 셀 접근, 근무 입력 유지 및 기존 친구/그룹·알림 탐색을 검증한다. 결과는 WORKLOG를 따른다. 이번 key/메서드 연결과 관련 회귀·문서만 복원하면 이전 재선택 정책으로 돌아간다.

## 그룹 캘린더 시간 지정 근무 인원/점 일치 (2026-12-06, ADR-0138)

- **최신 UI 정책(ADR-0140, 2026-12-06):** 실제 그룹/그룹 미리보기만 사용하는 `CalendarCellLayout.dots`의 근무 점 슬롯을 8→15dp로 확장한다. 기존 날짜·한 줄 7dp 점 위치와 52/56dp 상세 행 높이·선택 outline은 유지한다. 좁은 한 줄은 간격을 1dp까지 줄이고, 두 줄은 7dp 점(높이 7+1+7)을 유지하되 폭에 부족할 때만 적응형 축소한다. 월간 그룹 일정 바는 셀 시작 57dp(10+28+15+4)에서 표시하여 점과 4dp 여유 확보. badge/compact 및 내·친구 캘린더의 일정 바/개인 일정 점은 변경 없다. 기존 7dp 강제 검토/3.5dp 예시는 변경 전 이력이다. 이벤트 lane은 가용 높이에 따라 기존 방식으로 산출하므로 일부 경계에서는 한 줄 감소할 수 있다.
- [최종 개요](../output/group_calendar_8_dots_preview_2026-12-06/group_8_dots_7dp_applied_overview.png)·[최종 상세](../output/group_calendar_8_dots_preview_2026-12-06/group_8_dots_7dp_applied_detail.png): 수정된 실제 GroupCalendarPage, 모의 8명 저장소(12월1~31일 전부 근무, 14~16일 개인 일정), 번들 글꼴을 사용한 iPhone 18 Pro 1206×2622px Flutter 테스트 렌더이며 런타임 의존성 없음. 날짜별 8점·개인 일정 막대 분리 검토에 사용한다. 기존 페이지 테스트의 402/320dp 8점 및 미리보기 한 줄 앵커 회귀로 확인한다. 결과는 WORKLOG 참조.
- **여러 개인 일정 월간 표시 검토(2026-12-06):** 동일 iPhone 18 Pro 12월 5주·기본 글자 크기에서 실제 row130.4dp, 시작57dp, lane16dp(막대14dp+간격2dp)로 최대4개 일별 단일 날짜 일정 막대가 표시된다. 초과 lane은 생략되며 별도 +N 안내 없음; 12월8일 8개 실제 일정의 카드 집계/마지막 일정까지 스크롤 가능 확인. 31일 전체 일정136건 중 100개 표시, 점-막대 최소4dp 및 하단 여유11.4dp. [월간](../output/group_calendar_8_dots_preview_2026-12-06/group_8_dots_many_personal_events_overview.png)·[상세](../output/group_calendar_8_dots_preview_2026-12-06/group_8_dots_many_personal_events_detail.png)는 실제 Flutter 그룹 페이지/모의 응답과 글꼴의 사용자 검토용 PNG(런타임 의존 없음). 월 주수·가용 높이·글자배율에 따라 lane 수 변경, 제품 코드/정책 변경 없음.
- **Behavior change(UI):** `근무 N명` 헤더는 시작·종료 시각이 모두 있는 공개 근무의 소유자 수를 표시한다. `GroupCalendarRangeState.workingShiftsFor(date)`에서 해당 날짜의 SELF/VISIBLE 멤버 + start_time/end_time non-null 조건을 적용하고 사용자 ID로 1명씩 반환한다. 그룹 날짜 셀의 근무색 점과 접근성 요약, 선택일 헤더는 같은 목록을 사용한다. 휴무/시간 미지정과 한쪽 시각만 있는 근무는 집계/점에서 제외하되 해당 공개 근무의 상세 카드는 유지한다. DENIED/unknown/알 수 없는 멤버의 근무는 집계/점에 포함하지 않는다.
- 실제 그룹 상한은 20명이다. 기존 점 최대4개 제한 및 색상 미지정 시 누락을 제거하고, 시간 있는 근무는 지정색 또는 공용 outline 색 점 하나를 갖는다. 보통 점 지름5px/간격3px는 유지하고, 한 줄에 들어가지 않을 때 간격을 먼저 줄인 뒤 필요 시 두 줄로 실제 가용 폭/기존 높이8px에 맞춰 크기를 조정한다. 행 높이·날짜 및 선택/개인 일정 점은 유지한다. 사용 예: 20명 근무면 20점, 1명 시간 지정 + 1명 휴무면 1점·근무1명. 기존 미리보기 0~4명은 원래부터 동일 기준이며 표시 방식 유지.
- **현재 실제 코드값/예시(2026-12-06):** `CalendarDotsIndicator.dot_size` 기본값 7dp(이전 ADR-0138 적용 때의 5dp에서 현재 작업 트리에 반영된 값), `spacing` 3dp를 확인했다. [390dp](../output/group_calendar_8_dots_preview_2026-12-06/group_8_dots_390.png), [320dp](../output/group_calendar_8_dots_preview_2026-12-06/group_8_dots_320.png)는 실제 GroupCalendarPage·Flutter 테스트·번들 폰트·모의 8명 그룹의 렌더 PNG로, 선택일 12월14일의 근무8명과 4점씩 두 줄(기존 8dp 높이에서 지름3.5dp/간격1dp)을 보여준다. 390dp에는 1~8점 날짜도 표시된다. 런타임 의존성 없음. 사용자 디자인 검토용이며 제품 로직 수정 없음.
- [iPhone 18 Pro 8점 예시](../output/group_calendar_8_dots_preview_2026-12-06/group_8_dots_iphone18_pro.png): [Apple 공식 해상도](https://support.apple.com/ko-kr/148590) 1206×2622px와 [측정된 논리 크기/안전영역](https://screens.guide/devices/iphone-18-pro) 402×874pt @3x, 상단62/하단34pt를 적용한 모의 8명 그룹의 실제 Flutter 테스트 렌더다. 12월14일의 근무8명·4점씩2줄 확인용이며 런타임 의존성/제품 코드 변경 없다(실기기 캡처 아님).
- **7dp 두 줄 강제 검토(2026-12-06):** iPhone 18 Pro 규격에 12월1~31일 모두 근무8명인 모의 응답을 적용한 실제 Flutter 검증에서 8dp 슬롯 대비 필요 높이15dp로 하단7dp RenderFlex overflow가 재현된다. 별도 임시 OverflowBox의 오류 표시 없는 그림에서도 날짜 셀 하단 최소 여유 개요77.4dp/상세3dp로 셀 자체는 넘지 않지만 개요의 개인 일정 바와 3dp 겹침을 확인했다. [개요](../output/group_calendar_8_dots_preview_2026-12-06/group_8_dots_7dp_visual_overview.png), [카드](../output/group_calendar_8_dots_preview_2026-12-06/group_8_dots_7dp_visual_detail.png), [개인 일정 바 겹침](../output/group_calendar_8_dots_preview_2026-12-06/group_8_dots_7dp_visual_event_overlap.png), [진단 표시](../output/group_calendar_8_dots_preview_2026-12-06/group_8_dots_7dp_debug_overview.png)·[진단 상세](../output/group_calendar_8_dots_preview_2026-12-06/group_8_dots_7dp_debug_detail.png). 검토 PNG(동일 앱 글꼴/실제 그룹 페이지 의존, 런타임 의존 없음)이며 제품 코드/정책은 변경하지 않았다.
- 역할/검증: 기존 range state의 파생 조회 메서드(원본 캐시 불변), group_calendar_page.dart의 날짜 builder/헤더 및 calendar_month_view.dart의 공용 근무 점 배치만 갱신한다. `group_calendar_page_test.dart`의 실제 0명/1명, 시간 없는/일부 시간, 미지정 색, 중복 사용자 및 거절/unknown, 320dp의 16/20점과 헤더 일치/셀 겹침 회귀를 사용한다. `flutter test --no-pub test/features/group/presentation/pages/group_calendar_page_test.dart --dart-define=KAKAO_NATIVE_APP_KEY_STAGE=test-stage-key`.
- 범위/롤백: 원본 그룹 조회/시간·권한·멤버 상세/일정 개수·API/DB·라우팅/배포 불변. 이번 집계/점 배치/테스트·문서만 원복하면 이전 row 수 집계 및 4점 상한으로 돌아간다. 결과는 WORKLOG 참조.

## 일정 카드가 열린 달력의 개인 일정 유무 표시 (2026-12-06, ADR-0137/0139)

- **Behavior change(UI, 최신):** 내·친구 캘린더의 일정 카드 열림/근무 입력으로 행 높이가 작은 달력에서 개인 일정이 있는 날짜의 오른쪽 위에 primary 색상 지름 6px 점 하나를 표시한다. 사용자 후속 요청(ADR-0139)으로 실제 그룹·그룹 미리보기의 상세 달력에서는 우측 상단 개인 일정 점을 숨긴다. 공용 CalendarMonthView.show_detail_event_markers 기본 true, 두 그룹 페이지 false이며 근무 점/월간 일정 막대 및 선택일 개인 일정은 유지한다. 일정 수가 여러 개여도 점은 하나이며, 기간 일정은 실제 날짜별 목록에 포함되는 모든 날짜에 표시한다. 카드 없는 넓은 개요는 기존 기간 막대/제목만 표시해 이중 표시하지 않는다. 날짜 숫자, 오늘 캡슐, 선택 outline, 근무 코드/그룹 근무 점 및 행 높이/목록 공간을 유지한다.
- 표시/데이터: 기존 `CalendarDayPresentation.events` 리스트의 유무만 사용한다. `CalendarMonthView.markerBuilder`의 좁은 행 경로에서 `_buildDetailEventMarker`를 별도 overlay로 구성한다. 실제 셀의 높이/폭과 공용 날짜 슬롯·근무 배지/점 높이로 위치를 계산하고 IgnorePointer로 날짜 탭을 유지한다. Semantics는 '개인 일정 N개'를 기존 날짜 접근성에 제공한다. 하루에 여러 일정이 있어도 같은 점이며, 날짜별 조회에서 누락된 날은 연속 구간이라도 임의 보간하지 않는다. `presentationFor`는 한 TableCalendar 빌드에서 날짜 셀/marker용 표시 모델을 공유하며 외부 캐시에 저장하지 않는다.
- 기존 삭제 유예/전송 중 필터·취소/실패 복원, 친구 접근 거절 시 캐시 제거, 그룹 DENIED/알 수 없는 구성원 필터 및 현지 시간대/종일 exclusive 종료 처리를 재사용한다. 새 API/DB·도메인 상태·서버 설정/라우팅·권한 변화는 없다. 내 일정 카드의 실제 삭제 유예/되돌리기, 친구 접근 거절, 그룹 비공개 전용 날짜의 점 미표시를 회귀한다.
- 파일/사용 예: `calendar_month_view.dart` 기존 공용 위젯 및 `calendar_event_bars_test.dart`(표시/날짜 경계, 실제 Cafe24 폰트/320·390dp/글자 1~3.2, 선택·오늘·근무 영역 위치·탭/접근성), 기존 4페이지 테스트와 `test/helpers/calendar_header_assertions.dart`의 marker finder를 사용한다. `flutter test --no-pub test/features/calendar/presentation/widgets/calendar_event_bars_test.dart --dart-define=KAKAO_NATIVE_APP_KEY_STAGE=test-stage-key`로 실행한다.
- 미리보기: [일정 카드](../output/calendar_detail_event_marker_2026-12-06/normal_detail.png), [오늘 선택](../output/calendar_detail_event_marker_2026-12-06/today_marker.png), [작은 화면](../output/calendar_detail_event_marker_2026-12-06/small_detail.png), [그룹(ADR-0139 이전 시안)](../output/calendar_detail_event_marker_2026-12-06/group_detail.png). 기존 실제 MainTabPage/GroupCalendarPage Flutter test 렌더 fixture·번들 폰트·모의 일정의 PNG(날짜/샘플 데이터만 사용)이며 runtime 의존성 없다. 디자인 검토에 사용한다. 기존 아티팩트는 보존한다.
- 롤백: 이번 공용 marker 표시/표시 모델 빌드 공유 및 회귀/문서/미리보기만 원복하면 상세 달력에서 점을 표시하지 않는 이전 방식으로 돌아간다. 검증 결과는 WORKLOG 참조.

## 연속/복수 일정 막대·그룹 표시·상세 유지·카드 드래그 (2026-11-22, ADR-0106)

- 최신 방향/Behavior change: 사용자 후속5항목을 반영했다. 내/친구/실제 그룹/미리보기의 넓은 월간 셀에서 개인 일정을 기간 막대로 표시한다. 같은 주의25~27일은 세 칸을 가로지르는 하나의 막대/제목이며 주 경계에서는 다음 행으로 이어진다. 실제 행 높이와 확대 글자의 막대 높이에 맞는 여러 줄을 표시한다. 카드가 열린 좁은 행은 기존 근무 배지/점과 상세 목록을 유지하고 내/친구는 ADR-0137의 개인 일정 유무 점을 추가한다. 그룹은 ADR-0139에 따라 개인 일정 점 없이 근무 점만 표시한다. 아래 ADR-0105 절의 단일 event_preview/그룹 점만 표시·좌우 이동 시 닫기 설명은 이번 절로 대체한다.
- 표시 흐름/역할: `각 페이지의 이미 조회된 날짜별 일정 → CalendarDayPresentation.events(List<CalendarEventPresentation>) → calendarEventSegmentsForWeek → CalendarMonthView.markerBuilder`. 공용 모델은 id/제목·원래 시작시각·시작일/포함 마지막 날·색상을 갖는다. API end_at은 exclusive이므로 직전 microsecond의 날짜를 마지막 날로 계산한다. 그룹은 그룹 IANA timezone으로 변환한 뒤 날짜를 계산하고 일정 제목만 표시한다. 사용자 후속 요청(2026-11-22)으로 막대의 `구성원 이름 · ` 접두사를 제거했다. DENIED/알 수 없는 구성원 일정은 그리드에 포함하지 않는다. 미리보기는 기존 일별 샘플의 제목/색상을 사용한다. 내 삭제 유예/전송 중 항목은 기존 공용 필터를 유지한다. 친구 거절 시 비워진 캐시로 막대도 제거된다. 새 API/도메인 모델/DB 필드는 없다.
- 연결/행 배치: 일요일 시작 주의 실제 수신 일별 목록을 모아 id별 연속 구간을 만든다. 미조회/비공개로 누락된 날짜를 임의 연결하지 않는다. 시작 칸→기간 길이→시작 시각→id로 정렬하고 겹치지 않는 구간은 줄을 재사용한다. TableCalendar의 시작 셀 marker를 전체 구간 너비로 그리고 양 끝/주 경계에 따라 모서리를 다르게 처리한다. IgnorePointer로 막대 아래 날짜의 탭/좌우 스와이프를 유지한다. 기본 배지/점 아래58/50px부터 최소16px(확대 글자에 따라 증가)의 행을 사용하며 들어가는 줄까지만 표시한다. 남은 일정은 날짜 탭 후 기존 전체 목록에서 확인한다. 개인정보/서버 데이터를 별도 저장하지 않고 주 배치 캐시는 한 build에만 존재한다.
- 탐색/상태: 내/그룹/미리보기의 이전·다음 버튼과 실제 가로 스와이프는 focused_day만 이동시키고 nullable 상세 날짜/목록은 보존한다. 친구의 같은 공용 월 이동 경로는 연월 선택에도 상세를 보존한다. 오늘과 나머지 연월 선택의 기존 닫기 정책은 유지한다. 선택일이 화면에 없어도 카드의 날짜/내용은 그대로이며 새 날짜 선택/×/아래 스와이프에서 갱신/닫는다. 근무 입력 상태의 대상일 이동·종료 복원은 기존 흐름이다. 카드 선택 날짜는 API 응답으로 변경하지 않는다.
- 카드 제스처/수명: 기존 schedule_card.dart의 CalendarScheduleDismissible이 개인/친구 카드와 실제/미리보기 그룹 카드에 공통 적용된다. 헤더와 빈 표면은 세로 드래그를, 목록은 최상단의 아래 overscroll을 전달한다. 목록이 내려가 있으면 목록 스크롤이 우선이다. 아래 이동을 Transform으로 따라가고 `min(96px, 카드 높이25%)` 또는16px 초과/초당700px의 아래 속도에서 easeOutCubic240ms로 아래로 닫는다. 짧은 드래그는0으로 복귀하고 동작 줄이기는 종료 애니메이션을 생략한다. ×44px와 VoiceOver 이름은 유지한다. AnimationController는 initState에서 생성/dispose에서 해제하고 날짜 변경/이탈의 취소를 처리한다. 삭제 유예/편집 API/계정 경계를 바꾸지 않는다. 기존 가로 삭제는 DragStartBehavior.down으로 첫 이동량을 유지한다.
- 동작 줄이기: TableCalendar의0초 AnimatedSize가 크기 변경 layout 중 자신을 다시 변경하는 SDK 경로를 확인했다. 동작 줄이기에서 포맷/행/요일 치수가 달라지면 해당 TableCalendar subtree를 새 치수로 바로 구성한다. 외부 페이지의 날짜/캐시는 유지한다. 일반 모드의 기존 포맷 애니메이션은 유지한다.
- 새 파일 역할/의존성/사용 예: `test/features/calendar/presentation/widgets/calendar_event_bars_test.dart`는 Flutter test·표시 모델/실제 MonthView로 exclusive 종료·겹침/주/월 경계·누락 날짜·3칸 단일 막대/탭 통과·복수 줄/큰 글자를 검증한다. `calendar_schedule_drag_test.dart`는 실제 카드/모의 이벤트로 손을 따르는 이동·짧은 복귀·애니메이션 중간/닫기·동작 줄이기·목록 스크롤을 검증한다. 예: `flutter test --no-pub test/features/calendar/presentation/widgets/calendar_event_bars_test.dart test/features/calendar/presentation/widgets/calendar_schedule_drag_test.dart --dart-define=KAKAO_NATIVE_APP_KEY_STAGE=test-stage-key`.
- 검토 산출물/재현: 기존 artifacts/calendar_overview_2026-11-22/render_test.dart를 기간/겹침 샘플과 실제 그룹 모의 저장소·timezone 데이터·친구 탭 내부 Navigator 경로로 확장했다. 기존7조건14PNG를 갱신하고 normal_other_month_detail(선택일이 안 보이는 달), normal_drag, group_month/group_detail/group_drag PNG5개를 추가한다. 사용 예는 아래 기존 렌더 명령과 동일하며 PNG19개/JSON을 만든다. runtime 의존성은 없다. [기간/복수 막대](../artifacts/calendar_overview_2026-11-22/normal_month.png)·[그룹](../artifacts/calendar_overview_2026-11-22/group_month.png)을 검토한다.
- 검증/한계/롤백: 최종 결과는 같은 날짜 WORKLOG 후속 항목을 따른다. 실제 OS/VoiceOver·실계정 권한/배포 인수는 별도다. 이번 후속 소스/테스트·문서·렌더러를 복원하고 이전 렌더러를 실행하면 앞선 월간 구현으로 돌아간다. 시작 diff와 이전 렌더러는 /private/tmp/shiftmate-calendar-followup-20261122-before.patch 및 shiftmate-calendar-render-before-followup.dart에 보존했다. 현재 작업 범위 외 코드는 수정하지 않았다.

## 캘린더 월간 확장과 선택일 카드 (2026-11-22, ADR-0105)

- 최신 UI/Behavior change: 사용자 첨부 `SHIFTMATE_CALENDAR_CODEX_HANDOFF.md`와 월간/날짜 선택 PNG를 기준으로 내·친구·그룹·그룹 미리보기 첫 진입은 선택 없이 월간 그리드만 표시한다. 날짜 탭은 해당 날짜 상세를 열고 다른 날짜 탭은 내용과 목록 첫 위치를 갱신한다. ×는 상세/선택을 없애고 현재 월을 확장한다. 이전/다음·가로 월 스와이프·연월 선택·오늘은 상세를 접으며 회색 날짜 탭은 해당 월/상세를 함께 연다. 탭의 기존 인스턴스 복귀는 상태를 유지한다. 아래 사전 검토 절은 과거 상태이며 이번 절/ADR-0105가 구현 정책이다.
- 표시/상태 흐름: `페이지 focused_day + nullable selected/detail 날짜 → CalendarPageBody(schedule: null 또는 기존 카드) → CalendarViewport(is_month_overview) → CalendarMonthView → TableCalendar`. 닫힘은 전체 화면 높이와 무관하게 month이며 실제 본문에서 연월·요일·하단16px를 제외한 높이를 일요일 시작4/5/6주로 배분한다. 행 최소값은80px와 확대 글자 보호값 중 큰 값이다. 부족하면 달력만 세로 스크롤하며 기준 주를 드러낸다. 오늘 재선택의 focus_revision은 페이지 UI state다. 열린 상태/근무 입력은 기존 전체 화면750px 미만2주,52/56px 행·남은 공간 카드·큰 글자/낮은 높이의 전체 스크롤 경로를 유지한다. ADR-0004의 항상2주와 ADR-0060/0072의 항상 카드 배치만 이 정책으로 대체한다.
- 셀/접근성: 월간은 상단 날짜·기존 근무 배지 또는 그룹 점·옅은 주 구분선이다. 내/친구의 첫 개인 일정 제목은 이미 받은 날짜별 정렬 결과에서 표시하는 선택적 `CalendarDayPresentation.event_preview`이며 상세에서는 숨긴다. 내 캘린더는 삭제 유예/요청 중 항목을 목록과 요약에서 함께 제외하고 되돌리기/실패 시 복원한다. 당시 오늘 밑줄·주말/공휴일 의미색과 선택 테두리를 유지했다(오늘 표시는 ADR-0134로 대체). 세로50px 이동의 메인 compact 전환 Listener를 제거해 세로 스크롤과 충돌하지 않게 했다. 수평 알림 전파 차단은 유지하고 `_CalendarPageChangeBoundary`가 사용자 드래그의 페이지 변경만 페이지에 전달해 프로그램 focus/포맷 변경으로 카드를 닫지 않는다. 포맷 애니메이션은 동작 줄이기에서0이며 선택 표시는 즉시 반영한다.
- 카드/데이터: `CalendarScheduleHeader.onClose`의28px 원형 ×는 최소44×44 터치/‘일정 카드 닫기’ 이름을 제공하고 제목·요약 줄바꿈 옆 오른쪽에 남는다. 근무 입력 헤더는 기존 완료 버튼을 유지한다. 내/친구는 loaded_months, 그룹은 전용 상태의 loaded_months로 미조회와 정상0건을 구분하고 로딩/실패 재시도를 표시한다. 친구의 정확한403/CALENDAR_ACCESS_DENIED는 모든 기존 캐시/동시성 방어를 유지하며 닫힘에는 카드 없음, 열림에는 날짜/외곽/×와 빈 본문만 표시한다. 정상0건·거절을 혼동하지 않는다. ADR-0093의 내용 숨김은 유지하고 항상 외곽 표시만 대체한다. 그룹의 구성원별 DENIED/휴무·타임존과 관리/초대 경로를 보존한다.
- 근무 입력/수명: 내 selected_day는 상세 또는 입력 대상일이며 `_detail_day_before_shift`에 진입 전 상세 날짜를 저장한다. 닫힘에서 시작하면 같은 월은 오늘, 다른 월은 focused_day를 입력 대상으로 삼는다. 완료/취소 시 기존 상세가 있으면 그 날짜/월을 복원하고 없으면 마지막 탐색 월의 월간으로 돌아간다. 삭제 유예·타이머는 페이지가 계속 소유하므로 카드 닫기와 무관하다. 계정 변경은 상세/입력 snapshot을 비운다. 상세/월간 위젯에 조회 완료로 선택을 설정하는 코드가 없어 늦은 응답은 카드를 열지 않는다. 기존 Navigator/인증·권한·analytics/logging·Riverpod/autoDispose·API/DTO·DB/env·패키지는 유지한다.
- 파일 역할/사용 예: 기존9개 제품 파일(표시 모델/정책·viewport/month_view/schedule_card·4개 페이지)을 갱신했다. 예: `CalendarPageBody(calendar: CalendarViewport(is_month_overview: true, ...), schedule: null, key_prefix: 'main-calendar')`는 카드 공간을 예약하지 않는다. `CalendarScheduleCard(onClose: closeDetail, is_loading: !is_loaded, ...)` 또는 그룹의 공용 헤더가 상세를 구성한다. 월간 전용 ScrollController는 `_CalendarOverview`가 소유/해제하며 목록과 primary controller를 공유하지 않는다. provider domain state는 추가하지 않는다.
- 새 검토 산출물: `artifacts/calendar_overview_2026-11-22/render_test.dart`는 실제 MainTabPage/CalendarPage·Riverpod 모의 API·기존 Audit 인증/친구/알림/그룹 fixtures·번들 Cafe24/Cupertino 폰트를 사용한다. 실제 개인정보/서버를 사용하지 않는다. `flutter test --no-pub artifacts/calendar_overview_2026-11-22/render_test.dart --dart-define=KAKAO_NATIVE_APP_KEY_STAGE=test-stage-key`로390×844의4/5/6주·320/375px·가로·글자3.2배/OS다크·동작 줄이기7조건의 month/detail PNG14개와 measurements.json을 생성한다. 예: [월간](../artifacts/calendar_overview_2026-11-22/normal_month.png)과 [선택일](../artifacts/calendar_overview_2026-11-22/normal_detail.png)을 사용자 첨부와 비교한다. JSON은 행/카드 높이·44px 닫기·예외 수다. runtime 의존성은 없다.
- 검증/한계/롤백: 최종 실제 결과는 같은 날짜 WORKLOG의 구현 항목을 따른다. Flutter 렌더와 자동 회귀이며 실제 OS/VoiceOver 조작·실계정 공유/배포 인수는 별도다. 이번 제품/테스트/검토 산출물과 문서 변경을 함께 복구하면 기존 항상 카드/짧은 화면2주 정책으로 돌아간다. 데이터 마이그레이션은 없다. drawio 두 파일의 이전 calendars/calendar_shares 구조를 현행 owner_user_id/API 계약 변경 근거로 사용하지 않았다.

## 누적 변경 작업별 커밋·검증 (2026-11-22)

- 기존 변경을 프로필 공통화·iOS 빌드6·Firebase 휴대폰 인증·최종 프로필 UI·친구 공유 해제·하단 탭 전환·근무 위젯·개인정보 고지·개발 스킬/캐시·첨부 캘린더 계획 검토의10개 작업으로 분리해 origin/develop에 푸시했다. 각 커밋에 관련 컨텍스트/ADR/일지를 포함하며 세부 해시는 같은 날짜 WORKLOG를 따른다.
- 검증: 전체 Flutter655 pass/skip1, 변경 Dart56파일 포맷 일치/진단0, 기존 미변경 파일 naming info26건 유지. 중간 커밋 격리 회귀·Phone Auth Python3개·위젯 Dart14개/Swift51check·unsigned 위젯 빌드를 통과했다. 이번에 기존 최종 제품 동작을 추가 변경하지 않았다.
- 파일 역할·영향·롤백: `.agents/skills/widgets/`와 lock, `.gitignore`의 로컬 Gradle 캐시 제외는 아래 개발 환경 절을 따른다. 검증 임시 자료/재현 명령·제외 파일·확인 한계는 WORKLOG에 기록했다. 작업별 커밋을 역순 revert하고 해당 코드/문서를 함께 복구한다. 새 API/DB/설계 결정은 없다.

## 위젯 개발 스킬과 로컬 빌드 캐시 (2026-11-22)

- 역할/의존성/사용 예: `.agents/skills/widgets/`는 기존에 추가된 WidgetKit 개발 참고 스킬이다. `SKILL.md`가 진입점이고 `agents/openai.yaml`은 도구 표시, `references/`는 family·timeline·렌더링 등 주제별 참고 자료다. `skills-lock.json`에 GitHub 원본과 고정 커밋/해시가 기록되어 있으며 WidgetKit 작업 시 해당 스킬을 읽는다. 앱 runtime 의존성은 없다.
- 변경/영향/검증: 개발 자료를 버전 관리하고 `.gitignore`의 `**/.gradle/`로 vendored 플러그인 안의 로컬 Gradle 캐시도 제외한다. `git check-ignore`와 최종 커밋 파일 목록으로 확인한다. 캐시 파일은 삭제하지 않는다. 롤백은 해당 스킬/lock과 ignore 추가분을 revert한다.

## 첨부 캘린더 UI 구현 계획 검토 상태 (2026-11-22)

- 범위: 외부 `ShiftMate_Calendar_Frontend_Implementation_Plan.md`의 구현 전 정적 검토다. 제품 코드/첨부 원본 변경이나 새 UI 정책 확정은 없으며 상세 근거와 롤백은 같은 날짜 WORKLOG의 해당 항목을 따른다.
- 구현 전 보완: 개인 일정 요약 표시 모델·삭제 유예 필터, 닫힘/열림/근무 입력과750px 정책, ADR-0093의 공유 거절 카드 유지와 닫기 관계, 세로 포인터 모드 전환, 미조회/빈 결과 구분, 편집 전후 날짜·월/스크롤 복원 규칙을 구체화해야 한다. 현행 ADR-0004/0060/0072/0093은 이번 검토로 대체하지 않는다.
- Figma 한계: 연결 세션은 생성됐으나 screenshot/metadata는 Starter MCP 호출 한도, 브라우저는 호스트 사용 불가, 웹 도구는 편집/프로토타입 접근 실패로 실제 디자인과 상호작용을 검증하지 못했다. 계획서의390×844·연결 동작 설명은 디자인에서 확인된 사실로 취급하지 않는다. 이 검토 절/일지 추가분만 제거하면 롤백되며 runtime 의존성·신규 파일은 없다.


## 회원가입·프로필 수정의 간결한 정보 입력 UI (2026-11-22, ADR-0104)

- 전송 버튼 후속 배치: 사용자 요청으로 `인증번호 받기`를 휴대폰 입력 오른쪽8px 간격·중앙 정렬의 파란 버튼(최소56)으로 옮겼다. Google 안내/자세히는 입력 행 아래에 남긴다. 가용 폭300미만 또는14px 글자의 확대 크기18초과에서는 입력/버튼을 세로 배치한다. 미변경/인증 완료 번호에는 전송 버튼을 표시하지 않고 코드 입력 복귀·재발송/확인·대기/오류 정책을 유지한다. 초기 인증 영역이 짧아져 코드/수신 번호 단계의 높이는 초기보다 늘 수 있다. Page의 `_ProfileField.trailing`과 공용 `PhoneVerificationSection.phone_input_builder(action)`가 AppTheme/Cupertino/기존 controller에 의존하며 별도 파일/패키지 없이 `phone_input_builder: (action) => _ProfileField(trailing: action, ...)`로 사용한다. 기존 프로필 회귀/렌더43 pass·26조건 오류0, 변경3파일 분석 진단0이며 기존 검토 이미지/측정값을 갱신했다. 인증/API/DB/route·상태 수명은 유지하며 롤백은 이번 표시/회귀·검토/문서 변경분만 복원한다.

- 후속 간소화: 사용자 요청으로 기존 휴대폰 번호 아래의 “번호를 변경하면 새 번호 인증이 필요해요.”와 여백을 제거했다. 미변경 번호에는 입력만 표시하며 번호 변경 시 기존 인증 흐름·저장 차단은 유지한다. 기존 공용 phone_verification_section.dart 표시 조건만 변경했고 신규 파일은 없다. 관련 회귀/렌더43 pass·해당 위젯 analyze 진단0, 기존 검토 PNG/측정값을 재생성했다. 롤백은 이번 표시 조건/문서·검토 자료 갱신분만 복원한다.

- 목적/최신 방향: ui-ux-pro-max 스킬 적용 뒤 사용자 후속 지시인 “환영·소개 문구 없이 회원가입에 필요한 정보를 입력하는 마일드한 화면”을 최종 기준으로 한다. 별도 영문 문구/소개 제목·설명/이름 요약/번호 장식/사진의 파란 패널은 표시하지 않는다. 상단 제목은 가입 `회원가입`, 편집 `프로필 수정`이며 사진 → 기본 정보 → 선택 근무 정보 → 읽기 전용 계정 순서다. ADR-0043/0086의 카드 배치 설명은 이전 이력이고 이 절이 최신이다.
- UI/Behavior change: 흰 화면에 72px 사진·사진 변경, 18px 섹션 제목·얇은 구분선, 외부 라벨14/값16·중립 배경 입력 최소56/반경12를 사용한다. 필수 표시는 `*`, 근무 정보는 `선택`으로 구분하며 직종·소속 placeholder는 계속 없다. 상단 큰 소개 영역과 반복 카드 테두리를 없앴다. 가입 버튼은 `가입 완료`, 편집은 기존 `변경사항 저장`/`다시 저장`이다. 너비480, 좌우20(360미만)/24, 사진 변경 터치48, 하단 안전영역·키보드 회피를 유지한다. 전체 앱 다크 테마를 도입하지 않으며 기존 라이트 테마에서 OS 다크 설정도 같은 표면으로 검증했다.
- 비동기/접근성: 글자14의 실제 크기가20 초과 또는 본문 높이360미만이면 인증 안내/저장 오류를 스크롤 본문에 배치해 하단 버튼이 본문 공간을 과점하지 않게 한다. 편집 저장 실패 시 오류를 보이는 위치로 스크롤하며 입력·사진과 재시도는 보존한다. 최초 GET 이전도 스피너를 표시하고 실패/재시도는 스크롤 가능하게 하여 글자3.2배의 일시적 넘침을 해결했다. 필드 포커스·오류 테두리, 장식 아이콘 의미 제외, OTP 자동완성과 숫자/6자리 입력·인증 상태를 유지한다.
- Navigation/상태/API: 기존 `AuthWrapper → ProfileSetupPage`와 `SettingsPage → CupertinoPageRoute → ProfileSetupPage.edit`, 가입/변경 번호의 서버 증명 필수·최신 GET 비교·미변경 번호 예외·부분 전송·사진 제한·멱등키·provider autoDispose와 ADR-0103의 확인 없는 뒤로가기를 유지한다. Page의 UI draft/focus/scroll/오류 위치만 사용하고 Riverpod domain state·Dio/ApiException/DB/접근권한·analytics/logging/env/패키지는 바꾸지 않는다. drawio 두 파일은 이전 calendars/calendar_shares 구조이므로 현행 owner_user_id 모델 변경 근거로 사용하지 않았다.
- 파일 역할/의존성/사용 예: 기존 `profile_setup_page.dart`의 공용 표시와 `profile_setup_page_test.dart`의 화면 회귀를 갱신했다. 기존 `artifacts/phone_verification_2026-11-21/render_test.dart`는 Flutter test·실제 Page·Riverpod 모의 저장소/phone_auth_fakes·번들 Cafe24/Cupertino 폰트에 의존한다. 정상 상/하단·인증 13조건×가입/편집의 PNG32개와 measurements.json을 출력한다. `flutter test --no-pub artifacts/phone_verification_2026-11-21/render_test.dart --dart-define=KAKAO_NATIVE_APP_KEY_STAGE=test-stage-key --dart-define=PHONE_AUTH_RENDER_DIR=/private/tmp/shiftmate-profile-ui-20261122/render`로 재현한다. SDK 캐시 쓰기 권한이 필요하다.
- 새 검토 산출물: `artifacts/profile_ui_redesign_2026-11-22/`의 signup_top/edit_top은 최초 화면, signup_bottom/edit_bottom은 하단 근무·계정 영역, signup_normal은 인증 입력, signup_large_text/signup_largest_text는320px 글자2/3.2배, signup_keyboard는240px 모의 키보드다. measurements.json은26조건의 버튼/본문 높이·저장 활성·오류 측정값이다. 위 렌더러 출력에서 해당 PNG8개/JSON을 복사한 자료이며 제품 runtime 의존성은 없다. 예: [회원가입](../artifacts/profile_ui_redesign_2026-11-22/signup_top.png)·[프로필 수정](../artifacts/profile_ui_redesign_2026-11-22/edit_top.png)을 디자인 검토에 사용한다.
- 검증/한계/롤백: 인증/렌더190 pass, 최종3 Dart파일 분석 진단0·포맷/공백 검사 통과.26조건 오류0·미스 터치 경고0, 저장 버튼 최소56, 실제 스크롤 가용 높이 최소122를 확인했다. 흰색 배경의 기본 글자17.13:1/보조9.37:1/파랑6.47:1/오류6.54:1이다. 실제 OS 사진/키보드·VoiceOver/실문자·서버/배포 인수는 미실행이다. 이번 UI·관련 회귀/렌더·검토 PNG/문서 추가분만 복원하며 기존 미커밋 작업을 보존한다.

## iPhone 근무표 위젯 (2026-11-21~22, ADR-0094~0100)

- 홈 소형 재배치(2026-11-22, ADR-0100): 오늘/내일은 대상일·날짜 헤더 → 근무색을 옅게 사용한 코드 배지/이름 → 시작·종료2열 → 후속일 코드·시간/이름으로 구성한다. 시간은 기본18pt이며 야간 종료에 익일을 표시한다. 큰 글자/좁은 크기는 촘촘한 배치, 긴 코드/이름은 줄 나눔과 줄임 표시를 사용하며 후속 시간이 안 들어가면 코드를 우선하고 전체 내용은 VoiceOver로 제공한다. 사용자 근무색은 낮은 농도 배경, 단색은 윤곽선이다. 기준 시각은 계속 숨기며 중형/잠금·스냅샷/캐시/날짜 정책은 그대로다. 최신 검토판·이전 홈 배치와의 비교는 artifacts/widget_redesign_2026-11-22/home-comparison.png와 IOS_WIDGET_GUIDE를 따른다.
- 후속 간소화(2026-11-22, ADR-0099): 사용자 요청으로 중형의 `이번 주`/`다음 주` 행 라벨과 왼쪽 예약 공간, 오늘/내일 소형의 기준 시각을 제거했다. 14일2행·요일/날짜 범위/오늘 강조를 유지한다. 잠금 직사각형은 상단 `오늘 N · 나이트` 요약과 하단 큰 `23:00–07:00`의2줄이다. 시간은 기본22pt·동적 최대26pt/최소 축소0.85로 우선 배치하며 좁은 슬롯에서는 요약만 줄임 표시한다. 시간 없는 타입/미등록·VoiceOver 전체 원문과 나머지 잠금 형식은 유지한다.
- 디자인 개선(2026-11-22, ADR-0098 이후 후속 반영): 홈 앱 이름 대신 오늘/내일+날짜/요일·`2주 근무` 제목을 사용한다. 소형은 파란 코드/시간→후속일, 중형은 오늘 날짜 캡슐과14일2행이다. 미등록은 `근무 미등록`, 잠금 직사각형은 대상일·코드·이름 요약/큰 시간2줄이며 긴 코드/큰 글자는 ViewThatFits로 코드·시간을 우선한다. 중형 긴 코드는 과도한 축소 대신 줄임 표시하고 원문 전체를 VoiceOver로 제공한다. iOS16이상은 renderingMode를 읽어 단색에서 배지를 비우고 오늘 윤곽선·텍스트/굵기로 구분한다. 기존 iOS15 홈/오늘·내일 kind/family·잠금 익일 생략/공유 계약을 유지한다.
- 디자인 파일/검증: 기존 Swift 제품 표시 파일에 `ShiftWidgetRenderingContent → ShiftWidgetContent`의 모드 경계와 Xcode #Preview6개를 둔다. 신규 `artifacts/widget_redesign_2026-11-22/`의 Python 임시 프로젝트 생성기·SwiftUI/XCTest 렌더러·전후/전체/제약 이미지3개의 역할·의존성·재현 명령은 [IOS_WIDGET_GUIDE.md](IOS_WIDGET_GUIDE.md)의 디자인 검토 절을 따른다. 실제 표시134PNG·기존 Foundation51check·unsigned extension 빌드/대비 검사는 통과했고, 실제 WidgetKit 합성/배경 제거/개인정보 가림·VoiceOver/실기기·서명 인수와 구분한다. 롤백은 이번 표시·검토 산출물/문서 추가분만 복원한다.

- 상태/범위: 갤러리의 `오늘 근무`/`내일 근무`2항목(방안1)을 WidgetBundle로 제공한다. 오늘은 소형/2주 중형·잠금 원형/직사각형/한 줄, 내일은 소형·잠금3형식이다. 기존 kind를 보존하고 중형은 공통 월~일 헤더 아래 이번 주/다음 주 각7일을 두 행으로 표시한다. 홈의 갱신/기준 시각은 표시하지 않는다. 내일 소형의 보조행은 모레다. 잠금 시간/VoiceOver는 `오늘 N · 23:00 - 07:00`처럼 익일 문구를 생략하고 사용자 코드/이름을 유지한다. 홈의 익일 표기는 유지한다. 홈은 iOS15, 잠금은16이상이다. 실기기 App Groups/서명·운영 배포 인수는 별도이며 완료로 가정하지 않는다. 초기 공유 링크 접근 실패 이력은 WORKLOG에 보존했다.
- 흐름: `AuthWrapper 인증·프로필 완료/앱 resumed → WidgetSyncCoordinator → 기존 CalendarService/Dio GET /calendar/range → 본인 workShifts와 개인 일정의 날짜별 건수 최소 JSON → home_widget0.10.0 → App Group UserDefaults → 두 kind의 WidgetKit timeline/SwiftUI`. 기존 근무 추가/수정/배치/확정 삭제·타입 수정/삭제 성공은 강제 동기화한다. 저장/삭제 뒤 양쪽 kind의 reload를 요청하며 하나가 실패해도 나머지를 시도한다. 새 API/DB/env·앱 route/analytics는 없다. 위젯 탭은 기본 앱 열기와 기존 인증 게이트다.
- 데이터/상태: 사용자 유효 IANA timezone(없으면 기기값)의 이번 주 월요일부터42일을 전체 교체한다. 근무일은 날짜로 유지하고 코드/이름/색/시간·캐시 귀속 ID·기한/갱신시각만 공유한다. ADR-0108의 개인 일정 날짜별 건수만 추가 공유하며 일정 원문/메모/프로필·JWT는 저장하지 않는다. UI/domain state는 기존 provider, 동기화·revision/직렬 저장은 앱 수명의 전용 coordinator가 소유하며 dispose 시 늦은 응답을 무효화한다. 계정 전환은 이전 캐시 삭제, 동일 계정 오프라인은 마지막 확정 캐시 유지, API401/403·로그아웃/탈퇴 세션 종료는 삭제/갱신한다.
- UI/갱신: 날짜별 자정과 범위 만료 entry를 제공하며 ShiftWidgetDayContent가 현지 Calendar로 오늘/내일 날짜를 선택한다. 내일의 대상일이 조회 범위 밖이면 동기화 필요로 표시한다. 중형은 weekDates(for:week_offset:)의0/1로 두 주를 계산하고 다음 주의 미조회(·)/미등록(—)을 구분한다. 긴 코드·밝기별 대비·고정 크기의 글자 확대(최대xxxLarge)·VoiceOver 전체 레이블·privacySensitive와 removable background를 사용한다. OS의 정확한 자정/즉시 갱신은 보장하지 않는다. extension은 서버 통신을 하지 않으며 다른 기기의 변경은 다음 앱 동기화에서 반영한다. 실패는 기존 인증·근무 저장을 실패시키지 않고 고정 로그만 남긴다.
- native/파일 역할·의존성·사용 예: [IOS_WIDGET_GUIDE.md](IOS_WIDGET_GUIDE.md)의 표/명령을 따른다. 기존 `features/home_widget`3파일, Swift 제품2파일/설정3파일·Widget.xcconfig, Dart/Swift 회귀2파일을 사용한다. App Group은 `group.com.hspark.shiftmate`, extension ID는 `com.hspark.shiftmate.ShiftMateWidget`이며 기존 kind에 `ShiftMateTomorrowShiftWidget`만 추가했다. Flutter/Pods 없는 extension을 Runner dependency/Thin Binary 앞 embedding으로 연결하고 앱 버전값을 재사용한다. shared UserDefaults privacy manifest는 양쪽 Resources에 포함한다. 오늘/내일 후속 작업의 새 영구 파일은 없다.
- 검증/영향/롤백: 실제 테스트·정적 분석·SwiftUI 렌더/unsigned 통합 빌드 결과는 WORKLOG를 따른다. 플랫폼 서명/실기기 인수를 자동 검사로 대체하지 않는다. 위젯 소스·호출부·패키지/lock·native/문서 추가분만 복원하고 pub get/pod install/재빌드한다. 설치된 공유 캐시는 제거 전 `setSession()` 정리가 필요하며 기존 미커밋 변경을 보존한다.

## 하단 플로팅 탭과 전체 화면 전환 (2026-11-21, ADR-0092)

- 위치 후속 조정(2026-11-21): 사용자 요청으로 바 외부의 추가 하단8px 패딩을 제거했다. 바는 직전보다8px 아래에 놓이며 시스템 하단 안전영역(없거나8px 미만이면 최소8px)을 유지한다. 측정 기반 본문 예약은 자동으로8px 줄어든다.

- 목적/Behavior change: 친구 탭의 뒤로가기 스와이프에서 본문과 바 배경이 갈라지는 경계를 없앤다. MainTabPage는 Scaffold(extendBody: true, resizeToAvoidBottomInset: false)의 body에 기존 IndexedStack/Navigator를, bottomNavigationBar에 기존 글라스 바를 둔다. 본문/바 분리 Column을 대체하며 바의 크기·안전영역·선택/배지·탭 이력은 보존한다. Material Scaffold가 기존 Cupertino 글꼴을 덮지 않도록 body에 기존 DefaultTextStyle을 복원한다.
- 흐름/규칙: Scaffold가 측정한 바+안전영역 높이 → AppTabNavigation.bottom_inset → 각 CupertinoPageScaffold.child의 AppTabBody. 페이지 배경/전환 음영은 전체 화면, 콘텐츠만 바 위까지 배치한다. Navigator에 전달하는 MediaQuery.padding.bottom은0으로 유지해 기존 SafeArea/footer와 중복 계산하지 않는다. 높이 하드코딩·별도 상태/controller/provider·API/DB/env/패키지 변경은 없다.
- 적용/사용 예: 기존 calendar_page·friend_list_page·friend_calendar_page·friend_detail_page·notification_page·group_calendar_preview_page·group_calendar_page·group_management_page·received_group_invitations_page의 scaffold 본문을 `AppTabBody(child: SafeArea(...))`로 감싼다. 새 탭 내부 화면에도 적용한다. AppTabNavigation이 없는 root 단독 화면은 추가 여백0이며 생성/편집의 기존 root 이동은 유지한다. 공유 거절의 별도 진행 중 변경은 그대로 보존한다.
- 파일 역할/의존성: 기존 core/navigation/main_tab_page.dart는 측정/배치, app_navigation.dart의 AppTabBody는 Cupertino/AppTabNavigation에 의존하는 본문 예약 위젯이다. 기존 test/core/navigation/main_tab_page_test.dart는 실제 페이지와 모의 API·번들 폰트·RepaintBoundary로 부분 스와이프/취소/완료·높이/픽셀 연속성을 검증한다. `NAV_RENDER_OUTPUT=/private/tmp/shiftmate-nav-render flutter test --no-pub test/core/navigation/main_tab_page_test.dart --plain-name '친구 뒤로가기 전환은 하단 탭 뒤까지 전체 화면을 사용한다' --dart-define=KAKAO_NATIVE_APP_KEY_STAGE=test-stage-key`로 4조건의 메인/친구/부분 스와이프 PNG12개를 생성한다. 실제 계정/서버는 사용하지 않으며 신규 저장소 파일은 없다.
- 검증/한계/롤백: 375×667·844×390·768×1024(다크/글자2배)·768×1240(고대비/동작 줄이기/글자3.2배)의 실렌더를 검사한다. 앱 전체 다크 모드 도입이나 실기기 인수는 아니다. 최종 테스트/분석 결과는 WORKLOG를 따른다. 배치·본문 예약·적용 페이지/관련 회귀·문서 추가분을 함께 복구한다.


## 프로필 수정 뒤로가기는 미저장 입력을 바로 폐기 (2026-11-22, ADR-0103)

- 사용자 확정/Behavior change: `ProfileSetupPage.edit`의 미저장 변경 확인창과 dirty 상태에 따른 PopScope 차단을 제거했다. 상단 뒤로가기·OS maybePop·iOS 가장자리 스와이프는 확인 없이 이전 화면으로 돌아가며 저장 API를 호출하지 않는다. 다시 열면 서버의 기존 값을 조회한다. 저장은 저장 버튼에서만 수행한다.
- 구현/수명: _requestLeave는 busy가 아니면 Navigator.maybePop을 호출한다. _allow_pop/_confirming_leave·이탈 dialog·변경 시 onPop 재호출을 삭제했다. _has_changes는 미변경 저장 비활성화에만 유지한다. 기존 저장/사진 선택 중 중복 액션·뒤로가기 보호는 유지하며 인증 발송 중 이탈은 화면 autoDispose가 세션을 정리하고 늦은 콜백을 버린다.
- 범위/검증/롤백: 기존 Page와 profile_setup_page_test/settings_page_test·문서만 변경했다. 버튼/시스템/실제 edge drag의 즉시 복귀·재진입 입력 초기화·저장/가입/인증 요청0·발송 중 세션 정리·기존 성공 저장을 포함해 인증 관련119 pass, 변경3파일 분석 진단0이다. 새 route/API/DB·파일/패키지는 없다. 이번 이탈 UI/회귀/문서 추가분만 복원한다. ADR-0043의 이탈 확인 설명은 당시 이력이며 현재는 이 절을 따른다.

## 번호 중복 확인 뒤 인증 입력 선표시 (2026-11-22, ADR-0102)

- 사용자 요청/Behavior change: `idle → checking(서버 challenge/중복 확인) → sending(코드 입력 즉시 표시·입력 가능) → code_sent(SDK verificationId 확보·6자리 확인 활성) → verifying → verified`로 분리했다. 서버 성공의 번호/목적/기한을 확인한 뒤 SDK 세션 준비 전부터 입력을 표시한다. 중복 거절에는 코드 입력/SMS를 시작하지 않는다. sending 중에는 ‘인증번호 전송 중’을 표시하며 확인/저장/재발송은 차단한다.
- UI: ‘인증번호 *’ 라벨 → 코드/확인 → 별도 ‘수신 번호’ 요약 상자·번호 변경 → 발송 상태/재발송이다. 번호를 라벨 위치에서 제거했다. 좁은 폭/큰 글자는 세로 배치, 큰 글자 번호는 하이픈 구간 단위로 줄바꿈하고 전체 의미를 스크린리더에 제공한다. OTP autofill·수동 입력·현재 입력 포커스를 유지한다.
- 실패/수명/검증: 기존90초 발송 timeout은 SDK 준비부터 적용하며 실패·시간 초과에는 번호 입력/오류로 복귀한다. 늦은 세션·콜백/generation/autoDispose·재발송60초·서버 멱등복구는 유지한다. 실제 인증 확인의 SDK→ID token→서버 증명 경로는 그대로이며 실제 기기 지연은 미계측이다. Page/API/DB/native/새 route·analytics는 변경하지 않았다.
- 파일/검증/롤백: 기존 state/controller/widget와 fake·controller/화면 회귀·렌더러를 수정했다.136 pass·변경7파일 analyze 진단0·PNG24조건 확인. 기존 검토 PNG3개 갱신과 새 signup_sending.png의 역할/의존성/사용법, 상태/서버 근거는 [모바일 계획13절](PHONE_VERIFICATION_FLUTTER_PLAN.md#13-중복-확인-후-인증-입력-선표시수신-번호-요약-2026-11-22-adr-0102)을 따른다. 이번 변경분만 복구하며 이전 미커밋 작업은 보존한다. 아래 ADR-0101의 발송 후 높이 동일·번호 헤더 배치는 당시 UI다.

## 휴대폰 인증 입력 단계 교체 (2026-11-22, ADR-0101)

- 목적/Behavior change: 가입·변경번호 편집의 공용 PhoneVerificationSection가 전화번호 입력을 받아 발송 후 번호 요약/번호 변경·코드 입력/확인·재발송으로 교체한다. 기본 크기에서 발송 후 인증 영역 높이가 늘지 않음을 회귀로 확인했다. 좁은 폭/확대 글자는 코드·확인을 세로로 전환한다. 번호 편집만 열면 코드/세션을 보존하고 실제 변경은 기존 controller가 초기화한다. 6자리 전 확인 비활성, sending 프레임 생략에도 OTP 포커스, 서버 결과 복구 중 재발송 차단을 적용한다.
- Google 고지: 발송 전 전송·저장 요약은 유지하고 자세히에서 목적과 기존 정책 링크를 연다. 이 UI는 법정 동의 수집 구현이 아니다. Firebase 공식 안내의 사전 동의·미국 처리/보관과 개인정보 보호법 제17·22·28조의8을 대조했다. 후속 요청으로 로컬 privacy.html/PRIVACY_POLICY.md v1.2의2·3·6·7항에 Phone Auth 항목/목적·미국 처리·Firebase 공식 보관·거부 영향을 추가했다. 실제 계약·삭제 절차/이전 근거·필요 동의 기록은 별도 확정 대상이며 원격 게시 전이다. 이용약관으로 완전 이동하거나 법적 적합성 확보로 기록하지 않는다. [상세 검토·파일 사용](PHONE_VERIFICATION_FLUTTER_PLAN.md#12-인증-입력-ui-개선google-안내-이동-검토-2026-11-22-adr-0101)을 따른다.
- 범위/검증/롤백: Page의 전화번호 입력/포커스와 공용 widget·기존 회귀/렌더러·검토 PNG/문서만 변경한다. Route·analytics·Riverpod 상태 수명·SDK/API/DB/저장 권한은 그대로다. 회귀127 pass·렌더20조건·변경4파일 분석 진단0이며 실문자/실기기 VoiceOver는 미실행이다. 신규 제품 파일은 없고 검토 PNG의 역할/의존성/사용법은 위 상세 문서에 기록했다. 이번 UI·회귀/자료/문서 변경분만 복원하며 기존 미커밋 작업을 보존한다.

## Firebase Phone Auth 모바일 구현 (2026-11-21, ADR-0088·0089)

- 실기기 실패 진단(2026-11-21): 연결된 iPhone Debug에서 `requestCode → verificationFailed → phoneAuthError` 중단점을 통해 FirebaseAuthException의 code=`internal-error`, message=일반 내부 오류 안내, stackTrace=null을 확인했다. SMS 발송 요청 실패이며 SDK codeSent/번호 확인·서버 verify 성공으로 처리하지 않는다. 설치된 firebase_auth6.5.6의 iOS stream handler가 convertToFlutterError로 NSError를 변환하며 내부 underlying response를 전달하지 않아 Dart 오류만으로 상세 원인을 확정할 수 없다. 사용자가 이번 재현 후 Stage의 Spark 유지 상태를 재확인했다. 실문자에는 Cloud Billing 연결이 필수([공식 FAQ](https://firebase.google.com/docs/auth/faq-and-troubleshooting)); 현재 실문자 필수 조건 미충족은 확인된 차단 요인이다. 다만 underlying response를 확인하지 못해 internal-error의 원문을 BILLING_NOT_ENABLED로 단정하지 않는다. Stage Blaze 연결 후 실기기 전 구간 재검증이 필요하다. 진단 경과·제약은 WORKLOG 최상단을 따른다.
- 목적/상태: 가입 완료는 번호 인증 필수, 개인정보 편집은 진입 시 최신 GET 번호와 달라진 번호만 인증한다. **모바일·로컬 서버 구현 확인 및 앱 재시도 보완 완료, 서버 응답 보완/실문자 인수 전**이다. 후속 서버 완료 요청으로 clean HEAD f1664b7을 확인하고 실제 앱 HTTP↔로컬 Express/PostgreSQL 정상 흐름을 검증했다. 응답 유실 후 만료/취소 재시도 검토는 서버 요청서14절, 앱 보완(ADR-0090)은15절을 따른다. 원격 배포 완료를 가정하지 않으며 API 미제공 시 인증 필요한 저장을 차단한다. SENS + Redis OTP 계획은 대체 이력이다.
- Navigation: 기존 `AuthWrapper → ProfileSetupPage` 가입과 `SettingsPage → CupertinoPageRoute → ProfileSetupPage.edit` 편집을 유지한다. 로그인된 ShiftMate 사용자/JWT로 서버 challenge/verify를 호출하며 Firebase authState로 앱 계정을 선택하거나 라우팅하지 않는다. 새 화면/route·analytics 이벤트는 추가하지 않았다.
- 흐름: `Page → 화면별 autoDispose PhoneVerificationController → PhoneVerificationRepository(Dio) + FirebasePhoneAuthService → 서버 challenge → Firebase SMS/자동 credential 로그인 → getIdToken(true) → 서버 verify → 저장 증명 → 기존 AuthNotifier/Repository/DataSource → 프로필 API`. SDK 성공만으로 인증 완료/가입 처리하지 않는다. 서버 User.requires_profile_setup=false를 확인해야 가입 완료로 전환한다.
- 상태관리/수명: 입력 draft·최초 GET 스냅샷·사진/포커스는 Page, 번호/목적·challenge/verificationId·메모리 한정 증명/오류/단조 시계 기한은 화면 scope별 controller, 저장된 User는 authProvider가 소유한다. 초기 번호는 provider 생성 인자로 전달하여 initState 중 provider를 수정하지 않는다. 번호 변경은 증명을 폐기하고 원래 번호로 돌아와도 증명을 복원하지 않는다. 편집 최초 번호 복귀 시 번호를 생략한 타 필드 수정만 허용한다. native SDK 작업은 직렬화·세션 identity로 오래된 signOut/콜백의 새 세션 간섭을 막으며 성공·화면 dispose·로그아웃/탈퇴·앱 재실행에서 정리한다. 임시 토큰/코드는 영구 저장/로그에 남기지 않는다.
- API/오류: 앱 Bearer와 Idempotency-Key를 유지한다. challenge/verify는 전용 repository, 최종 프로필 JSON/multipart는 기존 datasource를 재사용한다. API DTO와 User domain entity를 분리하고 SDK/Dio 오류는 ApiException으로 매핑한다. 404/501은 준비 중 안내,429의 retry_after_seconds/Retry-After는 대기시간,401 갱신 뒤의 실제 재시도 오류는 보존한다. 동일 논리 요청 재시도는 키를 유지하고 입력/사진/증명 교체 시 키를 바꾼다. 서버 verify 응답 유실은 같은 ID token/key로 복구한다. 증명은 번호/목적/기한을 대조하고 최종 권한/일회성/최신 DB 검사는 서버 책임이다.
- challenge 재시도(ADR-0090): 만료·잘못된 응답 및 확정 HTTP4xx(408/425/429 제외)는 이전 발송 요청 키를 폐기해 다음 사용자 시도에서 새 UUID로 시작한다. 상태 없는 통신/불확실 실패·5xx·408/425/429는 같은 키를 유지하고 기존 Retry-After 대기를 지킨다. 실패 직후 자동 재발송/인증 완료는 하지 않는다. controller9개·가입 위젯2개 회귀를 추가해 전체 인증166개/변경3파일 분석을 확인했으며 새 제품 파일 없이 기존 controller/state·repository·UI 경계를 유지한다.
- UI/비동기: 기존 AppTheme·공통 프로필 카드/입력/하단 고정 버튼에 PhoneVerificationSection을 배치한다. Google 번호 전송·저장 안내, 발송·60초 재발송·6자리 단일 필드/OTP autofill·자동 인증·inline 오류/수동 재시도·완료를 표시한다. SDK 자동 읽기60초와 코드 만료를 구분하며 자동 읽기 종료 후 수동 인증을 허용한다. 편집 GET 로딩/실패·재시도 동안 저장을 막는다. 가입과 변경번호는 증명 전 저장 비활성, 미변경 번호/레거시 번호의 타 필드 부분 저장은 유지한다.
- 폴더/신규 파일 역할·의존성·사용 예: auth의 `application/`은 controller/state, `data/models/`는 wire DTO, `data/repositories/`는 전용 Dio 계약, `data/services/`는 SDK 경계, `presentation/widgets/`는 공통 인증 UI다. 기존 auth 전체 이동/UseCase 계층 신설은 하지 않는다. 신규 파일별 경로·역할·의존성·사용 예는 [모바일 계획11절](PHONE_VERIFICATION_FLUTTER_PLAN.md#11-모바일-구현-결과-2026-11-21)에 기록했다. 테스트 helper·SDK/HTTP/controller 테스트·iOS 스크립트/단위 검증·화면 렌더러도 포함한다.
- Firebase/native: firebase_auth6.5.6을 정확히 고정했다. 기존 core4.12.1·messaging16.4.3·Firebase iOS12.15.0과 이전 lock 버전은 유지한다. 공통 FirebaseInitializer가 옵션 환경을 검증하고 FCM/Phone이 재사용한다. iOS 빌드 단계가 선택 환경의 App ID로 빌드 산출물 Info.plist에 Firebase Auth callback URL scheme만 추가한다. 기존 OAuth/FCM/UIScene 설정을 보존하며 SDK의 SceneDelegate callback 지원을 사용한다. 서버/DB/Redis·호환 번호1·앱 버전6은 이번 인증 작업으로 변경하지 않는다.
- 콘솔/서버 의존성: 사용자 제공 기록상 Stage shift-mate-stage / 운영 shift-mate-b9e32 모두 Phone 활성·KR만 허용, Spark, Android SHA 미등록, Stage 개발 APNs·운영 개발/프로덕션 APNs 등록이다. 이는 이번 직접 콘솔 검증 결과가 아니다. 서버 Admin/증명/프로필 강제의 로컬 구현은 확인했으나 예외2건·대상 DB migration/secret/ADC/IAM·배포, Blaze·서명 지문·Stage APNs/실문자 인수가 남아 있다. [콘솔 가이드](FIREBASE_PHONE_AUTH_CONSOLE_SETUP.md)·[서버 요청서](PHONE_VERIFICATION_SERVER_HANDOFF.md)를 따른다.
- Breaking/Behavior change·롤백: 가입/변경번호 인증과 편집 최신 GET이 필수다. 서버 선구현 → Stage 양측 실기기 인수 → 대응 앱 제공 → 구버전 대응/서버 강제 순서다. 현재 구현을 기존 서버에 연결하면 인증 필요한 저장이 준비 중 안내로 차단된다. 이번 인증 관련 소스/lock/native/문서 diff만 복구하고 pub get/pod install/재빌드하면 코드 롤백되며 기존 미커밋 UI/출시 변경은 보존한다. 서버 강제 이후에는 인증 검사를 해제하거나 무인증 앱으로 단순 복귀하지 않고 대응 수정판을 제공한다.
- 검증/한계: 실제 실행한 자동 테스트·정적 분석·iOS/Android Debug 빌드·렌더 결과와 명령/로그는 WORKLOG 최상단을 따른다. 플랫폼 빌드 성공은 실기기 SMS·APNs/reCAPTCHA·Play Integrity·서버 Admin/DB 인수 성공을 의미하지 않는다. 실제 결제/콘솔/서버/배포·실문자·정책/동의 법무 인수는 수행하지 않았다.

## 심사 제출용 App Store 빌드6 생성 (2026-11-16)

- 사용자 요청으로 최신 작업 트리의 UIScene 수정·세로 방향·네이버 SDK5.2.1·가입 UI를 포함한1.0.0(6)을 생성했다. `pubspec.yaml`은1.0.0+6, API 호환 번호는1이다. 이전 빌드5의 Archive/IPA는 해시/버전 확인 후 `build/ios/releases/1.0.0-5/`에 보존했다. 아래 기존 IPA5/새 Archive 필요 기록은 이 생성 이전의 이력이다.
- 실행/역할/의존성/사용 예: `flutter build ipa --release --no-pub --dart-define-from-file=.env --build-name=1.0.0 --build-number=6 --export-method=app-store`. 기존 Flutter3.38.5/Dart3.10.4·Xcode27.1·lock·운영 .env·Apple 서명 환경에 의존한다. `build/ios/archive/Runner.xcarchive`는 Release 앱·Runner/App dSYM이며 Xcode 검증/배포에 사용한다. `build/ios/ipa/ShiftMate.ipa`는 Apple Distribution 서명 App Store 제출 파일로 Transporter에 전달한다. 같은 폴더의 ExportOptions.plist는 재내보내기 설정, DistributionSummary.plist/Packaging.log는 로컬 패키징 진단 자료이며 커밋하지 않는다.
- 결과: Archive44.0초·IPA60.4초 성공, IPA24,731,032bytes·SHA-256 `dd5554bba77dd33411673d6eefb2a48ec53640a2232dab5ef69409a4476e0e3e`. ZIP/서명/profile·운영 API/Firebase/OAuth·production APNs/Apple 로그인·URL scheme·단일 FlutterSceneDelegate·portrait/전체화면 호환·SDK5.2.1·버전6·dSYM 일치를 검증했다. 기존 LaunchImage placeholder 경고1건 유지. 임시 검증 스크립트/로그 역할과 결과는 WORKLOG를 따른다.
- 영향/한계/롤백: 빌드 번호·출시 문서만 이번에 수정했다. 새 기능/설계·서버/환경/lock 변경은 없다. 업로드/심사 재제출/새 IPA 실기기 인수는 미수행이다. 앞선 개발 서명 iPad6 실행 결과와 구분한다. 이번 버전/문서 diff를 복구하고 신규 산출물을 제거하면 롤백되며 보존한 빌드5와 기존 사용자 수정은 유지한다.

## 회원가입·개인정보 편집 입력 UI 통합 (2026-11-16, ADR-0086)

- 목적/Behavior change: 사용자 요청으로 가입의 이전 행 형태 입력을 제거하고 개인정보 편집 디자인을 재사용한다. `ProfileSetupPage`의 가입/편집이 사진·이름 요약 → 기본 정보(이름·휴대폰) → 선택 근무 정보(직종·소속/부서) → 읽기 전용 이메일 → 고정 버튼을 같은 위젯으로 표시한다. 두 모드 모두 직종·회사 입력의 placeholder는 null이며 외부 라벨·선택 표시를 유지한다. 카드 반경16·입력 반경12/최소52·최대 너비480·여백/타이포는 기존 편집 디자인과 같다.
- 모드별 동작: 가입은 `프로필 설정`/`저장하고 시작하기`와 선택 정보 추후 추가 안내·개인정보 안내를 표시한다. 가입 버튼은 기존처럼 변경 여부와 무관하게 활성화되고 제출 시 필수 검증한다. 편집의 변경 감지·이탈 확인·포커스 이탈 검증·첫 오류 이동·실패 재시도는 유지한다. 가입도 공통 입력의 포커스 테두리·다음 필드 이동·실시간 이름 요약을 사용하고 사진 선택/저장 중 입력·이탈을 막는다.
- 흐름/범위: `AuthWrapper.requires_profile_setup → ProfileSetupPage → AuthNotifier.completeProfileSetup → 기존 Repository/DataSource → POST /auth/profile/complete`; 설정의 `ProfileSetupPage.edit → updateProfile → POST /auth/profile`은 유지한다. 편집의 부분 전송/미변경 전화 예외/선택값 삭제·가입의 기기 타임존·사진 제한도 유지한다. UI state는 화면이 소유하고 controller/focus/scroll을 dispose한다. authProvider 수명·서버/DB·권한·analytics·환경변수·의존성 변경은 없다.
- 파일 역할/의존성/사용 예: 기존 `profile_setup_page.dart`의 `_buildIdentity`/`_buildSection`/`_buildAccount`/`_buildBottomAction`/`_ProfileField`가 AppTheme·Cupertino를 사용해 공통 UI를 구성한다. 기존 테스트 식별자 `profile_edit_*`는 호환을 위해 공통 카드에서도 유지한다. 기존 `profile_setup_page_test.dart`는 두 모드의 카드/입력·placeholder 부재와 가입/편집 저장 회귀를 확인한다. 새 영구 파일은 없다. `flutter test --no-pub test/features/auth --dart-define=KAKAO_NATIVE_APP_KEY_STAGE=test-stage-key`로 검증한다.
- 검증/한계/롤백: 인증125개 통과, 수정 Dart2파일 분석 진단0·포맷 변경0·diff 검사 통과. 기존 편집 렌더러를 임시 확장해 가입/편집 각14조건(320/375/390px·가로·태블릿·글자2배·동작 줄이기·모의 키보드·스크롤)을 검증했다. `/private/tmp/profile_input_20261116/render_test.dart`는 기존 렌더러/Flutter test·번들 폰트·모의 repository에 의존하며 `flutter test --no-pub /private/tmp/profile_input_20261116/render_test.dart`로 signup/edit의 PNG28개와 measurements.json2개를 만든다. 실제 OS 사진/키보드·실서버·스크린리더는 이번에 인수하지 않았다. 기존 앱 라이트 테마 범위이며 다크 모드 도입은 포함하지 않는다. 이번 화면·회귀·문서 diff만 되돌리면 롤백된다.

## 작업별 커밋 정리·검증·푸시 (2026-11-16)

- 사용자 요청으로 누적 변경을 그룹 nullable·피커·일정 편집/삭제/캘린더 배치·색상/헤더·친구/그룹 탐색·설정·웹 정책·Google 탈퇴·출시 빌드·UIScene·방향 설정·네이버 오류·SDK·로컬 API의14개 커밋으로 분리했다. 원격의 기존 Google 전화번호850e45d를 보존하며 각 작업에 관련 컨텍스트·ADR·일지를 함께 넣었다. 이 최종 기록과 기존 정책 설명 정합성은 후속 문서 커밋으로 보존한다.
- 검증: 전체 Flutter559 pass/기존 skip1, 실제 그룹 API/P1 활성 회귀45 pass, 분석 error/warning0·기존 미변경 naming info26건, Dart72개 포맷 변경0건·측정JSON9개/PNG232개 기본 구조·diff 검사 통과. 초기 코드/테스트/native/package 변경 보존을 patch check로 확인했다. vendor 원본의 줄 끝 공백만 정리한 예외와 출처는 ADR-0085/내부 README를 따른다.
- 푸시/영향:14개 작업 커밋을 origin/develop에 일반 push했고4d5edf1에서 로컬/원격 일치를 확인했다. 최종 문서 커밋도 같은 브랜치에 추가 push한다. 새 기능 구현·서버/스토어 배포·main 병합·실기기/Release 재빌드는 이번 작업에 없다. 최종 커밋과 상세 명령/한계는 WORKLOG를 따른다.
- 역할/사용 예/롤백: 이번 신규 영구 파일은 없으며 기존 PROJECT_CONTEXT·WORKLOG의 정합성만 갱신한다. 임시 분리 스크립트/로그/원본 patch는 /private/tmp/shiftmate-commit-split-20261116에 있으며 Git/Python3·기존 Flutter SDK에 의존한다. 일반 검증 명령은 WORKLOG를 따르며 이 기록을 근거로 작업 커밋을 선택해 git revert한다.

## 네이버 탈퇴 후 반복 재가입의 네이티브 SDK 수정 (2026-11-16, ADR-0085)

- 실제 재현: 사용자 탈퇴 성공 확인 후 NaverLoginService55행에서 sdk_status=error/Access Token 없음/Code=-1005/네이버 token endpoint를 확인했다. 이번 실패는 Repository126행의 SDK await에서 발생해 서버 로그인129행 이전이다. 서버 삭제 대기409와 이 SDK 실패를 구분한다.
- 공식 근거: 네이버 공식 issue6과5.2.0 릴리스는 네이버앱 복귀 직후 -1005를 다룬다. 기존iOS SDK5.1.0→수정포함5.2.1로 고정한다. plugin4.0.0이Flutter>=3.44를 요구하므로 Flutter3.38.5에서 공식3.0.4의 Dart/Android/Swift bridge를 보존한 path dependency를 사용한다. 앱의 기존 최소iOS15와 일치한다.
- 새 third_party/naver_login_flutter의 역할/의존성/사용 예는 내부 README.shiftmate.md에 기록한다. lib/**는Dart API/MethodChannel/DTO, ios/**는 podspec/SPM/Swift bridge·privacy manifest, android/**는 기존 Gradle/R8/manifest/Kotlin bridge, bin/**는 기존 선택 설정CLI, LICENSE/pubspec/analysis_options/.gitignore는 배포 출처·로컬 패키지/분석/생성물 제외다. 정리 전 원본 소스21개 동일 확인. 커밋 정리 과정에서 Android Gradle·Swift 3파일의 줄 끝 공백14곳만 제거했으며 줄 끝 공백을 제외한 원본 소스는 동일하다. iOS15/SDK5.2.1 및 메타데이터 변경 외 동작 수정은 없다. 원본 샘플·standalone Gradle wrapper·Android 테스트는 앱 빌드 대상이 아니어서 제외했다. native framework/credential은 저장소에 넣지 않는다.
- 사용: `flutter pub get`, `cd ios && pod update NidThirdPartyLogin naver_login_flutter`, 기존 방식의 전체 iOS build/설치. Dart 호출은 기존 FlutterNaverLogin.logIn을 유지한다. 오류 안내는ADR-0084 그대로이며 자동 인증 반복·서버/DB/탈퇴 worker·Flutter SDK/환경·화면을 변경하지 않는다. 의존성 변경은 네이버 path/Pod lock에 한정한다.
- 검증 완료: 인증125개·전체 analyze error/warning0(기존 naming info26개)·실제 iOS Debug build 및 앱의 SDK5.2.1/iOS15를 확인했다. 같은 iPhone의 새 로컬 디버그 앱 실행 후 사용자가 재가입 문제 해결을 확인했다. 다른 기기/여러 회차/Release·스토어 배포는 별도다. 상세 경과는 WORKLOG를 따른다.
- 상태/롤백:  구현/모의 테스트 통과를 실제 재가입 성공으로 표현하지 않는다. 이전 hosted3.0.4와 lock/Nid5.1.0을 복구하고 전체 rebuild하면 롤백되며 기존 -1005도 돌아올 수 있다. 향후 Flutter>=3.44 업그레이드 때 공식 플러그인으로 복귀한다.

## 네이버 재가입 SDK 네트워크 오류 처리 (2026-11-16, ADR-0084)

- 사용자 캡처는 nid.naver.com/oauth2.0/token의 NSURLErrorDomain -1005 연결 유실이다. 서버409와 발생 경계가 다르다. 설치 naver_login_flutter3.0.4/NidThirdPartyLogin5.1.0의 native requestLogin 실패→error.localizedDescription→errorMessage→Dart service→Repository→AuthNotifier→LoginPage 오류 다이얼로그 경로를 직접 확인했다. -1005는 진행 중 연결 유실이라는 Apple QA1941 설명과 일치한다. 네트워크가 끊긴 이유·탈퇴와의 인과관계는 캡처만으로 확정하지 않는다.
- **Behavior change**: 기존 NaverLoginService는 SDK error 결과/PlatformException을 공통 ApiException으로 변환한다. 네트워크는 NAVER_NETWORK_ERROR와 “네이버에 연결할 수 없습니다. 네트워크 상태를 확인한 후 다시 시도해주세요.”, 취소는 NAVER_LOGIN_CANCELLED, 빈 토큰은 NAVER_TOKEN_UNAVAILABLE, 기타 오류는 NAVER_LOGIN_FAILED다. SDK 진단 문자열/URL/token 원문을 UI로 전달하지 않는다. 로그인 실패 시 기존 Provider/페이지가 로딩을 해제하고 수동 재시도를 허용한다.
- 흐름/범위: 로그인 SDK 경계의 오류만 수정하며 성공 token 교환→서버409/프로필 분기·라우트/권한·Riverpod 상태 수명·Dio/interceptor·가입/탈퇴 정책은 유지한다. 새로운 자동 인증/토큰 교환 재시도·로그아웃/연결 해제·SDK/lock/native 설정/의존성/env 변경은 없다. 오류 원문을 저장하거나 새 로그로 출력하지 않는다.
- 파일 역할/사용 예: 기존 lib/features/auth/data/services/naver_login_service.dart가 ApiException에 의존해 SDK 실패를 분류한다. 기존 naver_login_service_test.dart는 SDK 결과/PlatformException 주입, login_page_test.dart는 MethodChannel→실제 서비스→Provider→다이얼로그의 원문 비노출·로딩 해제·수동 재시도를 검증한다. `flutter test test/features/auth`로 실행한다. 새 영구 파일은 없다.
- 검증/롤백: 수정 전 실제 서비스에 동일 문자열을 주입해 원문 전달을 확인했다. 결과/실행 한계는 WORKLOG를 따른다. 원문 비노출·안내 개선과 실제 네트워크 원인 해결/실계정 재가입 성공은 구분한다. 이번 서비스·회귀·문서 diff만 되돌리며 이전 Google/네이티브/배포/기타 미커밋 작업은 보존한다. 앱 재실행/빌드에 수정 소스를 반영해야 한다.

## iPhone·iPad 세로 방향 고정 (2026-11-16, ADR-0083)

- 사용자 확정/Behavior change: iPhone과 iPad 모두 portrait만 지원한다. 기존 `ios/Runner/Info.plist`의 UISupportedInterfaceOrientations와UISupportedInterfaceOrientations~ipad를 UIInterfaceOrientationPortrait 한 개로 제한하고 UIRequiresFullScreen=true를 추가했다. landscape·upside-down을 제거했다. 기존 UIApplicationSceneManifest/FlutterSceneDelegate·기기군[1]·최소iOS15·Dart route/state/API/Android·SDK/lock은 유지한다.
- 창 동작: 최신OS의 resizable 환경에서 orientation 배열만으로 고정 창 크기를 보장할 수 없으므로 Apple 공식 호환 설정을 사용한다. UIRequiresFullScreen은deprecated이며 iOS27에서는 방향을 존중하는discrete resize 방식이고 창 손잡이/resize 자체의 완전 차단이 아니다. 이전iPad 멀티태스킹 제한과 미래OS 지원 변화는 ADR-0083의 재평가 대상이다.
- 검증: Release AOT 빌드6 재빌드(17.5초)·서명·bundle의두 방향 배열/scene/profile·plist lint/공백 검사 통과. 연결된 iPadOS26.5.2에 업데이트 설치/실행 후 사용자가 가로 resize에서도 세로 유지됨을 확인했고 캡처의 세로 로그인 UI/PID717도 확인했다. iPhone 실제 회전 및 심사OS27.3 실물resize는 이번에 수행하지 않았다. 앞선 로그인/세션 복원 기록과 이번 방향 검증을 구분한다.
- 파일 역할/의존성/사용 예: 기존Info.plist가 네이티브 방향/호환 모드를 선언한다. 새 영구 파일은 없다. 동일 `.env`/개발 서명의 `build/ios/Release-iphoneos/Runner.app`을 기존USB 절의 devicectl install/launch 명령으로 재현한다. `/private/tmp/shiftmate_portrait_20261116/`의 설정/앱 백업·빌드/설치/실행검증·캡처 역할은 WORKLOG를 따른다. 개인정보가 있을 수 있는 기기 자료는Git에 추가하지 않는다.
- 배포/롤백: pubspec은5, 로컬USB 앱만CLI override6이다. 기존 App Store IPA/Archive는수정전5이므로 재제출용 새 Archive/IPA가 필요하다. 이번orientation 배열/UIRequiresFullScreen만 변경 전값으로 복원하면 롤백된다. UIScene 크래시 수정과 사용자 데이터는 유지한다.

## USB iPad Release 실행 확인 (2026-11-16)

- 사용자 요청에 따라 개발자 모드를 켠 iPad Pro12.9형5세대 / iPadOS26.5.2에 현재 UIScene 수정본을 개발 서명의 Release AOT 1.0.0(6)으로 설치했다. CLI 빌드 번호만6이며 pubspec은1.0.0+5, 기존 App Store Archive/IPA는 빌드5 그대로다. **현재 기존 IPA를 다시 업로드하면 UIScene 수정본이 아니다.** 재제출용 새 Archive/IPA 생성이 필요하다.
- 동작 확인: 앱 시작→사용자 직접 네이버 인증→캘린더 표시→devicectl 완전 종료/새 프로세스 재실행→로그인 상태와 실제 캘린더 복원을 확인했다. 첫PID571, 재실행PID668이며 캡처/기기 앱 목록으로 설치 버전6을 확인했다. 앱/서버 데이터 삭제와 소스/SDK/lock·기기군 변경은 없다.
- 빌드/설치 규칙: 기존 `.env`의 운영 define으로 `flutter build ios --release --no-pub --dart-define-from-file=.env --build-name=1.0.0 --build-number=6` 실행 후, 신규 iPad가 빠진 일반 개발 profile을 대상UDID의 `xcodebuild build ... -destination 'id=<UDID>' -allowProvisioningUpdates -allowProvisioningDeviceRegistration`로 갱신했다. 검증한 `build/ios/Release-iphoneos/Runner.app`만 devicectl로 설치한다. 단일FlutterSceneDelegate·AOT instruction·서명/profile 기기 포함·기존 Archive/IPA 보존을 확인했다.
- 산출물 역할/의존성/사용 예: 위 Runner.app은USB 실기기용 개발 서명 AOT 앱이며 현재 소스·.env define·Xcode 개발 profile에 의존한다. `xcrun devicectl device install app --device <UDID> build/ios/Release-iphoneos/Runner.app`, 이어 `device process launch --device <UDID> --terminate-existing com.hspark.shiftmate`로 재현한다. 로컬 `/private/tmp/shiftmate_ipad_release_20261116/`의 빌드 로그·검증/설치/실행JSON·재실행 캡처 역할은 WORKLOG를 따른다. 계정/기기 진단 자료는 Git에 추가하지 않는다.
- 한계/롤백: 개발 서명이므로 APNs는development며 App Store Distribution과 다르다. 심사OS27.3 실기기·나머지OAuth·푸시·홈 복귀·새IPA/업로드/재제출은 미완료다. 기존iOS27.0 시뮬레이터 결과와 이번26.5.2 실물 결과를 구분한다. 설계 변경/신규 영구 소스 파일은 없다. 이번 로컬build6/문서만 제거하면 작업 롤백되며 소스와 사용자 데이터는 유지한다. 기기 앱 복원이 필요하면 이전 개발 서명 앱을 재설치한다.

## 빌드 5 실행 크래시 원인과 UIScene 전환 (2026-11-16, ADR-0082)

- 원본 근거: 사용자가 제공한 Downloads의 `crashlog-7C82B0B2-7971-4881-86D0-C4B22FD5FBD1.ips`와 `crashlog-31BF3142-134C-459B-8D43-0F43E155D995.ips`는1.0.0(5)/iPad15,3/iPhone OS27.3 Beta(24C5037i)다. 두 건 모두 main thread의 `___UIApplicationEvaluateRuntimeIssueForNoSceneLifecycleAdoption_block_invoke`에서 EXC_BREAKPOINT/SIGTRAP이며 Runner UUID는 보관 Archive와 일치한다. 원본은 읽기 전용으로 유지한다. 아래 로그 미확보 절은 첨부 전의1차 조사 이력이다.
- 심볼리케이션: Xcode CrashSymbolicator.py와 기존dSYMs로 두 보고서의 Runner 프레임을 AppDelegate.main까지 복원했다. `UIKitCore +3526812` 시스템 프레임1곳은 해당OS 심볼이 없어 남았으며 완전 심볼리케이션이라고 표시하지 않는다. 크래시 최상단 검사 함수는 원본부터 식별된다. Dart App.framework가 로드되기 전 네이티브 시작 단계에서 종료되었다.
- 재현: 수정 전 네이티브 앱을iOS27.0/iPad Air11-inch(M4) 시뮬레이터에서 실행해 `Application failed to launch: UIScene life cycle is required for apps built with this SDK`를 확인했다. 실제 심사27.3/M3 기기와는 구분한다.
- **Behavior change**: `Info.plist`의 UIApplicationSceneManifest → 단일 UIWindowScene / FlutterSceneDelegate / Main storyboard → implicit Flutter engine → AppDelegate.didInitializeImplicitFlutterEngine(engine_bridge) → GeneratedPluginRegistrant → 기존 Dart main 순서로 시작한다. Flutter3.38.5 내장 API와 공식 migration을 사용한다. FlutterAppDelegate.super의 앱 이벤트 전달은 유지한다. 기기군[1]·최소iOS15·SDK/lock/env/버전·Dart route/provider/API/DB 변경은 없다.
- 파일 역할/의존성/사용 예: 기존 `ios/Runner/Info.plist`는UIKit Scene 설정, `ios/Runner/AppDelegate.swift`는엔진 생성 후 플러그인 등록을 담당한다. 별도SceneDelegate/영구 신규 파일은 없다. 기존 `ios/RunnerTests/RunnerTests.swift`의 자리표시자 테스트를 실제 UIWindowScene·FlutterViewController·주요8개 플러그인 등록 검사로 교체했다. `xcodebuild test -workspace ios/Runner.xcworkspace -scheme Runner -destination 'platform=iOS Simulator,id=<UDID>' -only-testing:RunnerTests`로 실행한다. define/빌드 경로는 기존iOS 실행 규칙에 맞춘다.
- callback 검토: 설치된 네이버/Google 플러그인은addSceneDelegate로등록한다. Kakao의기존AppDelegate openURL은Flutter3.38.5 엔진의sceneFallbackOpenURLContexts가 전달한다. 수동중복 전달/패키지수정은 추가하지 않았다. 실제OAuth/알림/복귀 인수는 별도로 남는다.
- 검증: 동일 iOS27.0 iPad 시뮬레이터의 수정 후 네이티브 테스트 1개(실제 Scene/엔진과 8개 플러그인 등록) / 0 failures, Dart 시작과 version-policy 응답200을 확인했다. 관련 Flutter 시작/푸시/공휴일/업데이트 회귀 16 pass, Info.plist lint·코드/문서 공백 검사 통과. 최초 홈 화면 캡처는 앱 화면 검증 증거로 사용하지 않는다. 전체 명령/자료와 디스크 부족 중 임시 빌드 캐시 정리 이력은 WORKLOG를 따른다.
- 배포/롤백: 심사 OS27.3 Release 실기기·실계정 로그인/푸시·새 IPA/업로드/재제출은 아직 미완료다. 기존 빌드5 Archive/IPA를 보존한다. 이번 AppDelegate/scene manifest/네이티브 테스트·문서만 되돌릴 수 있으나 원래 크래시도 재발한다.

## 빌드 5 App Review 실행 크래시 통지 (2026-11-16)

- 사용자 전달 심사 메시지: 제출 ID `b445e709-c2ae-4c17-ba7d-f3f476305e13`, 버전1.0(5), iPad Air 11-inch(M3) / iPadOS27.3에서 실행 직후 크래시로 Guideline2.1(a) 검토 불가. 포털을 직접 조회한 결과는 아니다. 아래11-14의 패키징 검증 통과는 실행 크래시 해결을 의미하지 않는다.
- 로컬 근거: 보관 Archive의1.0.0(5)·SDK27.1·최소iOS15·UIDeviceFamily=[1], IPA24,755,597bytes·기존SHA-256 일치·flutter_assets/.env 존재를 다시 확인했다. Runner UUID=`F20B9F47-6145-3218-92C9-D9CCB7DFAB87`, App UUID=`1A05136D-860B-3261-844C-163EFEBACF84`이며 각 바이너리와 기존dSYM이 일치한다. 역할/의존성/사용 예는 아래 빌드5 절과 동일하다. 해당 Archive를 보존하고 원본 심사 로그의UUID와 대조해야 한다.
- 조사 범위/한계: AppDelegate의 플러그인 등록과main의env→Kakao→locale/timezone→공휴일 캐시→Firebase→runApp 경로를 읽었다. 대화에 원본 로그가 없고 작업 폴더 전체의.ips/.crash 검색 결과도0건이다. 종료 스택·예외·원인은 미확정이며 코드/설정/버전은 변경하지 않았다. 로컬 기기 목록에 심사OS27.3은 없으며 이번에 앱 실행·실기기 설치·심볼리케이션은 수행하지 않았다.
- 후속: 원본 로그 확보→UUID 대조/심볼리케이션→재현/수정→iPad 호환 실행을 포함한Release 실기기 확인→새 빌드 제출. ADR-0030의iPhone 전용은iPad 호환 실행 차단을 뜻하지 않는다. 설계/정책 변경과 신규 파일은 없으며 롤백은 이번 조사 문서 추가분만 제거한다.

## 심사 재제출용 iOS 빌드 5 (2026-11-14)

- 사용자 요청으로 현재 작업 트리의 기존 미커밋 변경을 포함한 App Store용 1.0.0(5)를 생성했다. 현재 `pubspec.yaml`은 `1.0.0+5`, Release API 호환 번호는 기존 `1`이다. 빌드 번호 증가 외 이번 작업의 앱 기능/설계 변경은 없고 새 ADR은 추가하지 않는다. 아래 빌드 4 절은 당시 이력이다.
- 실행: `flutter build ipa --release --no-pub --dart-define-from-file=.env --build-name=1.0.0 --build-number=5 --export-method=app-store`. Flutter3.38.5/Dart3.10.4·Xcode27.1/iOS SDK27.1·기존 lock/native 설정을 사용했다. Release 운영 API·Production Firebase/OAuth 및 기존 그룹/Apple 활성화 define을 확인했다. 서버 배포 상태/실계정 인수를 새로 검증한 것은 아니다.
- 산출물 역할/의존성/사용 예: `build/ios/archive/Runner.xcarchive`는 Release 앱·Runner/App dSYM·메타데이터이며 Xcode Validate/배포에 사용한다. `build/ios/ipa/ShiftMate.ipa`는 위 Archive와 App Store provisioning에 의존하는 Apple Distribution 서명 IPA로 Transporter 업로드에 사용한다. `ExportOptions.plist`는 재내보내기 설정, `DistributionSummary.plist`/`Packaging.log`는 로컬 패키징 진단 자료다. 비밀값이 있을 수 있는 진단 파일과 환경·빌드 산출물은 커밋하지 않는다. 기존 빌드4의 동일 산출물은 `build/ios/releases/1.0.0-4/ipa/`·`Runner.xcarchive`에 보존했다.
- 검증: 전체 테스트551 pass·기존 skip1, 전체 analyze error/warning0·미변경4파일의 기존 naming info26건. IPA ZIP CRC·deep/strict 배포 서명·App Store profile·production APNs/Apple 로그인·URL scheme 치환·운영 API/Firebase/OAuth·Stage/로컬 API 부재·1.0.0(5)/Bundle ID/iPhone전용/iOS15/SDK27.1 검증을 통과했다. IPA 24,755,597bytes, SHA-256 `23d38e5dbf81bd4a268785f5608c46d81d7d9d92588d8c05fc7642caa2295204`. 기존 기본 LaunchImage placeholder 안내1건은 유지한다.
- 상태/영향/롤백: 로컬 빌드 생성/검증 완료이며 업로드·Connect 처리/빌드 선택·심사 재제출·실기기 인수는 수행하지 않았다. 기존 빌드4 포털 상태도 재조회하지 않았다. 이번 버전5·문서 추가분만 되돌리고 새 산출물을 제거하면 롤백된다. 기존 미커밋 소스와 보존한 빌드4는 유지한다.


## Google 사진 수집 중단·선택 전화번호 (2026-11-13)

- **Behavior change / ADR-0081**: GoogleLoginService는 ID Token과 선택 전화번호 access token을 GoogleLoginCredential로 반환한다. NativeGoogleSignInSdk는 authenticate 계정의 authorizationClient에서 기본 OIDC/user.phonenumbers.read 승인을 확인하고 필요하면 동의를 요청한다. 기본 인증 취소는 기존 취소, 선택 동의 취소/권한 오류·미지원은 access_token=null로 기본 로그인을 유지한다.
- 흐름: 로그인 탭 → SDK 인증/선택 동의 → Repository → AuthRemoteDataSource.loginWithGoogleIdToken(id_token, google_access_token: ...) → 기존 /auth/google/token → 서버의 userinfo.sub 대조/People API PROFILE phoneNumbers → User.phone → 기존 ProfileSetupPage 미리 채움이다. SDK 사진을 읽거나 서버에 전달하지 않으며 신규 서버 사진은 null이다. 기존/업로드 사진과 기존 번호는 보존한다.
- 상태/UX: Google 토큰은 교환 요청까지 메모리에만 두고 앱 JWT만 저장한다. 로그아웃/해제 시 SDK 계정 참조를 지운다. 선택 정보가 없으면 기존 직접 입력·null 사진 기본 아바타를 사용한다. route/접근권한·Riverpod 수명·공용 위젯/테마·로딩/오류 화면은 변경하지 않는다. 서버401/409는 기존 ApiException 처리와 실패 시 Google 로컬 세션 정리를 따른다.
- 파일 역할/의존성/사용 예: 기존 google_login_service.dart의 GoogleLoginCredential·authorizePhoneAccessToken, auth_repository_impl.dart의 credential 전달, auth_remote_datasource.dart의 선택 body 필드와 기존3개 테스트/가입 위젯 회귀를 수정했다. 고정 google_sign_in7.2.0·기존 Dio/User 모델을 사용하며 새 파일/패키지/앱 env/DB migration은 없다. 실제 body는 `{id_token, access_token?}`이며 구형 ID Token 전용 요청도 지원한다.
- 계약·배포/롤백: `_docs/GOOGLE_SIGN_IN_SERVER_GUIDE.md`의 현행 절과 인접 서버 가이드 상단을 따른다. 서버를 먼저 배포한 뒤 앱을 재빌드한다. 실제 Google iOS/Android 동의·번호 수신/취소·가입·로그아웃/탈퇴는 Stage 인수 대상이다. 최종 WORKLOG의 로컬 검증과 구분한다. rollback은 이번 Google 변경만 복구하고 기존 미커밋 변경·사용자 번호/사진을 유지한다.

## Google 회원 탈퇴 iOS HTTP 400 보완 (2026-11-13)

- 확인된 경로: SettingsPage → AuthNotifier → AuthRepositoryImpl의 Google disconnect → Naver disconnect → 서버 DELETE. 기존 Google SDK 예외는 서버 요청 전 전파되고 AuthNotifier가 toString으로 원문을 표시한다. 보관한 실제 수정 전 서비스에 제보와 같은 PlatformException을 주입해 원문 전파를 재현한다. 캡처만으로 실제 Google 응답 body·토큰 만료/폐기 여부는 확정할 수 없다.
- SDK 근거: 고정 google_sign_in7.2.0/google_sign_in_ios6.3.0 및 설치된 GIDSignIn.m의 disconnect는 현재/키체인 토큰으로 revoke하고 선행 갱신하지 않는다. attemptLightweightAuthentication은 iOS restorePreviousSignIn으로 이어져 필요 시 토큰을 갱신한다. Google 공식 [세션 복원](https://developers.google.com/identity/sign-in/ios/sign-in)·[연결 해제](https://developers.google.com/identity/sign-in/ios/disconnect) 문서도 함께 확인했다. 사용자 기기의 원격 token 상태를 직접 조회하지 않았다.
- **Behavior change / ADR-0080**: iOS는 연결 해제 직전 SDK 세션을 복원·갱신하고 계정 ID가 서버 User.google_id와 같은지 확인한다. 세션 부재/계정 불일치 또는 원시 com.google.HTTPStatus: 400은 새 GoogleAccountDeletionReauthenticationRequiredException → reauthentication_required → 기존 다시 로그인 alert로 연결한다. Android는 기존 직접 disconnect를 유지한다. SDK 복원으로 앱 JWT auth_time을 새로 만들거나 서버 최근 로그인 조건을 우회하지 않는다.
- 에러/UX: PlatformException·GoogleSignInException은 GoogleLoginUnavailableException의 사용자용 메시지로 변환한다. 탈퇴의 예상 밖 오류도 고정 한국어 문구로 표시한다. 서버 ApiException 메시지/request_id 처리·202/401/진행 중 세션 정리·계정 Provider 수명·확인/취소/재로그인 후 재확인은 유지한다. 실패를 외부 연결 해제 성공으로 처리하지 않는다. 서버 설계의 내부 삭제/외부 해제 분리와 FE ADR-0021의 선행 해제 조건 차이는 기존 PRIVACY_FE_CONTRACT_PROPOSAL의 미합의 영역이며 이번에 사전 해제 우회 정책을 새로 만들지 않았다.
- 파일 역할/의존성/사용 예: 기존 google_login_service.dart의 SDK 경계에 restoreAccountId()를 추가하고 disconnect(expected_google_id: user.google_id!)로 호출한다. 기존 repository는 서버 프로필 ID를 주입하며 AuthNotifier는 타입을 UI 결과로 매핑한다. 신규 영구 파일/패키지·공용 위젯/테마/라우트/analytics·서버 API/DB/env 변경은 없다. 기존 서비스/저장소/provider/설정 테스트에 만료 모의 세션·다른 계정·400·오류 비노출·재로그인 이동 회귀를 추가했다.
- 검증/한계/롤백: 최종 WORKLOG를 따른다. 실계정 Google revoke·실기기 탈퇴/앱 재실행 인수·배포는 수행하지 않았다. 수정 전 파일은 /private/tmp/shiftmate_google_deletion_20261113/before에 보관했으며 이번 인증/테스트/문서 diff만 복구한다. Flutter 저장소에 origin/main만 있어 기존 main 기반으로 로컬 develop을 만들고 미커밋 작업을 보존했다. 커밋/푸시는 하지 않는다.

## 친구 추가는 정확 일치 계정 한 명을 확인한다 (2026-11-13)

- 높이/제스처 최신 정책: ADR-0079(ADR-0078 후속). 기본/최대 두 높이를 유지하며 위48px 이상은 최대, 최대에서 아래48px 이상은 먼저 기본으로 접고 기본에서 아래120px 이상은 닫는다. 드래그 전후 애니메이션을 유지해260ms로 보간하며 중간 높이를 저장하지 않는다.
- 후속 정리: 사용자 요청으로 기본 가입 정보 입력 안내와 버튼 아래 수락 안내를 제거했다. 안내 자리의 여백도 제거하며 입력 오류/검색 실패/요청 상태는 유지한다.
- 현행 정책: ADR-0077이 ADR-0076의 화면 배치를 대체한다. 이메일/전화번호는 중복 불가능한 식별자이며 정확히 일치하는 계정 한 명을 확인한다. 입력 폼 하나·중앙 프로필 하나·주요 버튼 하나로 구성하고 내용만큼 시트가 높아진다.
- 상태별 주요 버튼은 친구 찾기 → 친구 요청 보내기 → 완료다. 입력을 수정하면 프로필/이전 오류를 지우고 친구 찾기로 복귀한다. 기존 친구·보낸 요청은 상태와 완료, 받은 요청은 기존 알림 탭으로 연결한다. 상세 크기·수명/검증·파일 역할/렌더 명령·롤백은 아래 ‘친구 추가 검색 흐름’ 절을 따른다. API/DB/인증·정규화/응답 최신성·공유 권한과 provider 수명 계약은 유지하며 신규 파일/패키지는 없다.

## 친구·그룹 빈/짧은 목록 당겨 새로고침 (2026-11-12)

- 현재 정책/Behavior change: ADR-0075. 친구 목록과 실제 그룹 목록은 로딩/오류/빈/정상 상태 모두 동일한 CustomScrollView와 CupertinoSliverRefreshControl을 유지한다. BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics())로 내용이 없어도 여백에서 아래로 당길 수 있다. 기존 목록 조회를 재호출하며 요청 중에는 당김의 추가 조회를 실행하지 않는다.
- 역할/의존성/사용 예: 기존 `lib/core/widgets/scrollable_centered_body.dart`의 공용 프레임을 `SliverCenteredBody(children: [...])`로 전환했다. Flutter widgets의 SliverFillRemaining(hasScrollBody:false)·16px Padding·중앙 Column에 의존하며 CustomScrollView.slivers 안에서 사용한다. 예전 ScrollableCenteredBody의 다른 Dart 호출부가 없음을 검색 확인하고 중첩 SingleChildScrollView 구현을 제거했다. 신규 파일/의존성은 없다.
- 흐름/상태: FriendListPage는 root scroll과 상태별 _buildContentSliver를 분리했다. GroupRoomListView도 초기/오류/빈/목록을 sliver로 분기한다. 그룹 ScrollEndNotification은 groups가 있고 pixels>=0이며 extentAfter<120일 때만 기존 loadMore에 전달한다. 그룹 API 비활성의 정적 미리보기·탭 route/접근권한·PageView/keep-alive/dispose·도메인 provider·API/DB/env/analytics/logging 계약은 유지한다.
- 테스트/검증: 기존 friend_list_page_test.dart와 group_room_list_view_test.dart에 실제 당김·조회 횟수·지연 응답 중 컨트롤 유지/중복 방지·새 목록 표시·오류 복구를 추가했다. 활성 그룹에서는 빈 화면 여백을 당겨 친구/그룹 각각만 조회하고 선택 탭/가로 전환을 보존하는 실제 PageView 통합 경로도 확인한다. 기존 작은 높이/글자3.2배·일반/가로·다크/동작 줄이기/스크롤 위치·탐색 회귀와 최종 분석/포맷 결과는 WORKLOG를 따른다.
- 한계/롤백: 서버는 모의 service/repository로 검증하며 실기기/VoiceOver·운영 API·빌드/업로드·커밋/푸시는 수행하지 않는다. 이번 root/physics·상태 sliver·회귀/문서만 되돌리고 기존 미커밋 변경을 보존한다.

## 개인정보처리방침은 정책 내용만 표시 (2026-11-12)

- 사용자 요청/Behavior change: privacy.html의5개 ‘표가 화면보다 넓으면…’ 안내 문단과 .table-hint CSS·aria-describedby 참조를 제거했다. 공개 변경 이력에서도 ‘모바일 표 표시 개선’을 빼고 개인정보 처리 관련 변경만 기재하며 정본 MD도 동기화했다.
- 보존/검증: 정책 본문·연령/동의·75%치수·표 caption/행·열 scope·영역명/키보드 포커스·내부 가로 스크롤을 유지한다. HTML중첩·14절/5표·MD표 셀 일치·연령/동의 보존·안내 잔존0/누락ARIA참조0·diff검사를 확인했다. 단순 문구 삭제로 신규 테스트·렌더·파일·의존성을 추가하지 않았다. support는 변경하지 않았다.
- 배포/롤백: 운영 교체는 수행하지 않았고 최신privacy hash는 DEPLOY_GUIDE상단에 반영했다. 이번 안내/참조·변경 이력 정리와 문서만 되돌리면 롤백된다.

## 개인정보·고객지원 페이지75% 크기 (2026-11-12)

- 사용자 요청/Behavior change: 기존 `_docs/app_store_web/privacy.html`·`support.html`의 CSS 글자·여백·본문 최대 폭·표 최소 폭·반경 등을75%로 축소했다. 본문16→12px, h1 데스크톱30→22.5px/모바일26→19.5px, h2 21→15.75px, 본문 최대 폭860→645px다. 개인정보 표는 기본480px·2열420px·4열660px로 유지한다. 이전 절의16px/표640·560·880 설명은 이번 크기로 대체한다.
- 보존: 본문/링크는 CSS 이후 원문까지 완전히 동일하다. 연령·동의/보관기간·정책 버전과 지원 내용도 변경하지 않는다. viewport 초기 배율1·600px breakpoint·브라우저 확대·native table·표 내부 가로 스크롤을 유지한다. 내비게이션/이메일 버튼 최소 터치 높이44px·1px 구분선·포커스 강조는 축소하지 않는다. support도 같은44px 내비게이션 높이를 사용한다. 외부 CSS/JS·새 의존성/API/DB·앱 변경은 없다.
- 검증 역할/사용 예: 임시 `/private/tmp/shiftmate_web_scale_2026-11-12.mjs`는 기존Node 내장 CDP 측정 경계를 사용해 두 실제 HTML을320/375/844/1440px·375px200% 본문/다크 선호·동작 줄이기12조건에서 렌더한다. 루트에서 `node /private/tmp/shiftmate_web_scale_2026-11-12.mjs` 실행 시 `/private/tmp/shiftmate_web_scale_2026-11-12`에 PNG4개·measurements.json을 저장한다. 별도 임시 Chrome CDP9337이 필요하고 저장소 신규 파일은 없다.
- 결과/배포/롤백:12조건에서 본문12px(확대24px)·최대645px·표 열 정렬·페이지 가로 넘침 없음·내비게이션/문의44px 이상과 본문/링크 보존을 확인했다. 이전 내용 구조 검증도 통과했다. 실제 Safari/VoiceOver·운영 교체·커밋/푸시는 하지 않았다. 두 파일 최신 hash는 DEPLOY_GUIDE 상단을 따른다. 이번 CSS/문서만 되돌리며 앞선 표·본문 정정은 유지한다.

## 개인정보 웹페이지 모바일 표·본문 정정 (2026-11-12)

- 정책/흐름: ADR-0074. 앱의 개인정보 링크는 기존 `https://www.shiftmate.co.kr/privacy`를 유지한다. 기존 정적 `_docs/app_store_web/privacy.html`만 교체하는 변경이며 앱 바이너리/API/DB/상태 수명·동의 기능을 바꾸지 않는다. 모바일에서 헤더/본문을 각각 세로 나열하던 block CSS를 제거하고 native table/thead/tbody/tr/th/td를 보존한다.
- UI:5개 표는 caption·열/행 제목 scope·가로 스크롤 영역/키보드 접근·설명 연결을 제공한다. 기본640px·2열560px·4열880px 최소 폭으로 표 안에서만 스크롤되며 페이지 자체는 viewport 폭을 유지한다. 기존 색상/16px 본문과600px 본문 패딩 분기는 유지한다.
- 본문: 정본 PRIVACY_POLICY.md와 HTML을 v1.1/최종수정2026-11-12로 동기화했다. 나만 보기 공유 제외·그룹 비친구 근무 열람·레벨0·통합 SDK의 분석/진단·공휴일 API를 보완하고 실제 없는 그룹 설명 대신 시간대를 적는다. 사용자 지시로 연령/항목별 동의 원문은 유지한다. 최초 시행일·기존 보관기간·S3 위치/담당자도 유지한다. 근거·남은 계약별 국외 처리 확인은 PRIVACY_REVIEW 상단을 따른다.
- 검증 도구 역할/의존성/사용 예: 저장소 밖 `/private/tmp/shiftmate_privacy_render_2026-11-12.mjs`는 Node 내장fetch/WebSocket/fs와 전용 임시 headless Chrome의CDP9337을 이용해 실제 HTML을11조건에서 렌더·측정한다. 루트에서 `node /private/tmp/shiftmate_privacy_render_2026-11-12.mjs`를 실행하면 `/private/tmp/shiftmate_privacy_qa_2026-11-12`에 PNG/measurements.json을 저장한다. `/private/tmp/shiftmate_privacy_content_audit_2026-11-12.py`는 Python표준HTMLParser로 태그·표/MD 셀 일치·연령/동의 원문 보존을 확인한다. 신규 저장소 파일/패키지는 없다.
- 결과/배포/롤백: 수정 전375px5개 표 열 불일치, 수정 후11조건×5표 정렬·본문 가로 넘침 없음·ArrowRight40px 이동을 확인했다. 실제 Safari/VoiceOver·운영 교체는 수행하지 않았다. 확인된 배포 연결이 없어 교체본/hash/롤백을 DEPLOY_GUIDE 상단에 준비했다. 이번 정적 페이지/본문/문서만 되돌리며 기존 미커밋 변경을 보존한다.

## 설정 고객 지원 링크 (2026-11-12)

- 목적/Behavior change: 미지원 고객 센터를 숨긴 ADR-0073의 후속으로, 실제 운영 고객 지원 페이지에 연결하는 ‘고객 지원’ 행을 추가했다. 설정의 지원 섹션은 고객 지원 → 개인정보처리방침 → 버전 정보 순서다.
- 역할/의존성/사용 예: 기존 lib/core/utils/privacy_policy.dart가 customer_support_url(https://www.shiftmate.co.kr/support)·openCustomerSupport와 공용 외부 페이지 열기/실패 처리를 제공한다. 기존 url_launcher의 externalApplication 모드를 사용한다. SettingsPage는 `openCustomerSupport(context, launcher: widget.launch_customer_support)`로 호출하고, 선택적 ExternalPageLauncher를 주입할 수 있다. 기존 PrivacyPolicyLauncher/launchPrivacyPolicy/openPrivacyPolicy 계약과 로그인·설정 정책 URL/문구는 유지한다.
- UX/영향: 브라우저 열기 실패/Exception은 고객 지원 페이지명·URL·재시도 안내를 다이얼로그로 표시하고 화면 해제 뒤에는 다이얼로그를 띄우지 않는다. 기존 행 높이/아이콘/구분선·root route·인증/provider·API/DB/env·나머지 미지원 메뉴 숨김은 유지한다. 신규 파일·의존성은 없다.
- 검증/롤백: 설정·로그인 기존 회귀 및 분석/포맷·지원 URL 확인 결과는 WORKLOG를 따른다. 이번 지원 행과 공용 열기 확장·문서 추가분만 되돌리며 기존 미지원 메뉴 제거는 보존한다.

## 미지원 설정 메뉴 숨김 (2026-11-12)

- 목적/정책: ADR-0073. 앱 심사 재제출 전 미지원 기능은 설정에 표시하지 않는다. 이전의 ‘준비 중’ 표시 정책을 대체한다.
- 변경/Behavior change: 기존 settings_page.dart에서 기본 알림 설정·다크 모드·언어 및 지역·글꼴 크기·비밀번호 변경·로그인 생체 인증·공지사항·고객 센터 8개 행과 비게 되는 앱 설정/계정 및 보안 섹션·간격을 제거했다. 행 helper의 is_available/준비 중 분기도 제거한다.
- 표시/흐름: 프로필 카드 → 근무 관리(근무 패턴 설정) → 지원(개인정보처리방침·버전 정보) → 로그아웃 → 회원 탈퇴 순서다. 기존 root 설정 route, 프로필 편집·근무 패턴 이동·정책 열기·인증/삭제 처리, ListView 스크롤·테마·접근성 크기를 유지한다. OS 알림 권한과 실제 푸시 수신 기능은 이 메뉴 제거와 별개다.
- 영향/검증/롤백: 신규 파일·의존성·API/DB/env/provider 수명·analytics/logging 변경은 없다. 기존 설정/프로필 화면 테스트와 정적 분석·포맷 결과는 WORKLOG를 따른다. 이번 메뉴 표시와 문서 변경분만 되돌리며 기존 미커밋 변경은 보존한다.

## 그룹 캘린더 UI 공용화 (2026-11-12)

- 선택 네모 후속 보완: 앞선 통일에서 남은 _CellLayoutMetrics.dots의50px/아래3px를 badge와 같은58px/아래4px로 통합했다. 58은 요청한 한 변 크기이며 실제 Rect는 7열의 칸 너비와 rowHeight(상세52/56px) 제약을 받는다. 메인 접힌 보기 compact의48px/아래8px와 점/배지 내용은 유지한다. 기존 group_calendar_page_test.dart가 폭320/375/390/430/667/768와 행52/56의12조합에서 badge/dots의 실제 선택 Rect(셀 기준 크기·위치)를 비교한다. 신규 파일/API/DB/상태 변경은 없고 결과는 WORKLOG를 따른다.
- 현행 정책: ADR-0072. 아래 ‘범위 검토’와 과거 그룹 전용 버튼/달력 여백/구성원 카드 설명을 대체한다. 메인·친구·실제/미리보기 그룹은 CalendarPageBody와 CalendarMonthHeader.onToday를 함께 사용한다. 그룹의 grid_wrapper 좌우8px/요일30px 예외를 제거해 기본32px 요일·전체 폭 날짜 셀을 사용한다.
- 흐름/역할: 기존 calendar_viewport.dart에 CalendarPageBody(calendar, schedule, key_prefix)를 추가하고 기존 메인 LayoutBuilder를 추출했다. 예: `CalendarPageBody(key_prefix: 'group-calendar', calendar: _buildCalendar(state), schedule: _buildSelectedDayDetail(state))`. 일정 최소 공간144px를 글자 크기에 맞춰 예약하고 달력 뒤4px 간격·하단16px를 사용한다. 높이가 극도로 부족하거나 글자 배율1.25를 넘으면 전체 페이지 스크롤과 일정280px의 확대 높이를 사용한다. 다른 경우 달력만 제한 높이 안에서 스크롤하며 목록은 남은 공간을 채운다. 네 페이지의 SafeArea(bottom: false)와 함께 사용한다.
- 일정 행: 기존 calendar_schedule_card.dart에 CalendarScheduleItem(color, child, include_margin)을 추가했다. 메인/친구의 근무/개인 일정 장식을 그대로 추출하고 실제/미리보기 그룹 구성원이 사용한다. 배경8% tint·4px 왼쪽 선·12px 반경·안쪽12x10px·바깥 좌우12px/상하4px를 공유하며 그룹 목록은 위아래4px 여백이다. 구성원 아바타/이름·코드·개인 일정 가로 목록·DENIED 표시를 보존한다. 단일 소유자 모델로 변환하지 않는다.
- 헤더/Behavior change: 친구/그룹의 별도 오늘 버튼을 메인과 같은 공용44x44 이상 액션으로 대체하며 today_key로 기존 키를 유지한다. 그룹의 월 로딩 표시를 제공한다. 큰 글자/좁은 헤더는 연월과 탐색 액션을 각각 한 행에 배치하고 요일 높이를 공용 body_small의 확대 크기 이상으로 확보한다. 실제 그룹 관리 액션도44x44·‘그룹 정보’ 이름을 제공한다.
- 상태/영향: 기존 GroupCalendarRangeNotifier의 멤버/ACL/timezone·3개월 조회와 페이지 날짜 state·멤버별 필터·근무 점·수정/삭제·route/접근권한·analytics/logging·autoDispose 계약은 유지한다. API/DB/env/패키지 변경과 신규 저장소 파일은 없다.
- 검증/역할: 기존 test/helpers/calendar_header_assertions.dart에 verifyResponsiveCalendar를 추가했다. 실제/미리보기 그룹 테스트가320x568·375x667·390x844·667x375·768x1024·글자3.2배·다크/동작 줄이기에서 달력 폭/요일 높이·연월 한 줄·44px 오늘·마지막 구성원 접근·다음 월/오늘 이동을 검증한다. GROUP_CALENDAR_RENDER_OUTPUT 환경변수를 지정하면 실제 폰트로 PNG를 임시 경로에 저장한다. 메인/친구 및 그룹·탭 탐색/레이아웃 정책 회귀 결과는 WORKLOG를 따른다.
- 롤백: 이번 공용 위젯 추출/호출부·관련 테스트·ADR-0072/이번 절/일지 추가분만 되돌린다. 기존 미커밋 변경은 보존한다. 실기기 인수/배포는 수행하지 않는다.

## 그룹 캘린더 UI 통일 범위 검토 (2026-11-12)

- 상태: 구현 전 정적 검토이며 새 UI 정책을 확정하지 않았다. ADR-0016/0017의 표시 공용화·그룹 전용 domain state를 유지한다.
- 코드 근거: 메인/친구/실제 그룹은 CalendarViewport·CalendarMonthView를 사용하고 선택일 날짜는 CalendarScheduleHeader를 공유한다. 실제 GroupCalendarPage와 GroupCalendarPreviewPage는 오늘 버튼54x36·별도 타이포/반경, grid_wrapper 좌우8px·요일30px를 지정한다. 메인은 공용 onToday 액션, 친구는44x32 별도 버튼을 사용한다. 메인 LayoutBuilder의 일정 최소 공간/큰 글자 스크롤 대응도 친구/그룹의 단순 Column 배치와 다르다.
- 변경 후보/영향: 공용 액션·달력 치수·선택일 영역 배치를 정리하면 FE 안에서 외형을 맞출 수 있다. 구성원별 본문은 별도 카드이며 멤버 식별·다중 근무·공개 안 함 의미가 필요하므로 단일 소유자 CalendarScheduleCard 데이터로 축약하지 않는다. 실제/미리보기 그룹을 함께 검토한다. 앱/API/DB 동작은 이번에 수정하지 않았다.
- 검증/롤백: 관련 소스와 기존 ADR을 대조했으며 테스트 실행/실기기 시각 검증은 수행하지 않았다. 구현 시 작은 화면·확대 글자·다중 멤버·DENIED와 기존 월 이동/날짜 선택의 회귀를 확인해야 한다. 이번 절과 WORKLOG 조사 항목만 제거하면 롤백된다. 신규 파일/의존성은 없다.

## 근무·개인 일정의 삭제 문구와 화살표 통일 (2026-11-12)

- 목적/Behavior change: ADR-0071. 메인 근무 일정도 개인 일정과 같이 왼쪽 스와이프의 노출 폭이88px 이상이면 휴지통 옆에 `삭제` 문구를 표시한다. 개인 일정 오른쪽의 연필/`수정` 표시는 근무와 동일한14px `chevron_left`·outline_variant_color 화살표로 대체한다. 아래 과거 연필/수정 표시 설명은 이번 정책이 대체한다.
- 흐름/영향: 기존 CalendarPage의 `_buildWorkShiftItem`에 `show_delete_label: true`를 전달하고 `_buildEventItem`의 trailing만 교체한다. 행 전체 탭 편집·접근성의 ‘일정 수정’/삭제 액션·삭제 중 표시·짧은 스와이프 복귀·3초 유예/되돌리기·API/DB·provider 수명·라우트/권한은 유지한다. 신규 파일/의존성/env 변경은 없다.
- 검증/롤백: 기존 calendar_page_test.dart의46개 회귀로 탭 수정·근무/개인 혼합 삭제·되돌리기·부분 스와이프 배경을 확인했다. 실행은 `flutter test --no-pub test/features/calendar/presentation/pages/calendar_page_test.dart --dart-define=KAKAO_NATIVE_APP_KEY_STAGE=test-stage-key --reporter=expanded`이며 정적 분석/포맷 결과는 WORKLOG를 따른다. 이번 표시 속성/아이콘과 문서 추가분만 되돌린다.

## 그룹 생성자 탈퇴 후 상세 정보의 nullable 계약 지원 (2026-11-12)

- 목적/Behavior change: ADR-0070. 생성자가 회원 탈퇴해 `GET /api/v1/groups/{group_id}`의 `created_by_user_id`가 null이어도 그룹 정보를 정상 표시한다. 기존 `GroupDetail.created_by_user_id`를 `String?`, `fromJson`의 캐스트를 `as String?`로 변경했다. 생성자 문자열은 그대로 보존하고 null을 빈 문자열이나 현재 OWNER ID로 대체하지 않는다.
- 흐름/영향: 기존 `GroupManagementPage → GroupDetailNotifier.load → GroupRepositoryImpl.getGroupDetail → GroupDetail.fromJson` 경로를 유지하며 데이터 계약 두 줄만 수정한다. 권한은 기존 `my_role`/멤버 `role`을 따르며 UI state/domain state 관리·autoDispose·라우트/접근권한·API 요청·서버/DB·의존성/env·로깅은 변경하지 않는다.
- 파일/검증: 신규 파일 없이 기존 `group_repository_impl_test.dart`에 생성자 문자열/null 응답 파싱과 승계된 OWNER 보존을 검증한다. 기존 `group_management_page_test.dart`의 모의 repository는 실제 JSON 파서를 호출하며 null 생성자에서도 그룹명/멤버/활성 초대 버튼을 표시하고 기본 오류/재시도를 표시하지 않는지 검증한다. 수정 전 두 null 회귀가 실패해 증상을 재현했다. 실행: `flutter test --no-pub test/features/group --dart-define=KAKAO_NATIVE_APP_KEY_STAGE=test-stage-key --dart-define=GROUP_API_ENABLED=true --dart-define=GROUP_P1_ENABLED=true`. 결과/기본 플래그 검증은 WORKLOG를 따른다.
- 롤백/배포: 이번 모델 두 줄·추가 회귀·문서 추가분만 되돌린다. 수정 앱을 빌드/배포해야 설치 사용자에게 반영되며 기존 앱의 파싱 오류를 서버 문서 변경으로 해결할 수는 없다. 이번 작업은 실기기/운영 API 확인·앱 배포를 포함하지 않는다.

## 그룹 생성자 회원 탈퇴 후 상세 조회 오류 조사 (2026-11-12)

- 상태: 수정 전 원인 조사 기록이다. 앱 수정 결과와 현행 nullable 계약은 위 절 및 ADR-0070을 따른다.

- 조사 결과: 인접 서버의 `accountDeletionService.purgeAccountData`는 남은 멤버를 `OWNER`로 승계하고 탈퇴자를 물리 삭제한다. `add_account_deletion_support.sql`의 `groups.created_by_user_id`는 nullable/`ON DELETE SET NULL`이며, 서버 `groupService.getGroupDetail`과 `types/group.ts`는 이 null을 그대로 응답한다. 현재 소유권은 `group_members.role`이고 생성자 감사 필드는 소유권 이전 대상이 아니다.
- FE 계약 불일치: `lib/features/group/domain/entities/group_models.dart:209`의 `GroupDetail.fromJson`은 생성자 값을 `as String`으로 읽는다. 생성자 탈퇴 후 null 응답은 TypeError를 발생시키고 `GroupDetailNotifier.load`가 저장한다. `GroupManagementPage`는 그룹 데이터가 없고 로딩 중이 아니며 ApiException이 아닌 오류이면 ‘그룹 정보를 불러오지 못했습니다.’를 표시한다. 연결 API는 `GET /api/v1/groups/{group_id}`이며 HTTP 성공 응답의 파싱만 실패해도 나타난다.
- 캘린더와 목록이 유지되는 이유: `GET /groups/{group_id}/calendar/range`의 헤더는 group_id/name/timezone만 사용하고 그룹 목록 모델도 생성자 필드를 파싱하지 않는다. 캘린더 진입에서 상세와 캘린더 요청은 별도로 실행된다. 상세 파싱 오류가 있어도 캘린더 데이터로 제목/구성원/일정을 표시할 수 있다.
- 검증/한계: 실제 GroupDetail/GroupSummary/GroupCalendarHeader를 호출하는 외부 임시 진단 스크립트 `/private/tmp/group_owner_deletion_repro.dart`로 생성자 문자열 성공 → null일 때 목록/캘린더 성공·상세 TypeError를 재현했다. 실행 예: `/opt/homebrew/share/flutter/bin/cache/dart-sdk/bin/dart /private/tmp/group_owner_deletion_repro.dart`. 순수 Dart 모델에만 의존하며 서버/DB/인증 정보를 사용하지 않는다. 임시 스크립트는 저장소 산출물이 아니다. 사용자가 겪은 실제 API 응답·배포 코드·운영 DB 값은 이번에 수집하지 않았다.
- 영향/후속: 이번 작업은 분석/문서만 추가하고 앱·서버·API·DB 동작을 변경하지 않는다. 수정 지점은 FE 생성자 타입과 파서의 nullable 수용 및 생성자 탈퇴 후 상세/화면 회귀다. 소유권 판단을 생성자 ID로 대체하거나 새 소유자를 과거 생성자로 덮어쓰지 않는다. 새 설계 결정이 없어 ADR은 추가하지 않으며 이번 조사 문서만 제거하면 롤백된다.

## 커스텀 색상 고정 미리보기와 독립 조절 패널 (2026-11-12)

- 헤더 후속 정책: ADR-0058의 배경 고정 예외를 이 화면에도 적용한다. 고정 미리보기 아래 패널만 스크롤하므로 navigationBar에 automaticBackgroundVisibility=false·backgroundColor=AppTheme.background_color·border=null을 지정해 메인/친구 목록과 같이 흰색 재질로 전환하지 않는다. 기존6조건 회귀는 실제 스크롤/최하단/맨 위 복귀의 렌더된 헤더 BoxDecoration 색상/경계 불변도 검증한다. 기존 헤더 렌더러의 커스텀 기대값도 갱신했다. 미리보기/패널 배치·조절/저장·다른 상세 화면 헤더는 유지한다.

- 목적/현재 정책: ADR-0069가 ADR-0065를 대체한다. 사용자가 적용색을 보면서 조절해야 한다고 정정해 ‘적용될 색상’을 상단 고정으로 복구했다. 키보드가 열려도 숨기지 않는다. 아래 조절 패널은 미리보기와16px 떨어져 있으며 외곽 테두리/둥근 경계가 고정되고 내용만 스크롤한다. 이동하는 카드의 테두리가 미리보기 아래에서 잘리던 기존 구조와 구분한다.
- 구현/Behavior change: Column → 고정 미리보기 → Expanded(공용 카드 장식/ClipRRect → SingleChildScrollView → 기준색·휠·RGB·농도·최근 색상)이다. 별도 스크롤 패널은 최대폭480·좌우16px·하단 안전영역+24px를 사용한다. 본문 가용 높이420px 미만은 미리보기 패딩12/샘플32px·라벨/HEX Wrap으로 공간을 확보하며 일반 화면은 기존 패딩16/샘플56px·세로 정보 배치를 유지한다. 글자 배율을 제한하지 않는다. 입력/미리보기는 마운트 상태를 유지하며 기준색/최종색 계산·휠 제스처·기록·route/저장 계약과 기존 헤더 재질은 유지한다. 신규 provider/controller/패키지/API/DB/env 변경은 없다.
- 파일/검증: 기존 shift_custom_color_picker_page.dart·shift_custom_color_picker_page_test.dart·shift_color_picker_page_test.dart를 갱신한다.320x568·375x667·667x375·375px 글자3.2배·768x1024·키보드240px에서 실제 드래그 후 미리보기/패널 Rect 고정·16px 간격·최근 색상 접근/선택 즉시 최종 HEX 갱신을 검증한다. 농도 트랙 실제 탭/드래그 중 샘플 색상 갱신과 위치/스크롤 유지도 확인한다. 스크롤 조작은 패널 내부 여백에서 시작한다. 실행 예: `flutter test --no-pub test/features/calendar/presentation/widgets/shift_custom_color_picker_page_test.dart test/features/calendar/presentation/widgets/shift_color_picker_page_test.dart --dart-define=KAKAO_NATIVE_APP_KEY_STAGE=test-stage-key`. 최종 결과/시각 검증/롤백은 WORKLOG를 따른다. 신규 저장소 파일은 없다.

## 선택일 헤더의 좁은 폭·확대 글자 대응 (2026-11-12)

- 목적/현재 정책: ADR-0068. 실제 그룹의 선택일 날짜가 좁은 Row에서 두 줄이 되지만 높이는28px에 고정돼 잘리는 문제를 수정했다. 날짜/공휴일과 요약 표시를 각각 자연 크기로 배치하고 함께 들어가지 않으면 요약 묶음을 다음 줄로 옮긴다. 요약끼리도 공간이 부족하면 줄을 나누며, 날짜/공휴일 자체가 한 줄보다 길면 전체 내용을 줄바꿈한다. 텍스트 축소·말줄임으로 숨기지 않는다.
- 구현/Behavior change: 기존 calendar_schedule_card.dart의 CalendarScheduleHeader를 실제/미리보기 그룹까지 공유한다. 중첩 Wrap의 실측 배치로 화면 폭·번들 폰트·TextScaler·굵은 글자를 반영한다. 기존 고정28px를 최소28px로 바꿔 한 줄이면44.5px 헤더를 유지하고 필요한 만큼 높아진다. 메인/친구의 배율1.25 초과 분기와 공휴일 말줄임도 이 규칙으로 대체한다. 공용 타이포·16px 수평/8px 수직 여백·0.5px 경계는 유지한다. 본문 목록은 헤더 뒤 남은 공간을 사용하며 그룹의 구성원 목록 스크롤은 유지한다.
- 역할/사용 예: 새 앱 파일 없이 CalendarScheduleHeader의 선택적 summary_chips, header_key, summary_key를 추가했다. 그룹은 `CalendarScheduleHeader(selected_date: date, summary_chips: [CalendarScheduleSummaryChip(label: '근무 2명', is_primary: true), CalendarScheduleSummaryChip(label: '일정 4개')])`로 사용한다. 기존 total_count/trailing 호출도 유지한다. API/DB·domain/UI state·라우트/권한·analytics·env·패키지 의존성은 바꾸지 않는다.
- 신규 검증 파일: test/features/calendar/presentation/widgets/calendar_schedule_header_test.dart는 Flutter test/rendering/services·intl·기존 공용 헤더/그룹 미리보기에 의존하며 실제 Cafe24/Cupertino 폰트를 로드한다. 폭320/375/390/430/667/768·배율1/1.1/1.25/2/3.2·굵은 글자에서 긴 날짜·세 자리 요약·공휴일의 글리프 경계와 겹침/줄 전환을 확인한다. 기존 그룹 테스트에는320/375/390px 실제 페이지 재현을 추가했다. 선택 영역의 줄 끝 공백은 글리프 경계 검사에서 제외한다.
- 실행/산출물: `SCHEDULE_HEADER_RENDER_OUTPUT=/private/tmp/shift_schedule_header_2026-11-12 flutter test --no-pub test/features/calendar/presentation/widgets/calendar_schedule_header_test.dart --dart-define=KAKAO_NATIVE_APP_KEY_STAGE=test-stage-key`로 선택일 헤더4개와 실제 미리보기320x568·375x667·667x375 PNG3개를 생성한다. 결과와 한계는 WORKLOG를 따른다. 이 검증은 헤더의 최대 글자 배율을 포함하며 모든 상세 페이지 전체의 최대 Dynamic Type/실기기 인수를 의미하지 않는다.
- 롤백: 이번 공용/그룹 헤더·관련 회귀/문서 추가분만 되돌린다. 기존 미커밋 시간 구분자·빈 상태 정렬·탐색/개인 일정 작업은 보존한다.

## 일정 없음 안내의 세로 중앙 정렬 (2026-11-12)

- 목적/Behavior change: 메인·친구 공용 CalendarScheduleCard의 ‘등록된 일정이 없습니다’ 아이콘/문구 묶음을 날짜 헤더와 하단 추가 버튼을 제외한 일정 본문의 상하 중앙에 표시한다. 빈 상태의 기존 SingleChildScrollView를 Center로 감싸며 높이가 부족하면 기존 스크롤을 유지한다.
- 파일/영향: 기존 calendar_schedule_card.dart의 빈 상태 분기만 변경한다. 일정이 있는 목록·카드 크기·헤더/footer·데이터/라우팅은 유지하며 신규 파일·상태·의존성·설계 정책은 없다. 관련 메인/친구 기존 회귀 및 분석·포맷 결과는 WORKLOG를 따른다. 롤백은 이번 Center와 문서 추가분만 되돌린다.

## 하단 탭 재선택과 알림 목적지 경로 (2026-11-12)

- 목적/정책: ADR-0067. 다른 하단 탭을 선택하면 해당 탭의 기존 탐색 이력·선택 날짜·친구/그룹 선택을 보존한다. 현재 탭을 다시 누르면 해당 Navigator를 `popUntil(route.isFirst)`로 홈까지 되돌린다. 친구 탭이 이미 목록이면 친구↔그룹 목록을 전환한다. 상세에서 홈으로 돌아오는 한 번의 탭은 목록 전환까지 함께 하지 않는다. 캘린더 홈 재선택은 후속 ADR-0107에 따라 오늘로 이동하며 다른 탭에서의 복귀는 기존 선택 날짜를 유지한다.
- 흐름/Behavior change: 하단 버튼·접근성 탭은 MainTabPage._onTabPressed, 일반 탭 선택은 _selectTab으로 구분한다. `AppTabNavigation.openFriends()`는 친구 탭을 선택하고 기존 상세 이력을 정리한 후 지정한 목록을 표시한다. 친구 수락은 친구 목록→FriendCalendarPage, 그룹 수락/그룹 바로가기는 그룹 목록→GroupCalendarPage, `/friends`의 친구 목록 보기는 친구 목록으로 이동한다. 알림 탭 위에 상세를 추가하지 않으며 뒤로가기는 목적지 목록으로 돌아간다. MainTabPage 밖에서 NotificationPage를 단독 표시하는 기존 호출은 로컬 Navigator fallback을 유지한다.
- 상태/역할·사용 예: 새 파일 없이 기존 app_navigation.dart에 FriendTabSection과 openFriends(section, detail_builder)를 추가한다. MainTabPage의 GlobalKey<FriendListPageState>가 기존 목록의 showSection/toggleSection을 호출하며 PageController·keep-alive·dispose 정책은 유지한다. 첫 방문 탭은 프레임 종료 후 경로를 적용하고 revision으로 연속 요청/그 사이 하단 탭 입력의 오래된 요청을 무시한다. 예: `AppTabNavigation.maybeOf(context)?.openFriends()` 또는 `openFriends(section: FriendTabSection.groups, detail_builder: (_) => GroupCalendarPage(group_id: id))`. provider/analytics·인증/접근권한·API/DB/env/의존성은 바꾸지 않는다.
- 검증/한계: 기존 main_tab_page_test.dart에 실제 친구 캘린더/정보·알림·그룹 화면의 탭 선택, 날짜/state 보존, 홈 복귀/목록 전환, 목적지 뒤로가기, 첫 방문/기존 상세 정리, 실패·친구 누락·거절을 검증한다. 테스트용 service/repository/notifier가 서버 응답을 모의하며 수락 API 자체의 검증은 기존 provider 테스트가 담당한다. 세로375x667·768x1024와 가로844x390의 목록 전환/동작 줄이기·다크 모드를 포함한다. 별도 탐색 검증 중844x390의 실제 FriendCalendarPage에서 하단8.5px overflow가 관찰됐다. 해당 페이지 배치는 이번에 수정하지 않았으며 정확한 overflow 지점/원인 확인과 가로 상세 레이아웃 해결은 남아 있다. 가로 검증은 목록 전환 범위다. 실기기 인수는 수행하지 않았다.
- 롤백: 이번 네 탐색/화면 파일과 기존 회귀·정본 문서 추가분만 되돌린다. 기존 미커밋 애니메이션/목록 스와이프·화면 배치 작업은 보존한다. 최종 테스트 결과는 WORKLOG를 따른다.

## 일정 시간 구분자 통일 (2026-11-12)

- 목적/표시 정책: ADR-0066. 근무·개인 일정의 시간 구간은 `HH:mm - HH:mm`처럼 공백을 포함한 하이픈(` - `)으로 표시한다. 근무 타입 카드의 기존 표기를 따르며, 야간 편집 요약도 `22:30 - 다음 날 07:00`으로 표시한다.
- 그룹 보완: 실제 GroupCalendarPage의 `_shiftTime`과 GroupCalendarPreviewPage의 네 근무 템플릿도 ` - `로 통일한다. 미리보기 야간의 `익일` 안내는 유지한다. 앞선 변경에서 남아 있던 공백 없는 `–` 표기를 보완하며 기존 ADR-0066 정책을 확장 적용한다. 신규 파일/API/DB/상태/라우트 변경은 없다. 기존 그룹 화면 두 테스트의 시간 기대값을 갱신하며, 이번 문자열·기대값·문서 추가분만 되돌리면 롤백된다.
- 범위/Behavior change: 공용 일정 카드의 `formatWorkShiftTime`, `ShiftTypeInfo.timeDisplay`, 근무 타입 편집 요약의 구분자만 통일한다. 개인 일정·근무 타입 카드의 기존 하이픈, `근무없음`/`시간 없음`/`종일`, 시간 값과 저장 계약은 유지한다. 메인·친구는 공용 일정 카드에 반영되며 API/DB·라우트·상태/의존성 변경은 없다. 수정한 ShiftTypeInfo의 기존 분석 진단은 프로젝트 snake_case 예외 선언과 같은 ARGB 정수 변환의 현행 API(`toARGB32`)로 해소했다.
- 검증/롤백: 기존 메인·친구 캘린더 및 근무 타입 편집 테스트 기대값을 갱신했다. 신규 파일은 없으며 결과는 WORKLOG를 따른다. 이번 구분자·관련 분석 정리·테스트 기대값·문서 추가분만 되돌린다.

## 커스텀 색상 미리보기와 본문의 연속 스크롤 (2026-11-12)

- 상태: 사용자 후속 정정으로 ADR-0069가 대체한 이전 구현 기록이다. 현재는 미리보기를 고정하고 독립 패널 안에서 조절한다.

- 목적/최신 정책: ADR-0065. 고정 미리보기 아래에서 조절 카드가 잘리는 경계를 없애기 위해 ‘적용될 색상’ → 16px 간격 → 기준색/휠/RGB/농도 → 최근 색상을 하나의 SingleChildScrollView 안에 배치한다. 스크롤 시 미리보기도 같은 거리로 이동하며 고정 완료/뒤로가기 헤더는 ADR-0064를 유지한다.
- 범위/Behavior change: 기존 Column의 고정 미리보기 + Expanded(ListView)를 스크롤 가능한 하나의 Column으로 변경했다. 소수의 입력 영역은 마운트 상태를 유지한다. 본문 최대폭480·좌우16px·하단 안전영역+24px, 키보드 표시 시 미리보기 접기와 드래그로 키보드 닫기, 색상/농도 계산·휠 제스처·최근 기록·route 결과 계약은 유지한다. 신규 상태/controller/provider/패키지/API/DB/env 변경은 없다.
- 검증/파일: 기존 shift_custom_color_picker_page_test.dart에320x568·375x667·667x375·375x667 글자3.2배의 실제 드래그 전후 미리보기/조절 카드 동일 이동량·간격 보존·최근 색상 접근·맨 위 복귀 회귀를 추가했다. 실행: `flutter test --no-pub test/features/calendar/presentation/widgets/shift_custom_color_picker_page_test.dart --dart-define=KAKAO_NATIVE_APP_KEY_STAGE=test-stage-key`. 최종 결과·시각 검증·롤백은 WORKLOG를 따른다. 신규 저장소 파일은 없다.

## 작은 화면의 날짜·시간과 상태 화면 배치 (2026-11-12)

- 최신 정책/Behavior change: ADR-0063. 개인 일정의 날짜·시간3:2 분할과 너비300px/배율1.25 경계를 실제 번들 폰트·TextScaler·굵은 글자 기준 폭 측정으로 대체한다. 시작/종료 두 행은 긴 값의 폭을 함께 예약한다. 부족하면 라벨을 위로 옮기고, 날짜와 시간도 컨트롤 단위로 세로 배치한다. 글자를 축소하거나 날짜/시간을 말줄임하지 않는다. 매우 큰 글자의 긴 날짜/요약은 내용 전체를 줄바꿈한다.
- 피커: 시간/연월 요약은 빠른 선택 버튼을 다음 줄로 옮겨 선택값 공간을 확보한다. 날짜 연월 탐색도 공간이 부족하면 연월과 이전/오늘/다음을 분리한다. 연월 시트는 화면 높이·상단 안전영역·최대폭560을 반영하고 본문만 스크롤한다. 연도/월 휠은 배율·확대율을 포함한 실제 텍스트 폭에 맞춰 비율을 나누며 둘이 들어가지 않으면 세로 배치한다. 휠 행 높이도 글자 배율을 반영한다. 큰 글자(scale(16)>20)의 시간/연월 하단 버튼은 같은 폭의 취소/적용·이동으로 간결하게 표시하고 접근성 이름은 기존 전체 문구를 유지한다. 날짜 확인/취소도 같은 폭을 사용한다. 연월의 이번 달 이동은 동작 줄이기를 따른다.
- 상태/검색: 친구·그룹 빈 목록/오류는 가운데 정렬을 유지하면서 본문 높이가 부족하면 스크롤한다. 친구 추가 시트는 낮은 본문(<250px) 또는 큰 글자(scale(16)>24)에서 검색 입력과 결과 영역을 함께 스크롤한다. 최대 글자 크기의 헤더는 제목/취소를 분리한다. 기존 검색/검증/높이 조절/저장·provider/API/권한·DB/env는 유지한다.
- 신규 파일 역할/의존성/사용 예: `lib/core/widgets/scrollable_centered_body.dart`는 Flutter widgets만 사용하는 공용 빈 목록/오류 프레임이며 현재는 ADR-0075에 따라 `SliverCenteredBody(children: [...])`를 친구·그룹의 공통 새로고침 스크롤 안에서 사용한다. `lib/features/calendar/presentation/widgets/picker_selection_summary.dart`는 Cupertino/AppTheme/TextPainter에 의존하며 `PickerSelectionSummary(icon: ..., value: ..., action_label: ..., onAction: ...)`로 시간/연월 선택값과 빠른 선택을 배치한다. 신규 provider/controller/패키지는 없다.
- 검증 파일/산출물: `test/features/calendar/presentation/widgets/compact_layout_test.dart`는 실제 팝업·WidgetTester·intl·번들 Cafe24/Cupertino 폰트에 의존한다. 작은 화면/가로/태블릿·글자1~3.2배의 텍스트 박스·정렬·연도/종일 보존·저장 위치·실제 휠 접근을 검증한다. `COMPACT_LAYOUT_RENDER_OUTPUT=artifacts/compact_layout_2026-11-12 flutter test --no-pub test/features/calendar/presentation/widgets/compact_layout_test.dart --dart-define=KAKAO_NATIVE_APP_KEY_STAGE=test-stage-key`로 해당 폴더에 PNG를 생성한다. `_docs/SMALL_SCREEN_LAYOUT_REVIEW_2026-11-12.md`는 코드/재현/수정/검증 범위를 구분한 검토 기록이며 런타임 의존성은 없다. 최종 결과·한계·롤백은 WORKLOG를 따른다.

## 상세·편집·색상 선택 헤더의 흰색 재질 통일 (2026-11-12)

- 후속 예외: 커스텀 색상 선택은 독립 패널 도입 후 사용자 요청으로 ADR-0058의 배경 고정 정책을 따른다. 아래 흰색 자동 전환은 다른 상세·편집·색상 선택 화면에 유지한다.

- 목적/최신 정책: ADR-0064. 아래 조사에서 찾은 친구 정보·근무 타입 추가/편집·색상 선택·커스텀 색상 선택의 배경 고정/선 구분을 사용자 요청의 1번 방식으로 변경했다. 각 CupertinoNavigationBar의 backgroundColor override를 제거해 기존 CupertinoTheme.barBackgroundColor를 따르고 border=null로 기본 선까지 제거한다. 라이트 테마는 최상단에서 기존 scaffold 배경(#F8F9FB), 세로 스크롤 시 공통 반투명 흰색(#E6FFFFFF)으로 전환한다. 별도 스크롤 감지/state/provider/공용 위젯은 추가하지 않았다.
- 모달/영향: 친구 추가 모달은 제목 아래 1px 고정선을 제거하고 기존 드래그 헤더에 공통 CupertinoTheme.barBackgroundColor와 상단 반경을 적용한다. 본문은 AppTheme.background_color로 구분하며 고정 헤더이므로 처음부터 흰 재질이다. 선 제거로 본문 가용 높이는 1px 늘어난다. 제목·저장/완료·뒤로가기·모달 크기/드래그/키보드/검색·페이지별 본문 및 하단 버튼 동작을 유지한다. 기존 메인/친구/그룹 캘린더와 친구·그룹 목록의 ADR-0058 배경 고정 예외 및 카드 내부 날짜 헤더 선은 이 요청 범위에서 변경하지 않는다. 현재 메인은 자동 흰색 전환이 아닌 배경 고정 상태이므로 사용자의 명시적인 ‘1번’ 정의에 맞춰 상세 화면에 공통 테마 전환을 적용했다.
- 파일/의존성/사용 예: 기존 friend_detail_page.dart·shift_type_form_modal.dart·shift_color_picker_page.dart·shift_custom_color_picker_page.dart·add_friend_modal.dart의 표시만 바꾼다. 신규 artifacts/header_background_2026-11-12/render_test.dart는 실제 여섯 화면/모달 상태·Flutter test/Riverpod/SharedPreferences 모의 저장소·번들 Cafe24/Cupertino 폰트로 375x667 및 667x375에서 스크롤 전후 PNG22개와 measurements.json을 생성한다. `flutter test --no-pub artifacts/header_background_2026-11-12/render_test.dart --dart-define=KAKAO_NATIVE_APP_KEY_STAGE=test-stage-key`로 재생성하며 실제 헤더 색상/경계·맨 위 복귀·레이아웃 예외를 검증한다. 콘텐츠가 화면에 들어가 스크롤 공간이 없으면 기존 배경을 유지하는 정상 동작도 확인한다. 친구/근무 정보는 예시이며 API 호출은 없다.
- 검증/롤백: 관련 기존 친구 정보·친구 추가·근무 타입/색상/커스텀 색상·저장 상태 회귀와 변경 파일 분석·렌더 결과는 WORKLOG를 따른다. API/DB/라우트/접근권한/analytics·domain state·의존성/환경변수는 바꾸지 않았다. 이번 헤더 변경·검토 산출물/문서만 되돌리며 기존 미커밋 배치 작업은 보존한다.

## 배경색 유지·하단 구분선 헤더 조사 (2026-11-12)

- 상태: 수정 전 조사 기록이다. 위 ADR-0064 적용 절이 현재 동작을 설명한다.

- 목적/결과: 사용자 요청의 ‘헤더 배경색은 그대로이고 선으로 구분하는 경우’를 현재 코드에서 조사했다. 화면 상단은 FriendDetailPage(친구 정보, 1px), ShiftTypeFormModal(근무 타입 추가/편집, 0.5px), ShiftColorPickerPage(색상 선택, 1px), ShiftCustomColorPickerPage(커스텀 색상 선택, 1px)의 네 구현/다섯 화면이다. 모두 scaffold와 navigationBar에 동일한 AppTheme.background_color(#F8F9FB)를 지정하고 하단 Border를 명시한다. 선은 검정이 아니라 AppTheme.outline_variant_color(#C1C7D2)다.
- 표시 조건/근거: 네 구현은 automaticBackgroundVisibility의 기본 true를 사용한다. 로컬 Flutter SDK의 cupertino/nav_bar.dart는 scaffold 배경에서 명시 배경으로 색상을 보간하고 투명 경계에서 명시 Border로 보간한다. 두 배경색이 같아 색상은 그대로이며 세로 스크롤에 따라 선만 나타날 수 있다. ‘처음부터 항상 선이 보인다’는 뜻은 아니다. 공통 테마의 흰 재질로 전환하는 다른 기본 navigationBar와 구분한다.
- 진입: 친구 목록 → 친구 캘린더의 설정 → 친구 정보. 설정 → 근무 패턴 설정 → 타입 추가/편집 → 표시 색상 → 색상 선택 → 선택한 색상 조절 → 커스텀 색상 선택. 기존 Navigator/CupertinoPageRoute 경로를 코드로 확인했으며 변경하지 않았다.
- 추가 사용처: 친구 목록에서 여는 AddFriendModal은 흰 surface 배경을 공유하고 제목 바로 아래 1px 고정선을 둔다. 화면 내부 헤더까지 포함하면 메인/친구의 CalendarScheduleHeader(메인 근무 설정 카드에도 사용)와 실제/미리보기 그룹의 날짜 상세 카드도 같은 배경 위 0.5px 하단선을 사용한다. ShiftInputSheet의 ‘근무 추가’ 헤더도 0.5px 선이 있으나 현재 lib에 생성 호출/다른 파일의 import가 없어 활성 화면 목록에서는 제외한다.
- 검증/영향/롤백: lib 전체의 CupertinoNavigationBar 선언과 수동 Border/구분선 및 관련 진입 호출을 읽고 공용 토큰/로컬 SDK와 대조한 정적 조사다. 앱 코드·동작·API/DB/상태/라우트/의존성은 변경하지 않았고 런타임 테스트/실기기 확인은 수행하지 않았다. 신규 파일/설계 결정은 없으며 이번 컨텍스트/WORKLOG 조사 기록만 제거하면 롤백된다.

## 하단 캘린더·친구·알림 선택 이동 (2026-11-12)

- 목적/Behavior change: ADR-0062. MainTabPage 하단 바의 선택 배경을 탭별 페이드에서 하나의 이동하는 배경으로 변경했다.280ms easeOutCubic으로 탭 중심 사이를 이동하고 아이콘/라벨 색상도 같은 시간/곡선으로 보간한다. 연속 탭은 현재 위치/색상부터 새 대상으로 이어지며 동작 줄이기는0ms다.
- 흐름/구현: 기존 `_selectTab`과 Navigator/IndexedStack·알림 갱신은 유지한다. 바 안의 Stack에 버튼 Row를 그대로 두고 Positioned.fill → IgnorePointer → AnimatedAlign → FractionallySizedBox(폭1/3)의 배경을 배치한다. AlignmentDirectional로 글 방향을 반영하고 버튼별 TweenAnimationBuilder<Color?>가 기존 읽기 대비색 사이를 보간한다. 기존 글라스/고대비·폭/높이·여백·배지·접근성 선택/터치 동작은 유지한다. 애니메이션 state는 Flutter implicit animation이 관리해 신규 controller/provider/의존성이 없다.
- 검증/파일: 기존 main_tab_page.dart·main_tab_page_test.dart와 정본 문서를 갱신했다. 신규 파일은 없다. 회귀는375x667·844x390·768x1024(다크/글자2배)의 중간 위치/색상·연속 선택·끝 위치·바/버튼 Rect 보존과 동작 줄이기를 확인한다. 기존 탐색/푸시/가입·친구/그룹 스와이프도 확인한다. `flutter test --no-pub test/core/navigation/main_tab_page_test.dart test/features/friend/presentation/pages/friend_list_page_test.dart --dart-define=KAKAO_NATIVE_APP_KEY_STAGE=test-stage-key`로 실행한다.
- 영향/롤백: 하단 선택 표시만 변경하며 각 탭 탐색/선택 날짜·상단 친구/그룹 세그먼트·domain state/API/DB/env는 유지한다. 이번 이동 배경·색상 보간·추가 검증·문서만 되돌린다. 실기기/VoiceOver 인수는 별도이며 최종 결과는 WORKLOG를 따른다.

## 친구·그룹 탭 좌우 스와이프 (2026-11-12)

- 목적/Behavior change: ADR-0061. FriendListPage 본문에서 왼쪽으로 쓸면 그룹, 오른쪽으로 쓸면 친구로 전환한다. 상단 CupertinoSlidingSegmentedControl 탭도 유지하며 PageView의 현재 페이지와 선택 표시·제목·추가/초대 액션을 동기화한다.
- 흐름/상태: MainTabPage 친구 영역 → FriendListPage → PageView(친구/그룹). PageController와 선택 상태는 페이지 내부 UI state이며 dispose에서 컨트롤러를 해제한다. 파일 내부 `_KeepAliveSection`이 AutomaticKeepAliveClientMixin으로 두 목록의 state/스크롤 위치를 보존한다. 그룹은 처음 선택될 때 생성하며 실제 GroupRoomListView/미리보기 분기와 기존 provider/API·권한·라우트는 유지한다. 세그먼트 탭은250ms easeOutCubic 이동, 동작 줄이기에서는 jumpToPage로 즉시 전환한다. 본문 세로 스크롤과 기존 헤더 배경 고정을 유지한다.
- 검증/파일: 기존 friend_list_page_test.dart를 확장해390x800·375x667·844x390에서 실제 양방향 드래그·탭·선택 표시/헤더 액션 동기화·세로 스크롤/복귀 위치·그룹 최초 요청1회, 다크 테마/글자2배/동작 줄이기를 확인한다. 기존 group_calendar_preview_page_test.dart의 전환 후 검증은 이동 애니메이션 종료까지 기다린다. 신규 파일/의존성은 없다. 실행: `flutter test --no-pub test/features/friend/presentation/pages/friend_list_page_test.dart --dart-define=KAKAO_NATIVE_APP_KEY_STAGE=test-stage-key`; 실제 API 분기는 `--dart-define=GROUP_API_ENABLED=true`를 추가하며 서버는 모의한다.
- 영향/롤백: UI 전환만 변경하며 DB/env·domain state·다른 미커밋 작업은 보존한다. 이번 PageView/keep-alive·추가 회귀·문서만 되돌린다. 최종 검증 결과는 WORKLOG를 따른다.

## 메인 캘린더 남은 일정 공간과 작은 화면 경계 (2026-11-12)

- 최신 정책/Behavior change: ADR-0060. 사용자 정정에 따라 아래40% 정책은 폐기했다. 일정/근무 설정 카드는 달력을 배치한 뒤 실제 본문에서 남은 높이를 Expanded로 채운다. 비율/고정280px로 정상 세로 화면의 카드 높이를 정하지 않는다.
- 원인/흐름: 기존 본문580px 미만 전체 스크롤 분기는320x568 기기에서 본문371px보다 달력204+간격24+카드280=508px를 크게 만들어 전체를 스크롤하게 했다. 현재 LayoutBuilder는 본문 높이에서 글자 배율 기준 최소 일정144px와 기존 간격4/16px를 제외한 값을 달력의 maxHeight로 전달한다. ConstrainedBox/SingleChildScrollView는 달력이 짧으면 실제 콘텐츠 높이만 쓰고, 길면 달력만 스크롤한다. 바로 아래 일정 카드는 남는 높이를 전부 채우며 카드 하단은 탭 위16px다.144px는 최소 보호 공간이며 고정 카드 높이나 화면 비율이 아니다.
- 예외/영향: 달력 상한이100px(기본 연월 헤더60+요일32+하단8) 미만인 매우 낮은 본문 또는 scale(16)>20의 큰 글자는 기존 전체 스크롤/scale(280) 접근성 경로를 유지한다. 일반 작은 세로 화면에는 적용하지 않는다. 기본 달력 행 높이·750px 미만2주·형식/확장·근무 설정 전환·목록 내부 스크롤·삭제 오버레이/헤더 배경은 유지한다. 친구/그룹·라우트/권한/analytics·provider/API/DB/env 변경은 없다.
- 검증/산출물 역할·의존성·사용 예: 기존 calendar_page_test.dart는6개 크기의 남은 공간·4/5/6주 실제 탐색·형식/근무 설정과 낮은 가로/큰 글자 예외를 검증한다. 기존 `artifacts/calendar_schedule_ratio_2026-11-12/render_test.dart`를 현재 남은 공간 검증용으로 갱신했으며 같은 Flutter/Riverpod/MainTabPage/Audit fixtures/EditRenderService/번들폰트에 의존한다. `flutter test --no-pub artifacts/calendar_schedule_ratio_2026-11-12/render_test.dart --dart-define=KAKAO_NATIVE_APP_KEY_STAGE=test-stage-key`는 새 `artifacts/calendar_remaining_space_2026-11-12/`에8조건 기본·6조건 근무 설정·6주 월 전후의 PNG16개/measurements.json을 생성한다. 이전40% PNG는 당시 기록으로 보존한다. 상단47/하단34px 안전영역·정확한 MediaQuery 크기로 작은 화면의 실제 목록 스크롤/달력 고정·탭 경계와 월6주의 최소 카드144px/달력 스크롤을 확인한다.
- 결과/한계/롤백: 최종 WORKLOG를 따른다. 실기기/VoiceOver 인수는 별도다. 이번 메인 레이아웃·검증/렌더·문서만 되돌리고 기존 미커밋 일정 편집/삭제·서버 변경은 보존한다.

## 메인 캘린더 하단 일정 영역 비율 (2026-11-12, 폐기된 이전 기록)

- 상태: 사용자 정정으로 ADR-0060이 대체한다. 아래40% 구현/검증은 과거 작업 기록이며 현재 정책이 아니다.

- 목적/Behavior change: ADR-0059. CalendarPage의 일정/근무 설정 카드 높이는 헤더·안전영역·하단 탭을 제외한 실제 본문 LayoutBuilder 높이의40%다. 이전 달력 고정 높이 이후 남은 공간을 모두 채우던 방식과 본문580px 전환 기준을 대체한다.40%는 사용자 요구인 화면별 비율 통일을 구현하기 위해 선택한 초기 UI 값이며 지정받은 수치는 아니다.
- 흐름/영향: 본문 Column → Expanded(달력 전용 SingleChildScrollView) → 기존4px 간격 → SizedBox(본문 높이×0.4, 일정/근무 설정 공용 슬롯) → 기존16px 하단 여백. 달력은 기존 행 높이·750px 미만2주·월/2주/주·확장/compact·월 탐색을 유지한다. 달력이 상단 슬롯보다 크면 달력만 세로 스크롤하고 일정 카드는 고정한다. 일정 목록의 내부 스크롤·삭제 토스트 오버레이·헤더 배경 고정도 유지한다. 작은 화면에서는 목록 일부만 동시에 보일 수 있고,2주/compact 달력이 짧으면 상단 슬롯 안의 여백이 늘어난다.
- 접근성 예외:40% 높이가 textScaler.scale(144) 미만이거나 scale(16)>20이면 기존 전체 스크롤/scale(280) 카드로 전환해 헤더·목록·추가/완료 버튼 접근을 보장한다. 가로/큰 글자에서는 비율 고정보다 조작 가능성을 우선한다. 친구/그룹 공용 위젯·라우트/권한/analytics·domain state/provider 수명·API/DTO/DB/env는 변경하지 않는다.
- 검증/파일 역할: 기존 calendar_page_test.dart는 실제 번들 폰트를 로드하고6개 화면 크기·실제 월 탐색으로4/5/6주·형식/근무 설정 전환의 카드 Rect 동일과 가로/큰 글자 fallback을 확인한다. 헤더 회귀는 일정 카드 안의 목록만 정확히 찾아 스크롤한다. 신규 `artifacts/calendar_schedule_ratio_2026-11-12/render_test.dart`는 Flutter test/Riverpod/실제 MainTabPage·기존 Audit fixtures/EditRenderService·번들폰트에 의존하는 모의 API 렌더러다. `flutter test --no-pub artifacts/calendar_schedule_ratio_2026-11-12/render_test.dart --dart-define=KAKAO_NATIVE_APP_KEY_STAGE=test-stage-key`로 PNG10개/measurements.json을 생성한다. 표면과 MediaQuery 크기를 일치시키고 상단47px/하단34px 안전영역을 주입한다.6개 세로 화면의40%·탭 위 배치/추가 버튼과 가로/큰 글자 예외,6주 월의 실제 탐색/달력 스크롤 전후 카드 Rect를 확인한다. 과거 렌더 산출물은 보존한다.
- 결과/한계/롤백: 최종 검증 결과는 WORKLOG를 따른다. 실제 기기 조작/VoiceOver 인수는 별도다. 이번 메인 레이아웃·추가 검증/렌더·문서만 되돌리고 기존 미커밋 일정 입력/수정/삭제·서버 작업은 보존한다.

## 캘린더 헤더 배경 고정 (2026-11-12)

- 후속 범위 확대: 사용자가 친구·그룹 탭 목록도 같은 배경 고정을 요청했다. 두 목록이 공유하는 `FriendListPage.navigationBar`에 동일한 automaticBackgroundVisibility=false·backgroundColor=AppTheme.background_color·border=null을 적용한다. `친구`/`그룹 방` 제목 전환·추가/초대 액션·IndexedStack 스크롤 위치 보존·새로고침/페이지네이션·GROUP_API_ENABLED의 실제/미리보기 분기는 유지한다. 아래 네 캘린더 외에 이 목록 헤더도 ADR-0044의 자동 전환 예외다.
- 후속 신규 검증 파일 역할/의존성/사용 예: `test/features/friend/presentation/pages/friend_list_page_test.dart`는 실제 FriendListPage·WidgetTester/Riverpod·AppTheme와20명 친구/20개 그룹을 반환하는 모의 FriendService/GroupRepository에 의존한다. 친구 목록 실제 스크롤·그룹 전환·실제 그룹 스크롤/맨 위 복귀·친구로 복귀 후 위치/헤더 보존을 확인한다. 기본 빌드는 미리보기 카드/목록 제스처와 전환을 검증하며 카드1개라 실제 양수 스크롤은 요구하지 않는다. `flutter test --no-pub test/features/friend/presentation/pages/friend_list_page_test.dart --dart-define=KAKAO_NATIVE_APP_KEY_STAGE=test-stage-key`로 기본 경로를, 여기에 `--dart-define=GROUP_API_ENABLED=true`를 더해 실제 API 목록 경로를 검증한다. 서버 요청은 모의하며 신규 API/provider/라우트는 없다. 최종 결과/롤백은 WORKLOG의 후속 항목을 따른다.
- 최신 정책/Behavior change: ADR-0058. CalendarPage·FriendCalendarPage·GroupCalendarPage·GroupCalendarPreviewPage는 헤더를 `AppTheme.background_color`로 고정한다. `CupertinoNavigationBar.automaticBackgroundVisibility=false`와 `border=null`을 함께 지정해 일정/구성원 목록의 세로 스크롤로 흰 재질·하단 경계선이 나타나지 않는다. 아래 ADR-0044의 공통 자동 전환 설명에 대한 캘린더 화면 예외다. 작은 화면의 메인 전체 스크롤에서도 같은 배경을 유지한다.
- 확인된 원인: 로컬 Flutter SDK의 nav_bar.dart는 depth0 ScrollUpdateNotification의 extentBefore를 헤더 아래 스크롤 여부로 사용한다. 실제 목록과 헤더의 겹침은 확인하지 않으므로 고정 달력 아래 목록도 배경 보간을 유발했다. 디버거에서 친구 목록161.17px 이동·달력 Rect 동일·헤더 BoxDecoration의 색상/경계 변경을 확인했고 수정 전 회귀 테스트도 같은 차이로 실패했다.
- 영향/흐름: 네 페이지의 기존 navigationBar 표시 설정만 변경한다. 공통 테마·다른 페이지의 자동 배경 전환·제목/뒤로가기/설정 버튼·기존 달력/목록/탭 구조·provider/라우트/API/DB는 유지한다. 반투명 공통색을 항상 표시하는 대신 기존 정지 상태의 불투명 배경을 사용한다.
- 신규 파일 역할/의존성/사용 예: `test/helpers/calendar_header_assertions.dart`는 Flutter WidgetTester/Cupertino/AppTheme에 의존하는 공용 회귀 도우미다. `verifyCalendarHeaderOnScroll(tester, calendar: ..., list: ...)`로 실제 세로 스크롤과 맨 위 복귀 전후의 헤더 색상·경계/달력 Rect를 확인한다. 네 기존 페이지 테스트가 각 모의 서비스/repository와 실제 화면으로 호출한다. 실행 예: `flutter test --no-pub test/features/friend/presentation/pages/friend_calendar_page_test.dart --dart-define=KAKAO_NATIVE_APP_KEY_STAGE=test-stage-key`.
- 테스트/한계/롤백: 최종 결과는 WORKLOG 완료 항목을 따른다. 실제 기기 인수는 별도다. 이번 네 헤더 설정·추가 회귀/도우미·문서만 되돌리며 기존 미커밋 일정 편집/삭제/피커 작업은 보존한다.

## 되돌리기 토스트 아래로 쓸어 닫기 (2026-11-12)

- 최신 정책/목적: ADR-0057. 메인 삭제 토스트를 아래로 끌어 화면에서 숨길 수 있다. 닫기는 표시만 바꾸며 기본3초/접근성 탐색10초 뒤 DELETE 예약과 묶음 정책을 유지한다. 되돌리기 버튼만 명시적으로 미전송 삭제를 취소하며 기존 앱 비활성화/dispose/계정 전환 취소·서버 실패 복귀는 그대로다.
- 흐름/영향: CalendarDeleteToast는 down 방향 Dismissible과 필수 onDismiss를 제공한다. 높이50% 또는 Flutter 기본 아래 fling 판정으로 닫고, 위/가로·짧은 끌기는 유지/복귀한다. 수축 없이 이동/복귀180ms·동작 줄이기0ms다. 제스처 안의 Semantics 경계로 접근성 dismiss와 메시지 liveRegion·독립 Undo 버튼을 유지한다. CalendarPage는 알림 revision별 숨김 상태를 삭제 pending map/타이머와 분리하고 추가 삭제마다 새 알림을 띄운다. 이전 알림의 늦은 닫기 콜백은 현재 알림을 숨기지 않는다. 기존 Stack 오버레이 위치·본문/카드/탭 배치는 유지하며 서버/API/DB·라우팅/provider는 바꾸지 않는다.
- 검증/산출물 역할·의존성·사용 예: 기존 페이지 회귀에 실제 아래 끌기/버튼과의 판정·위/가로/짧은 복귀·삭제 예약/오류 복귀·추가 삭제 알림·늦은 콜백·실제 semantics dismiss/동작 줄이기 검증7개를 추가했다. 기존 입력 렌더러의 `TOAST_DISMISS_RENDER_OUTPUT` 옵션으로 실제 MainTabPage/모의 service/번들폰트에 의존하는7조건의 표시/드래그/닫힘 PNG21개와 measurements.json을 생성한다. 예: `TOAST_DISMISS_RENDER_OUTPUT=artifacts/toast_dismiss_2026-11-12 flutter test --no-pub artifacts/calendar_input_flow_2026-11-12/render_test.dart --dart-define=KAKAO_NATIVE_APP_KEY_STAGE=test-stage-key`. 이전 산출물은 보존하며 실제 서버 요청은 페이지 모의 테스트로 검증한다.
- 한계/롤백: 실기기·VoiceOver 인수는 별도다. 최종 테스트/정적 분석 결과는 WORKLOG를 따른다. 이번 토스트 제스처/표시 상태·회귀/렌더 옵션·문서 추가분만 되돌리고 기존 미커밋 입력/공개 레벨/서버 작업은 보존한다.

## 날짜 확인·오늘 위치·피커 시트 끌어 닫기 (2026-11-12)

- 최신 정책: ADR-0056. 아래 과거 날짜 탭 즉시 반환 설명을 대체한다. 시작/종료 행 구분·제목 완료 안내·시간 휠/종일·공개 레벨1~5는 유지한다.
- 날짜/입력 흐름: DatePickerSheet의 날짜 탭은 시트 내부 _selected_date와 선택 표시/날짜 요약만 바꾼다. 오늘도 선택일과 표시 월을 갱신할 뿐 닫지 않는다. 오늘은 월 내비게이션 오른쪽으로 옮기고 하단에는 취소/확인을 고정했다. 확인을 눌러야 date를 반환하고 팝업 전환 완료 후 해당 시간 휠을 연다. 취소/OS 복귀/바깥 탭/끌기 닫기는 null을 반환해 자동 진행을 중단한다. 확인한 날짜는 시간 취소 후에도 유지하고, 확인하지 않은 날짜/시간 변경은 폼에 반영하지 않는다. 부모 개인 일정 폼의 제목/입력은 유지한다.
- 신규 파일 역할/의존성/사용 예: `lib/features/calendar/presentation/widgets/picker_sheet_frame.dart`는 Cupertino/AppTheme와 ScrollController에 의존하는 공용 UI 프레임이다. DatePickerSheet/TimePickerSheet가 key_prefix·height·body·footer·onDismiss를 주입한다. 예: 날짜 시트는 `onDismiss: _cancel`과 확인/취소 footer를 전달한다. 최대폭560/화면 높이·SafeArea/상단 반경28을 유지하고 손잡이44px·스크롤 본문·고정 footer를 구성한다. 날짜는6행과 본문 기준 높이, 시간은기존520px 기준을 사용한다. 새 provider/라우트/API 계약은 없다.
- 끌기 규칙: 본문 AlwaysScrollable+Clamping physics의 depth0·수직·dragDetails·최상단 음수 overscroll만 시트 이동으로 누적한다. 손잡이는 터치 시작부터 실제 이동량을 센다. 최대180px 이동·120px 이상 취소 닫기·짧은 복귀180ms/동작 줄이기0ms다. 본문 중간은 내용만 스크롤하며 휠의 중첩 알림·달력 가로 스크롤·프로그램 이동은 무시한다. 닫기/확인 중복 pop을 방지하고 프레임 dispose 시 controller를 정리한다. 기존 개인 일정 폼의120px 정책과 맞추되 그 폼을 리팩터링하지 않았다. 공용 시간 피커의 근무 타입도 끌기 취소를 공유한다. 연월 빠른 이동 시트 자체는 이번 변경 대상이 아니다.
- 신규 검증 파일 역할/의존성/사용 예: `test/features/calendar/presentation/widgets/picker_sheet_drag_test.dart`는 실제 날짜/시간 팝업·Flutter WidgetTester/intl/기존 AppTheme에 의존해 손잡이/본문 충분한 끌기·짧고 빠른 복귀/값 보존·119/121px·큰글자 본문 중간·휠/달력 가로 분리를16개로 확인한다. 루트에서 `flutter test --no-pub test/features/calendar/presentation/widgets/picker_sheet_drag_test.dart --dart-define=KAKAO_NATIVE_APP_KEY_STAGE=test-stage-key`로 실행한다. 기존 날짜/폼/메인 테스트는 확인 확정·오늘 위치·끌어 취소 후 폼 저장값을 검증한다.
- 렌더 역할/의존성/사용 예: 기존 `artifacts/calendar_input_flow_2026-11-12/render_test.dart`에 PICKER_CONFIRM_RENDER_OUTPUT을 추가했다. 예: `PICKER_CONFIRM_RENDER_OUTPUT=artifacts/picker_confirm_drag_2026-11-12 flutter test --no-pub artifacts/calendar_input_flow_2026-11-12/render_test.dart --dart-define=KAKAO_NATIVE_APP_KEY_STAGE=test-stage-key`. 기존 MainTabPage/모의 service/번들폰트 의존성으로 PNG24개·measurements.json을 생성하며 과거 PNG는 보존한다. 토스트/날짜/시간/공개 범위와 일반 미확정 날짜·70px 드래그를 렌더하고 확인 높이/하단·오늘이 달력 위에 있는지·입력 연결/복귀·예외를 검사한다.
- 영향/한계/롤백: 전체 Flutter362 pass/기존 skip1·관련97 pass·렌더1 pass, 변경 Dart9개 분석 진단0건/포맷 변경0건이다. 확인48px/큰글자72px·화면 내 하단·오늘 상단 위치와 예외/조작 경고0건을 확인했다. 날짜/시간/폼 연결·관련 회귀/렌더·문서만 변경했다. 기존 미커밋 서버/DB·공개 레벨1~5·토스트/일정 수정 작업은 보존한다. 최종 검증은 WORKLOG를 따른다. 실제 OS/기기/VoiceOver·서버 인수는 별도이며 전체 다크 테마나 기존 메인 글자3배 문제를 수정하지 않았다. 이번 확인/배치/공용 프레임과 관련 추가분만 되돌린다.

## 개인 일정 공개 레벨1~5 (2026-11-12)

- 기획/최신 정책: ADR-0055. 친구 레벨0은 근무표만 열람하며 개인 일정은1~5·기본1이다. 아래 과거0~5·모든 친구 기본 설명보다 이 정책을 우선한다. 근무표 visibility_level=0·친구 friend_level0~5와 can_view/private는 유지한다. 기존 친구 설정0의 근무표만 공유 설명은 이미 일치해 변경하지 않았다.
- UI/흐름: PersonalEventFormModal의 생성 기본값·레벨 선택/클램프·접근성 감소 경계를1로 바꿨다. 최신 레벨 UI는 ADR-0141의 공용 LevelSelector를 따른다.1~5의 기존 레벨 문장을 사용하며0 옵션/모든 친구 설명을 제거했다. private 전환은 레벨을 보존한다. 기존0 일정은 읽기를 유지하고 편집 시1 이상으로 보정/저장 안내를 제공한다. 원본 모델/캐시는 저장 전까지 유지하며0→1 보정은 편집 변경에 포함된다. CalendarService 생성/수정 진입에서0/-1/6 등을400 INVALID_VISIBILITY_LEVEL로 차단해 HTTP 요청을 보내지 않는다.
- 서버/DB: 인접 서버의 route/service·Event ORM min1/max5/default1·OpenAPI와 신규 DDL/정본 도면·로컬 AGENTS DDL을 맞췄다. 새 `restrict_event_visibility_levels.sql`은 기존 events0만1로 보정하고 default1/ck_events_visibility BETWEEN1AND5를 적용한다. transaction·lock_timeout·예상 밖 범위 preflight/재실행을 지원하고 private/소유자/ID·시각·근무표/친구 설정·공개 view는 보존한다. 역할·의존성·적용 예/배포 순서·구형 요청 호환·롤백은 [서버 공개 레벨 가이드](../../shift_calendar_server/_docs/EVENT_VISIBILITY_GUIDE.md)를 따른다. 서버 코드 배포와 SQL 적용 전에는 원격 기존0 노출이 해소된 것으로 간주하지 않는다.
- 파일/검증: 기존 폼/서비스·폼/서비스 회귀와 캘린더 입력 렌더러를 갱신했다. 기존 렌더러는 EVENT_VISIBILITY_RENDER_OUTPUT을 지정하면 공개 범위만7조건으로 출력하고 min/max/default를 측정한다. 예: `EVENT_VISIBILITY_RENDER_OUTPUT=artifacts/personal_event_visibility_2026-11-12 flutter test --no-pub artifacts/calendar_input_flow_2026-11-12/render_test.dart --dart-define=KAKAO_NATIVE_APP_KEY_STAGE=test-stage-key`. 새 PNG7개/measurements.json의 역할은 실제 메인 폼에서1~5/default1과0 미노출을 시각/수치로 확인하는 것이며 기존 Flutter/Riverpod·모의 서비스/번들폰트에 의존한다. 과거 PNG는 보존했다. 루트 schema/visibility_flow.drawio는 레벨 의미만 갱신하고 기존 전체 구조 차이는 유지한다.
- 결과/한계/롤백: 전체 Flutter343 pass/기존 skip1·폼/서비스61 pass·시각 렌더1 pass, 서버 관련 HTTP12/격리 PostgreSQL9 pass. 서버 전체의 기존17개 실패는 변경 전후 동일하고 신규 실패0개다. 상세 분석/포맷·한계는 WORKLOG를 따른다. 서버 배포/운영 SQL 적용·원격/실기기 인수/커밋·푸시는 하지 않았다. 이번 레벨 정책 관련 변경만 되돌리되 보정된 데이터와 private/ACL을 다시 공개하는 롤백은 하지 않는다.

## 삭제 오버레이·개인 일정 캘린더와 입력 단계 (2026-11-12)

- 최신 정책: ADR-0053/0054를 따른다. 아래 기존5초·하단 슬롯 토스트와 날짜 휠 설명은 당시 기록이며 이번3초·오버레이·캘린더 선택이 대체한다.
- 토스트/상태: CalendarPage는 기존 본문을 Stack의 원래 크기로 배치하고 Positioned(left/right/bottom16)의 토스트를 겹친다. 본문/일정 카드·추가 버튼의 좌표/크기와 스크롤 모드가 바뀌지 않는다. 토스트 밖 터치를 막는 배리어는 없다. 기본3초/접근성 탐색10초, 묶음 되돌리기·서버 DELETE 지연·실패 복귀·계정/revision·미전송 예약 취소 수명은 기존과 같다. 사용자가 앱 종료 제약을 수용해 영속 큐는 추가하지 않는다. 토스트는 잠시 본문 일부를 덮을 수 있으며 탭 위16px 간격과 SafeArea를 지킨다.
- 날짜/시간: 기존 DatePickerSheet 내부를 TableCalendar 월간 달력으로 교체했다. 날짜 셀을 누르면 즉시 반환하며 기존 날짜 적용 버튼은 제거했다. 요일/선택일·오늘·월 스와이프/화살표·헤더의 기존 YearMonthPickerSheet 빠른 이동과 범위 제한을 제공한다. 일요일/토요일 의미 색상을 유지하고 날짜 셀은 전체 날짜/선택/활성 상태와 탭 semantics를 제공한다. 큰 글자의 두 자리 날짜는 셀 안에서 축소해 줄바꿈/잘림을 막는다. 시간은 기존24시간 휠을 유지하며 스크롤 본문/고정 취소·적용으로 작은/가로/큰 글자에서도 조작할 수 있다. 두 피커 모두 화면 높이/안전영역과 최대폭560을 사용하고 팝업이 완전히 닫힌 뒤 값을 반환한다.
- 입력 안내: 신규 제목의 키보드 완료 → 시작일 캘린더 → 시작 시간 휠 → 종료 시간 휠 → 공개 범위로 스크롤한다. 당일 종료를 기본으로 불필요한 종료 날짜 단계를 줄이고 여러 날 일정은 종료일에서 직접 선택한다. 종일이면 제목 완료 → 시작일 → 종료일 → 공개 범위로 시간을 건너뛴다. 직접 날짜 변경은 해당 시간만 자동으로 열며 수정 모드에 전체 생성 안내를 강제하지 않는다. 빈 제목은 오류/제목 포커스를 유지한다. 각 피커의 취소/OS 복귀는 안내를 중단하고 기존 입력을 보존한다. 신규 안내에서 시작 시각이 종료 이상이면 종료 기본값을 시작+1시간(자정 넘어가면 다음 날)으로 제안한다. 수동 입력의 시간 검증·기존 수정 시각 정밀도·종일 종료 의미는 유지한다. 피커 중복 진입/닫기와 disposed 후 후속 진입을 막는다.
- 영향/파일 역할: CalendarPage·DatePickerSheet·TimePickerSheet·PersonalEventFormModal과 기존 페이지/날짜/폼 회귀를 갱신했다. 공용 시간 피커를 사용하는 근무 타입은 새 높이/스크롤과 전환 완료 대기를 공유하되 선택 계약은 유지한다. 서버/API DTO/DB/env·provider 수명·라우팅·analytics와 기존 미커밋 수정 기능은 보존한다. 날짜 피커는 이미 사용 중인 table_calendar와 YearMonthPickerSheet, 시간 피커는 기존 CupertinoDatePicker에 의존한다.
- 신규 파일 역할/의존성/사용 예: `artifacts/calendar_input_flow_2026-11-12/render_test.dart`는 실제 MainTabPage·기존 Audit fixtures/모의 EditRenderService·번들폰트·Flutter test/Riverpod로 토스트와 캘린더/휠/공개 범위 PNG22개·measurements.json을 생성한다. 루트에서 `flutter test --no-pub artifacts/calendar_input_flow_2026-11-12/render_test.dart --dart-define=KAKAO_NATIVE_APP_KEY_STAGE=test-stage-key`로 재생성한다. 320/375/390px·큰글자2배·가로/태블릿·다크/동작줄이기에서 토스트 전후 달력·카드 Rect 동일·탭 간격·버튼 높이·예외와 실제 입력 연결을 검사한다. 과거 삭제 토스트/폼 렌더 파일과 PNG는 당시 기록으로 보존한다.
- 검증/한계/롤백: 최종 전체331 pass/기존 skip1·관련 입력/페이지76개/렌더1개 통과, 변경 Dart8개 분석 진단0건·포맷 변경0건이다. 실제 메인7조건/PNG22개에서 예외0건·토스트 전후 달력/카드 Rect 동일과 입력 연결을 확인했다. 상세는 WORKLOG를 따른다. 실기기 키보드/VoiceOver/실서버 인수를 대체하지 않는다. 기존 메인3배 넘침과 앱 전체 다크 테마는 범위 밖이다. 이번 토스트 시간/배치·공용 피커·입력 연결 및 관련 회귀/렌더·문서 추가분만 되돌린다.

## 메인 일정 삭제 토스트와 되돌리기 (2026-11-12)

- 목적/Behavior change: ADR-0052에 따라 본인 개인 일정과 근무를 왼쪽 스와이프하면 즉시 메인 목록/일정 수·근무 배지에서 숨기고 `일정을 삭제했어요. / 되돌리기` 토스트를 하단 탭 위에 표시한다. 기본5초, 접근성 탐색10초이며 연속 삭제는 묶어서 표시하고 마지막 삭제부터 시간을 다시 센다. 되돌리기는 미확정 묶음 전체를 복원한다. 아래 이전 삭제 중 행 표시·즉시 DELETE 설명보다 이 정책을 우선한다.
- 흐름/상태: CalendarPage UI pending maps → Timer → 기존 CalendarService.deleteEvent / WorkShiftService.deleteWorkShift → 성공 후 CalendarRangeNotifier.removeEvent/removeWorkShift → 그룹 캐시 무효화. 유예·요청 중 대상은 ID로 필터링하되 원본 domain 캐시는 보존한다. 여러 날짜 일정/재조회도 같은 ID를 숨긴다. 취소는 UI 필터만 제거해 원본 ID·private·시각·레벨·장소/메모·근무 schedule 참조를 보존하며 생성/복원 API를 호출하지 않는다. notifier는 진행 중 GET별 근무 변경도 보정해 늦은 응답이 성공한 삭제를 복구하지 않게 한다.
- 수명/오류: 시간이 지나 서버 요청을 시작하면 되돌리기 토스트가 닫힌다. 실패한 항목은 다시 표시하고 오류 문자열은 중복 없이 한 다이얼로그에 모은다. EVENT_NOT_FOUND는 기존처럼 제거/안내, INVALID_EVENT_ID는 재조회다. 앱 inactive/hidden/paused/detached와 페이지 dispose는 미전송 예약을 취소하고, 계정 변경은 타이머/대기·진행 UI 상태를 비우고 revision을 증가시킨다. 이미 보낸 요청은 취소하지 못하지만 이전 계정/revision의 완료 결과는 반영하지 않는다. 메인 탭은 IndexedStack으로 유지되므로 탭 변경 중에도 카운트다운은 계속된다. 영속 삭제 큐/새 provider·라우트·analytics·서버/DB/env 변경은 없다. 근무 삭제 대기/요청 중 입력 진입만 잠가 동일 근무 재저장 경합을 막는다.
- UI/신규 파일 역할·의존성·사용 예: `lib/features/calendar/presentation/widgets/calendar_delete_toast.dart`는 Cupertino/AppTheme만 사용하는 표시 전용 위젯이다. CalendarPage가 count/onUndo를 주입하고 타이머를 소유한다. 어두운 불투명 토큰 표면/흰 글자·최소48px 버튼·liveRegion을 사용하며 좁은 화면/큰 글자에서는 문구와 버튼을 세로로 배치한다. 메인 레이아웃의 하단 슬롯/SafeArea에 배치해 목록·추가하기·탭을 가리지 않는다. 친구/그룹 읽기 전용 화면에는 추가하지 않는다.
- 검증/신규 산출물 역할·의존성·사용 예: 기존 calendar_page_test/calendar_range_notifier_test가 유예 경계·취소/원본 보존·재조회/다일·연속/혼합 삭제·오류/404·계정·dispose/앱 수명·접근성/레이아웃·늦은 GET을 검증한다. `artifacts/calendar_delete_undo_2026-11-12/render_test.dart`는 실제 MainTabPage·번들 Cafe24/Cupertino 폰트·Flutter test/Riverpod·기존 design_update fixtures와 personal_event_edit의 EditRenderService를 재사용해 토스트 PNG/measurements.json을 생성한다. 모의 API만 사용하며 루트에서 `flutter test --no-pub artifacts/calendar_delete_undo_2026-11-12/render_test.dart --dart-define=KAKAO_NATIVE_APP_KEY_STAGE=test-stage-key`로 재생성한다. 크기/배율·토스트 하단/탭 상단·버튼 높이·예외를 기록한다. 최종 전체321 pass/기존 skip1·관련40 pass·변경6개 분석 진단0건이다. 토스트 단독은 글자3배·라이트/다크/안전영역을 포함한32조건, 실제 메인 PNG7개는 글자2배까지 확인했다. 메인3배는 삭제 전부터65px 수평 넘침이 있어 기존 화면은 범위 밖으로 보존했다. 다크는 토스트 검증 범위이며 전체 앱 테마/실기기·VoiceOver/실서버 인수를 대체하지 않는다. 상세 수치와 한계는 WORKLOG를 따른다.
- 롤백: 이번 페이지 삭제 예약/필터·토스트 위젯·근무 조회 보정·관련 회귀/렌더·문서 추가분만 되돌린다. 기존 미커밋 개인 일정 수정·API/폼과 사용자 데이터를 보존한다.

## 개인 일정 탭 수정 구현 (2026-11-12)

- 동작: 메인의 본인 개인 일정 행 전체를 누르면 기존 값을 채운 `개인 일정 수정` 시트를 연다. 오른쪽은 연필/수정 표시이며 왼쪽 스와이프 삭제·둥근 빨간 배경을 유지한다. 충분한 폭에서 삭제 문구, 요청 중 spinner/삭제 중·탭 차단, 스크린리더 삭제 액션을 제공한다. 근무·친구/그룹에는 편집 진입을 추가하지 않는다.
- 흐름: CalendarPage → PersonalEventFormModal(initial_event/onUpdate) → UpdateEventRequest → CalendarService.updateEvent → PUT /events/{event_id} → CalendarRangeNotifier.replaceEvent → 목록/일정 수. 수정 응답 ID/private를 확인하고 그룹 캘린더 캐시를 무효화한다. 선택일이 새 기간에 포함되면 날짜를 유지하고 기간 밖이면 새 시작일로 이동한다. 비교 전 선택일을 날짜로 정규화한다.
- 입력/오류: PersonalEventFormValue를 생성/수정 DTO의 공통 값으로 두고 기존 생성 onSave/CreateEventRequest 반환 계약은 보존했다. 수정 DTO는 장소/메모 null 삭제를 명시한다. 종일 배타적 종료를 표시용 종료일로 역변환하고 미변경 시각의 초/밀리초를 보존한다. 변경 없으면 저장 비활성, 저장 실패는 입력/재시도와 목록 다시 확인을 제공한다. 404는 로컬 제거·안내 후 닫는다. 저장 중 이탈/중복 차단과 기존 확인 없는120px 닫기를 유지한다.
- 상태: replaceEvent는 구 ID를 전체 날짜에서 제거하고 새 기간에 한 번의 state로 반영한다. 진행 중 GET별 mutation 보정으로 늦은 구응답이 수정/삭제를 되돌리지 못하게 한다. refreshMonth는 필요 시 서버 목록으로 해당 범위 일정을 교체한다. 요청 완료 시 mounted/계정을 확인하며 기존 autoDispose를 유지한다.
- UI 영향: 공용 CalendarEventItem의 시간/장소를 Wrap으로 바꿔 320px·큰 글자에서 넘침을 방지한다. 이 줄바꿈 보완은 공용 행을 쓰는 읽기 전용 화면에도 적용되지만 권한/동작은 유지한다. 무변경 저장은 보조색 라벨, 저장 중은 primary 바탕/spinner로 구분한다. ADR-0051과 [수정 API 계약](EVENT_API_GUIDE.md)을 따른다.
- 신규 파일 역할/의존성/사용 예: `artifacts/personal_event_edit_2026-11-12/render_test.dart`는 Flutter test/Riverpod·기존 Audit 인증/친구/알림/그룹 fixtures·실제 MainTabPage/CalendarPage·번들폰트·모의 service를 사용해 목록/수정/저장오류/스와이프/삭제 중과320/375/390px·큰 글자2배·키보드inset·가로·태블릿·동작줄이기 PNG19개와 measurements.json을 생성한다. 루트에서 `flutter test --no-pub artifacts/personal_event_edit_2026-11-12/render_test.dart --dart-define=KAKAO_NATIVE_APP_KEY_STAGE=test-stage-key`로 재생성한다. 원격 요청은 하지 않으며 측정값은 저장 높이/하단·뷰 크기·예외를 기록한다.
- 검증/한계/롤백: 최종 결과는 WORKLOG를 따른다. 인접 서버에 PUT·엄격한 검증·소유자/활성 조건부 UPDATE RETURNING·OpenAPI·실제 격리 PostgreSQL/HTTP 테스트를 추가했다. DB migration/env 변경은 없다. Stage/운영 배포·원격 인수/실기기·VoiceOver·다크 테마 검증은 수행하지 않았다. 수정 연결/DTO/service/cache·행 UX 보완과 관련 테스트/문서만 되돌리고 기존 폼 작업·생성/삭제/private 데이터·필터를 보존한다.

## 메인 캘린더 개인 일정 탭 수정 계획 (2026-11-12)

- 상태/목적: [PERSONAL_EVENT_EDIT_PLAN.md](PERSONAL_EVENT_EDIT_PLAN.md)는 구현 전 검토 기록이며 후속 구현은 상단 구현 절/ADR-0051을 따른다. 작성 당시에는 앱/서버 코드를 변경하지 않았다.
- 확인 사실: CalendarPage의 개인 일정 행에는 삭제 Dismissible만 있고 탭이 없다. 폼은 생성 초기값/CreateEventRequest만 지원하고 Flutter 및 인접 로컬 서버에는 개인 일정 수정 API가 없다. EventApiModel에는 편집 필드가 있지만 owner/updated_at이 없으며 addEvent만으로 기간 이동 시 구 날짜 항목을 제거할 수 없다.
- 제안/영향: 서버 PUT /events/{event_id}·JWT 소유권/soft-delete 검증·장소/메모 null 삭제·private 보존을 선행하고, 공용 폼 수정 모드·notifier 원자적 교체/늦은 GET 응답 보정·메인 탭 연결을 순서대로 구현한다. 기존 생성/삭제/근무·친구/그룹 읽기 전용·확인 없는 닫기 정책을 유지한다. 상세 API/선택일/시간·캐시/오류/인수·롤백은 계획 문서를 따른다.
- 수정/삭제 UX 보완 제안: 개인 일정은 행 탭으로 수정하고 기존 왼쪽 스와이프 삭제를 유지한다. 개인 일정의 왼쪽 chevron은 연필+수정으로 교체하고 근무 행은 유지한다. 빨간 삭제 배경은 충분한 폭에서 삭제 텍스트를 보완하며 별도 누르기 버튼으로 바꾸지 않는다. 삭제 중 행 잠금/피드백·스크린리더 삭제 액션·짧은 스와이프 복귀/탭 충돌 인수를 계획 3.1절에 기록했다. 당시 제안은 삭제 확인창·Undo를 추가하지 않았으며, 후속 삭제 되돌리기는 ADR-0052와 상단 토스트 절을 따른다. 구현/시각 검증 전 제안 기록이다.
- 파일 역할/의존성/사용 예: 신규 PERSONAL_EVENT_EDIT_PLAN.md는 현행 Flutter page/form/service/notifier·인접 서버 route/controller/service/OpenAPI·양쪽 drawio와 private 가이드에 근거한 공동 구현 계획이다. 구현 범위 분리·서버 계약 검토·테스트 인수에 사용하며 확정 전 제안과 확인 사실을 구분한다. 설계 확정 ADR은 구현 착수 시 추가한다.
- 검증/롤백: 코드와 계약·문서 링크 및 diff 정합성을 확인한다. 계획 문서 작업이므로 앱 테스트/원격 수정 API 인수는 수행하지 않는다. 이번 계획 파일과 컨텍스트/작업 기록 추가분만 제거하면 된다. 기존 미커밋 변경은 보존한다.

## 누적 작업별 커밋·푸시 검증 (2026-11-11)

- 기존 변경을 디자인 검토·공통 내비게이션/설정/그룹 UI·색상·근무 타입·프로필·개인 일정의 6개 커밋으로 나눠 origin/main에 푸시했다. 커밋별 컨텍스트·ADR·작업 기록과 시안/검증 산출물을 포함했고 앱 코드 추가 변경은 없다. 기존 ADR의 대체 안내와 아래 상세 UI/라우팅 설명의 정합성은 후속 문서 커밋으로 보존한다.
- 전체 Flutter 285 pass·기존 skip 1, 변경 Dart 51개 분석 진단 0건·포맷 변경 0건. 인덱스를 별도 디렉터리로 내보내 후속 기능 없이 내비게이션 14개·색상/기존 폼 40개·근무 타입 24개·프로필 30개가 통과했고, 그룹 플래그 활성 회귀 2개도 통과했다. 코드 원본/최종 인덱스 일치·측정 JSON 10개 파싱·diff 검사를 확인했다.
- 커밋 식별자·원격 일치 결과·검증 한계는 WORKLOG의 같은 날짜 완료 항목을 참조한다. 새 설계/정책은 추가하지 않았으며 실기기·원격 서버 인수는 기존 후속 과제로 유지한다. 롤백은 각 작업 커밋을 의존성 역순으로 git revert한다.

## 개인 일정 슬라이드업 모달과 인라인 공개 레벨 (2026-11-11)

- 최신 입력 디테일(ADR-0050): 날짜/시간 헤더 오른쪽 연도와 종료 아래 기간/다음날/종일 합계 설명을 제거했다. 날짜 선택기·서로 다른 연도의 날짜 버튼·접근성 연도와 시간 검증/종일 저장 의미는 유지한다. 장소·메모는 기본 펼침이며 접기/입력 보존을 지원한다. 공개 레벨은 double 시각 위치와0~5 int 선택/저장을 분리해 드래그 중 연속 이동하고 놓기/숫자 선택 시180ms easeOutCubic으로 정수 위치에 정렬한다. 동작 줄이기는 정렬 애니메이션을 생략하며 접근성 증감은1단위다. 레벨1~5 설명은 `내가 지정한 레벨이 N 이상인 친구에게 보여요.`로 간소화했다. 아래 이전 표시 설명 중 충돌하는 부분은 이 정책으로 대체한다.
- 파일 역할/재현: 기존 폼·폼/저장 회귀를 갱신했다. 기존 `artifacts/personal_event_sheet_2026-11-11/render_test.dart`는 기본 펼침 입력을 직접 검사하고 `PERSONAL_EVENT_RENDER_OUTPUT` 환경변수로 PNG/측정 출력 디렉터리를 바꿀 수 있다. 예: `PERSONAL_EVENT_RENDER_OUTPUT=/private/tmp/personal_event_details_2026-11-11 flutter test --no-pub artifacts/personal_event_sheet_2026-11-11/render_test.dart --dart-define=KAKAO_NATIVE_APP_KEY_STAGE=test-stage-key`. 기존 렌더 의존성은 동일하며 과거 PNG는 보존한다. 최종 검증/한계·롤백은 WORKLOG 최신 디테일 항목을 따른다.
- 목적/정책: 모달/공개 조절은 ADR-0047, 본문 끌기/확인 없는 닫기는 ADR-0048, 최소 끌기 거리는 ADR-0049를 따른다. CalendarPage의 기존 showCupertinoModalPopup(root, barrierDismissible=false)과 생성 콜백을 그대로 사용하고 기존 캘린더/탭을 dim 배경으로 남긴다. 본문/저장·모의/실서버 계약은 ADR-0046과 같다.
- 모달: 화면88%·최대폭560·상단반경28, 흰 표면·손잡이·중앙17px 제목·닫기48px이다. 키보드가 열리면 화면높이-상단안전영역-12-키보드 높이를 사용하고 시트 전체를 키보드 위에 둔다. 본문최대480/좌우24(360 미만20)·본문스크롤·하단 저장52 이상/안전영역을 유지한다. 손잡이 또는 본문 최상단 아래 끌기로 최대180px 이동하며 시트 이동량120 논리px 이상일 때만 닫는다. 속도가 빨라도120px 미만이면 복귀하며 입력을 보존한다(ADR-0049). 본문은 AlwaysScrollable+Clamping physics와 depth0/사용자 dragDetails/음수 OverscrollNotification/minScrollExtent를 확인해 목록 중간·중첩 스크롤·프로그램 이동을 구분한다. 위로 되밀면 이동량을 줄이며 동작 줄이기에서는 복귀 애니메이션을 생략한다. **Behavior change**: 내용 변경 여부/내용 버리기/계속 작성 확인 로직을 제거해 닫기 버튼·OS 복귀도 바로 닫고 미저장 입력은 사라진다. 저장 중 입력·닫기·중복 요청 차단과 저장 필수 검증은 유지한다. 이미 닫힌 route의 중복 pop을 방지한다. 바깥 탭은 기존처럼 닫지 않는다. 레벨 가로 드래그는 시트를 닫지 않는다.
- 공개 범위: 선택 시트를 없애고 친구에게 공개/나만 보기 세그먼트와 친구 공개 전용0~5 CupertinoSlider를 배치했다. 최신 연속 이동/정수 정렬은 ADR-0050을 따른다. 숫자0~5도 최소44px 버튼으로 선택할 수 있고 선택 숫자/트랙에 primary를 사용한다. 나만 보기에서는 슬라이더를 접되 _visibility_level을 보존해 다시 공개하면 복원한다. 설명은0에서 열람 허용된 친구,1~5에서 내가 지정한 최소 레벨을 표시한다. 기존 is_private boolean/레벨0~5·응답 확인·DTO/서버 정책·날짜 보정·dispose/provider 수명/analytics는 유지한다.
- 파일 역할/의존성/사용 예: 기존 personal_event_form_modal.dart는 시트 크기/키보드·손잡이/본문 overscroll·인라인 공개 컨트롤을 담당하며 CalendarPage 진입부는 유지한다. 기존 personal_event_form_modal_test.dart는 실제 popup·숫자/슬라이더·private 전환·손잡이/본문 상단 끌기·중간 목록/짧은 끌기 복귀·확인 없는 닫기/OS 복귀·바깥 탭/저장 차단을 검증한다. `artifacts/personal_event_sheet_2026-11-11/render_test.dart`는 기존 design_update 렌더러의 공개 모의 auth/calendar/friend/notification/group fixtures·실제 MainTabPage/CalendarPage·번들폰트를 사용해 실제 일정 추가하기 버튼을 누른다. 모의 createEvent는 저장 오류를 반환하며 원격 요청은 수행하지 않는다. Flutter test/Riverpod·모의 SharedPreferences에 의존하고 루트에서 `flutter test --no-pub artifacts/personal_event_sheet_2026-11-11/render_test.dart --dart-define=KAKAO_NATIVE_APP_KEY_STAGE=test-stage-key`로17개 PNG/measurements.json을 재생성한다. JSON은 시트상단/높이/하단·화면/글자배율/키보드·저장/입력 좌표·예외를 기록한다. 직전 시안/렌더는 당시 기록으로 보존한다.
- 검증/한계/영향/롤백: 최종 수치는 WORKLOG를 따른다. [슬라이드업 모달](../artifacts/personal_event_sheet_2026-11-11/normal.png), [인라인 레벨3](../artifacts/personal_event_sheet_2026-11-11/visibility.png), [나만 보기](../artifacts/personal_event_sheet_2026-11-11/private.png). 실제 캘린더 위젯/모의 키보드inset·API 기준으로 실제 OS/VoiceOver/원격 인증 사용자별 인수를 대체하지 않는다. 기존 라이트 테마 범위다. 이번 폼·회귀/렌더·문서만 되돌리며 서버/DB·기존 미커밋 작업은 보존한다.

## 개인 일정 행 중심 구도와 나만 보기 활성화 (2026-11-11)

- 목적/상태: ADR-0046의 직전 구도 기록이다. 후속 슬라이드업 모달/인라인 레벨은 상단 절과 ADR-0047을 따른다. 인접 서버의 Event.is_private·엄격 boolean 검증·createEvent/응답·친구/타인 그룹 view 필터·add_event_privacy.sql·EVENT_PRIVACY_GUIDE를 직접 확인했다. 원격 배포 완료는 사용자/서버 문서 기록이며 이 작업에서 별도로 원격 인증 저장/권한별 실응답을 확인한 것은 아니다.
- UI: 기존 카드 테두리/중첩 입력을 제거하고 흰 단일 바탕의 제목 → 날짜/시간 → 공개 범위 → 접는 장소/메모 → 하단 저장으로 구성했다. 제목26px 무배경·상단17px 본문 계열·본문16/보조14·좌우24(360 미만20)·최대480이다. 날짜/시간은 시작/종료 라벨·날짜·작은 시간 배경의 행이며 영역은0.5px 구분선, 영역간20px을 사용한다. 일반375/390px에서 장소/메모 진입까지 첫 화면에 보인다. 가용너비300 미만 또는16pt 확대크기20 초과 시 날짜/시간을 세로로 쌓는다. 연도는 영역 헤더에 보이며 시작/종료 연도가 다르면 날짜 버튼에 각각 연도를 표시한다. 실제 Cafe24/Cupertino·기존 색상/테마를 재사용하고 글로벌 테마는 변경하지 않았다.
- 상태/Behavior change: 나만 보기를 선택 시트의 실제 옵션으로 활성화하고 자물쇠·친구/그룹 미공개 설명을 표시한다. UI의 _is_private와 _visibility_level을 분리해 private를 선택해도 레벨을 보존하고 친구 공개로 되돌릴 수 있다. 생성 요청은 is_private boolean을 명시 전송한다(기존 공개 기본 false). API EventApiModel.isPrivate 및 그룹 domain GroupCalendarEvent.is_private/파서는 생략 응답을 false로 처리한다. private 생성 응답이 true가 아니면 CalendarService가 EVENT_PRIVACY_NOT_CONFIRMED를 반환하고 성공으로 닫지 않는다. 생성 후 결과 불일치이므로 저장 취소/보안 보장으로 해석하지 않으며 사용자는 목록에서 실제 공개 범위를 확인해야 한다. 서버 필터와 선배포 전제는 유지한다. 종일/기간·날짜 보정·입력 보존/이탈/로딩/재시도·dispose·provider/라우트·analytics 정책은 ADR-0045와 같다.
- 파일 역할/의존성/사용 예: 기존 personal_event_form_modal.dart의 구도/공개 선택, event_api_model.dart의 요청/응답 boolean, calendar_service.dart의 private 응답 확인, group_models.dart와 group_repository_impl.dart의 서버 필드 보존을 변경했다. 기존 폼·이벤트 모델·calendar service·그룹 repository 테스트에 true/false/생략·구형 호환·레벨 보존·선택 취소/공개 전환·생성 응답 불일치를 추가했다. 신규 `artifacts/personal_event_layout_2026-11-11/render_test.dart`는 직전 렌더러를 기반으로 실제 위젯/번들 Cafe24·Cupertino 폰트·Flutter test로17개 PNG/measurements.json을 생성한다. 루트에서 `flutter test --no-pub artifacts/personal_event_layout_2026-11-11/render_test.dart --dart-define=KAKAO_NATIVE_APP_KEY_STAGE=test-stage-key`로 재생성한다. 화면크기·글자배율·키보드inset·저장좌표/높이·입력좌표·예외를 기록하고 첫 화면의 추가정보 접근과 재페인트 후 저장 라벨 픽셀도 검사한다. 나만 보기 캡처는 예시 선택 상태이며 실제 서버 저장 캡처가 아니다. 이전 시안/렌더는 당시 기록으로 보존한다.
- 검증/영향/롤백: 최종 수치는 WORKLOG를 따른다. [새 기본 구도](../artifacts/personal_event_layout_2026-11-11/normal.png), [나만 보기](../artifacts/personal_event_layout_2026-11-11/private.png), [375px](../artifacts/personal_event_layout_2026-11-11/phone375.png). 기존 라이트 테마·모의 repository/위젯·키보드inset 범위이며 실기기/원격 권한별 인수를 대체하지 않는다. 서버/DB·기존 미커밋 작업은 보존한다. 이번 구도/boolean 연동·응답 확인·검증/문서만 되돌리고 서버의 private 컬럼·필터는 유지한다. 서버 요청서는 별도 외부 전달 없이 문서로 제공한다는 사용자의 후속 지시를 유지한다.

## 개인 일정 추가 재설계 구현과 나만 보기 서버 요청 (2026-11-11)

- 목적/상태: 첫 번째 재설계 적용 당시 기록이며, 후속 구도/나만 보기 활성화는 상단 절과 ADR-0046을 따른다. CalendarPage → 인증 후 기존 root showCupertinoModalPopup → 기존 CalendarService.createEvent/POST events → calendarRangeProvider 갱신 흐름과 별도 analytics 미도입을 유지했다.
- UI: 제목22px → 날짜/시간 카드(종일·시작/종료·기간) → 문장형 공개 범위 카드 → 접는 장소·메모 카드 → 하단 단일 일정 저장이다. 0~5 선택 시트와 can_view 전제를 포함한 설명을 사용하고 숫자 트랙·큰 선행 메모·장소 다이얼로그·반복 미지원 행을 제거했다. 뒤로가기는 기존 화살표/공통 내비게이션 재질을 사용한다. 좌우20(360 미만16), 본문최대480, 카드패딩/반경16·입력반경12·최소높이52, 섹션24·필드16, 상단20·영역18·본문16·보조14와 기존 AppTheme 색상/Cafe24를 사용한다. 날짜/시간은 카드 가용너비300 미만 또는16pt 확대크기20 초과 시 세로로 배치한다. 큰글자는 줄바꿈/세로확장하며 입력/오류를 스크롤한다.
- Behavior change: 선택정보는 기본 접힘·직접 입력이며 접어도 보존한다. 종일을 껐다 켜도 시간값을 보존한다. 기간/다음날 종료 안내, 제목/시간 인접 검증과 첫 오류 포커스/스크롤, 실패 시 입력 보존/하단 다시 저장, 실질 변경 후 이탈 확인을 제공한다. 본문 pointer 기반 아래로 끌어 닫기는 제거했으며 뒤로가기/OS maybePop이 확인 흐름을 따른다. 저장 중 입력·뒤로가기·중복 저장을 차단하고 성공/미변경 복귀는 확인하지 않는다. 키보드는 scaffold resize와 분리된 하단 저장으로 반영하며 안전영역을 유지한다. 날짜 양끝 선후 자동보정·초기 선택일09~10시/레벨0·UTC 전송·빈 선택정보 생략은 보존한다. 종일 배타적 종료는 날짜 생성자로 다음 날00:00을 계산한다.
- 상태/서버: controllers·focus nodes·scroll·입력 오류/상세 펼침·이탈/저장 상태는 화면이 소유하고 dispose한다. 기존 domain state/provider 수명과 생성 DTO/API는 유지한다. 현재 서버 Event 모델/생성/본인조회·친구/그룹 SQL·정본 뷰를 직접 확인했다. is_private가 없으므로 나만 보기는 선택 불가이며 서버 준비 중이라고 표시한다. 레벨5/범위 밖 숫자나 알 수 없는 필드로 private를 저장하지 않는다. 서버 요청서는 별도 boolean·친구/타인 그룹 차단·본인 보존·엄격한 검증·view 컬럼 순서 보존 migration·선배포/인수·private가 공개되지 않는 롤백을 제안한다. 서버 구현·배포·외부 메시지 발송은 하지 않았다.
- 파일 역할/의존성/사용 예: 기존 personal_event_form_modal.dart는 화면/입력/콜백, form_save_state_test.dart는 실패 후 제목/메모 보존 회귀를 갱신했다. 신규 `test/features/calendar/presentation/widgets/personal_event_form_modal_test.dart`는 Flutter test·intl과 공용 날짜/시간 시트로 생성 DTO·선택정보 보존·레벨0~5/나만보기 차단·필수/시간 오류·종일/야간/날짜보정·이탈/비동기 재시도를 검증한다. 신규 `artifacts/personal_event_redesign_2026-11-11/render_test.dart`는 실제 위젯·Flutter test·번들 Cafe24/Cupertino 폰트로 16개 PNG/measurements.json을 만든다. 루트에서 `flutter test --no-pub artifacts/personal_event_redesign_2026-11-11/render_test.dart --dart-define=KAKAO_NATIVE_APP_KEY_STAGE=test-stage-key`로 재생성한다. JSON은 화면크기·글자배율·키보드 inset·저장좌표/높이·입력하단·예외를 기록한다. 신규 `_docs/PERSONAL_EVENT_PRIVACY_SERVER_HANDOFF.md`는 인접 Express/Sequelize 코드와 최종 DDL을 근거로 한 담당자 전달용 서버 구현 요청서이며 Stage/운영 인수 체크리스트를 사용한다. 종전 HTML 시안은 당시 기록으로 보존한다.
- 검증/한계/영향/롤백: 최종 수치는 WORKLOG의 완료 항목을 따른다. 320/375/390px·큰글자2배·키보드inset·가로·태블릿·공개시트의 실제 Flutter 렌더와 주요 PNG를 확인했다. [기본 화면](../artifacts/personal_event_redesign_2026-11-11/normal.png), [선택 정보](../artifacts/personal_event_redesign_2026-11-11/details.png), [저장 오류](../artifacts/personal_event_redesign_2026-11-11/save_error.png). 키보드는 모의 inset이며 실제 OS·VoiceOver·실서버 검증을 대체하지 않는다. 앱 현행 라이트 테마 범위다. 이번 폼·테스트/렌더·문서만 되돌리면 직전 UI로 복구되며 DB 작업은 없다. 기존 미커밋 작업은 보존한다.

## 개인 일정 추가 화면 재설계 제안 (2026-11-11)

- 상태/목적: 당시 사용자에게 일반 캘린더의 입력 데이터와 ShiftMate에 맞는 요소·배치·크기·색상을 제안한 기록이다. 후속 승인으로 구현했으며 최신 동작은 상단 구현 절과 ADR-0045를 따른다. 당시 폼 전체·CreateEventRequest/EventApiModel·CalendarPage 진입/저장 콜백·AppTheme·EVENT_API_GUIDE·ADR-0002/0038 및 기존 캡처를 확인했다.
- 확인한 계약: 제목·종일·시작/종료·공개 레벨은 필수 요청 값이며 장소·메모는 선택이다. 초기 선택일·09:00–10:00·종일 해제·레벨0은 기존 기본값이다. 사용자 1명=캘린더 1개이므로 캘린더 선택은 제안하지 않는다. 반복/알림/참석자/색상은 개인 일정의 현재 요청 필드에 없다. 공개 조건은 친구 관계·can_view=true·친구 레벨>=일정 레벨이며, 레벨5도 나만 보기가 아니다. 실제 인원 데이터 없이 공개 대상 수나 명단을 표시하지 않는다. 두 drawio는 확인했으나 calendars/calendar_shares 기반 구형 구조이므로 현행 단일 캘린더 DDL·모델·ADR을 기준으로 한다.
- 제안: 전체 화면의 뒤로가기/제목 → 제목 → 날짜와 시간 → 공개 범위 → 접을 수 있는 장소·메모 → 하단 고정 단일 일정 저장. 큰 메모가 날짜보다 먼저 차지하는 공간을 줄이고, 장소는 선택 영역 안에서 바로 입력한다. 반복 미지원 행은 제거를 제안한다. 공개 범위는 숫자만 있는 트랙 대신 설명형 선택 행/선택 시트로 0~5를 고르며 조건을 문장으로 함께 보여준다. 나만 보기·반복·시작 전 알림은 별도 요구/서버 계약이 필요한 후속 후보이고, 현재 지원하는 기능으로 제시하지 않는다.
- 규격/색상: Flutter 논리 픽셀 기준 좌우20(작은 화면16), 카드 반경/패딩16, 필드 반경12·높이52 이상, 섹션24·필드16·라벨/값8, 제목입력22·상단20·섹션18~20·본문16·보조14, 아이콘20~24·실효 터치 iOS44/Android48 이상. 넓은 화면 본문 최대480, 작은 화면/큰 글자는 날짜·시간을 세로 확장한다. 기존 primary #0061A4·배경 #F8F9FB·표면 #FFFFFF·입력 #F2F4F6·본문 #191C1E·보조 #414750·경계 #C1C7D2·오류 #B3261E를 사용한다. 시안은 앱의 현행 라이트 테마 범위이며 실제 Flutter 적용 시 Cafe24/Cupertino를 유지한다.
- Behavior change 제안: 입력 후 이탈 확인, 필드 인접 오류·첫 오류 포커스, 저장 실패 입력 보존·하단 재시도, 시간 합계/다음 날 표시, 키보드 위 저장과 안전영역/스크롤 확보를 권장한다. 종일은 사용자가 고른 종료일까지 표시하고 저장 시 다음 날00:00의 배타적 종료 계약을 유지한다. 자동 시간 조정·중복/근무 충돌 안내는 정책 확정 전 도입하지 않는다. 시안은 종일 전환·기간 요약·레벨 설명·선택정보 펼침·검증/첫 필드 포커스·폐기/계속 작성·모의 저장만 동작하며, 저장 버튼은 실제 서버에 전송하지 않는다.
- 신규 파일 역할/의존성/사용 예: `artifacts/personal_event_proposal_2026-11-11/personal-event-editor.html`은 대화에서 조작하는 독립 HTML 조각이다. 날짜/시간·공개 레벨·종일·제목을 바꿔 보고 장소·메모를 펼친다. 외부 통신/앱 의존성 없이 시스템 폰트·브라우저 기본 날짜/시간/선택 입력을 사용하며 호스트 Lucide와 선택적 Tweak(카드 반경/섹션 간격)을 지원한다. 선택적 호스트 상태에는 종일/레벨만 저장하며 제목·장소·메모를 저장하지 않는다. 2026-11-11/09:00–10:00·placeholder 장소는 시연 예시다. 실제 Flutter 날짜/시간은 기존 공용 시트를 재사용할 제안이다.
- 검증/한계/롤백: Node VM에서 조각 형식/ID 유일성/리터럴 마크업·JS 문법·필수제목/공백/포커스·모의 저장·역전/동일시간·1/3일 종일·다음 날9시간·종일 재전환·레벨0~5 설명·폐기/계속작성/초기화를 확인했다. 독립 preview wrapper 생성도 통과했다. headless Chrome은 이 환경에서 종료코드134로 실행되지 않았고 실제 브라우저/Flutter·실기기·키보드·큰글자·VoiceOver 시각 검증은 하지 못했다. UI UX 검색의 제품 결과(캘린더/일정 앱)와 라벨/제출 피드백만 참고했으며 초기 시스템 검색의 랜딩/새 팔레트/폰트는 채택하지 않았다. Flutter 세부 검색은 두 번 모두 일치가 없어 해당 부분은 스킬 기본 원칙·기존 코드와 토큰을 근거로 제안했다. Google 공식 일정 생성/Events API 문서로 일반 입력 범위를 확인했다. 이번 시안과 컨텍스트/작업로그 항목만 제거하면 롤백된다. 기존 미커밋 작업·앱·API·DB·ADR은 변경하지 않는다.

## 글라스 내비게이션 (2026-11-11)

- 목적/범위: 사용자 요청으로 하단 탭을 둥근 플로팅 글라스 스타일로 바꾸고 공통 상단 바 재질을 맞췄다(ADR-0044). Flutter의 제한된 BackdropFilter·반투명 그라데이션으로 표현하며 Apple 시스템 Liquid Glass의 굴절/광학 효과를 구현한 것은 아니다.
- 하단: 좌우 16px·최대 너비 480px·반경 28px·내부 4px·일반 높이 64px이다. 후속 위치 조정으로 추가 하단8px를 제거했으며 홈 인디케이터 안전영역만 확보한다(안전영역이 없으면 최소8px). 흰색/어두운 표면의 94→82% 농도와 18px 블러·얕은 그림자를 사용한다. 현재 ADR-0092에 따라 전체 화면 route 위에 바를 겹쳐 배치하고 본문에 바 높이만큼 여백을 예약한다. 일정 카드와 바 경계의 16px 간격을 유지하며 전환 중의 페이지 배경/음영은 바 뒤까지 이어진다.
- 선택/접근성: 선택 탭에는 읽기 가능한 전경색의 10% 배경을 표시한다. 아이콘·텍스트·탭별 읽음 수 의미를 유지하고 180ms 색상 전환은 동작 줄이기에서 생략한다. 고대비는 불투명 표면/블러 끄기를 사용한다. 알림 `99+`는 고정 아이콘 슬롯 안에 두고 숫자 글자 확대만 최대 1.2배로 제한해 둥근 경계의 잘림을 막는다. 탭 라벨은 시스템 확대를 따르며 접근성 라벨은 실제 전체 미읽음 수를 읽는다. 숫자 바탕은 기존 error_text_color를 사용한다.
- 상단: AppTheme.lightTheme/darkTheme의 `navigation_bar_color`를 공유한다. CupertinoNavigationBar의 기존 스크롤 배경 전환·블러를 사용하며, 정지 상태에는 scaffold 배경을 표시할 수 있다. 제목·뒤로가기 위치/동작·탐색 경로는 유지하고 별도 캡슐 장식을 추가하지 않는다. 설정·근무 패턴의 개별 불투명 배경/굵은 경계 override를 제거해 같은 테마를 따른다. API/DB·인증/탭 이력·provider 수명·analytics 정책은 유지한다.
- 파일 역할/의존성/사용 예: 기존 `main_tab_page.dart`는 글라스 바와 선택 표시, `app_theme.dart`는 공통 내비게이션 색상/치수, 설정/근무 패턴 페이지는 공통 헤더 재질을 사용한다. 신규 `artifacts/glass_navigation_2026-11-11/render_test.dart`는 기존 design_update 렌더러의 공개 모의 repository/notifier·번들 폰트·실제 페이지로 PNG와 `measurements.json`을 만든다. 루트에서 `flutter test --no-pub artifacts/glass_navigation_2026-11-11/render_test.dart --dart-define=KAKAO_NATIVE_APP_KEY_STAGE=test-stage-key`로 재생성한다. 각 PNG는 같은 이름의 화면/조건 캡처이며 JSON은 크기·글자배율·접근성 조건·바/배지 좌표·카드 간격·예외를 기록한다. 계정/알림 수는 예시다. [캘린더](../artifacts/glass_navigation_2026-11-11/calendar.png), [설정 헤더](../artifacts/glass_navigation_2026-11-11/settings.png), [큰 글자](../artifacts/glass_navigation_2026-11-11/text2.png).
- 검증/한계/롤백: 최종 수치는 WORKLOG 완료 항목을 따른다. 앱은 기존 라이트 테마이며 dark_navigation 캡처는 하단 재질/전경만 확인한다(앱 전체 다크 모드 도입 아님). 모의 위젯 렌더로 실제 기기의 프레임 성능·VoiceOver·OS 투명도 줄이기 연동을 검증하지 않았다. 이번 테마/바/두 헤더·렌더/문서 변경만 되돌리면 직전 디자인으로 복구한다.

## 프로필 수정 재설계 구현 (2026-11-11)

- 목적/상태: 아래 시안의 사용자 승인으로 `ProfileSetupPage.edit`에 실제 적용했다. 최신 정책은 ADR-0043이다. 인증 사용자 설정의 프로필 카드 → 기존 CupertinoPageRoute → 수정 → 성공 시 설정 복귀 흐름과 별도 analytics 미도입을 유지한다.
- UI: 72px 사진/20px 이름 요약·44px 사진 변경 → 기본 정보(이름·휴대폰) → 선택 근무 정보(직종·소속/부서) → 읽기 전용 이메일 → 고정 저장이다. 후속 사용자 피드백으로 기본·근무·계정 정보를 각각 16px 반경/패딩 카드로 묶었다. 제목은 20px 제목 폰트·32px 바탕의 18px 영역 아이콘, 라벨은 14px/굵기600, 값은 16px로 위계를 나눈다. 카드 제목과 내용은 20px, 카드 사이는 24px이다. 기본/근무 카드는 흰색, 입력은 background, 읽기 전용 계정 카드는 surface_container_low를 사용한다. 필수 항목은 시각적으로 `이름 *`·`휴대폰 번호 *`의 오류 색상 기호로 표시하며, 스크린리더는 이름/휴대폰 번호와 필수 의미를 읽는다. 반복 안내·필드 장식 아이콘·섹션 필수/이메일 인증됨 배지는 편집에서 제거했다. 입력/버튼 최소 52·반경 12, 좌우 20(360 미만 16)·필드 간격 16·보조 14·전체 최대 너비 480이다. 확대 시 세로 확장/스크롤하며 하단은 safe area와 키보드 inset을 반영한다. 실제 Flutter는 Cafe24/Cupertino를 사용한다.
- Behavior change: 이름/선택값의 trim 결과·전화 숫자·사진 선택을 비교해 실질 변경이 없으면 저장을 비활성화한다. 이름·휴대폰은 포커스 이탈 후 검증하고, 저장 오류는 첫 필드로 포커스/스크롤한다. 후속 ADR-0103에 따라 변경 후 상단/OS/edge swipe 뒤로가기는 확인 없이 바로 복귀하고 미저장 입력을 폐기한다. 변경 여부로 PopScope를 막지 않는다. 서버 실패는 입력/사진을 보존하고 하단에 오류·다시 저장을 표시한다. 사진 선택/저장 중 입력·뒤로가기·중복 액션을 막는다.
- 상태/API: 편집 UI state(controllers·focus nodes·scroll·이미지 bytes·오류·변경/이탈 상태)는 화면이 소유하고 dispose한다. 최신 사용자 domain state와 이미지 cache 갱신은 기존 authProvider 흐름이다. 일반 수정 endpoint·변경 필드만 전송·미변경 레거시 전화 예외·빈 선택값 삭제·타임존 유지·이미지 1024px/품질85/5MB 및 가입 완료 흐름은 유지한다. 가입 화면은 기존 표시·저장 동작을 사용한다. 사진/자유 직종의 원격 서버 반영은 기존 PROFILE_EDIT_SERVER_HANDOFF의 미확인 인수 조건을 유지한다.
- 파일 역할/의존성/사용 예: 기존 profile_setup_page.dart에 편집 표시와 `_ProfileEditField`를 추가했다. 기존 AppTheme에 `error_text_color=#B3261E`를 추가해 새 편집 오류 문구에만 사용한다(현재 배경 대비 계산 6.20:1). 기존 프로필/설정 테스트는 새 버튼 활성화 프레임·폐기 확인·재시도에 맞춰 갱신했다. 신규 `artifacts/profile_edit_redesign_2026-11-11/render_test.dart`는 Flutter test·Riverpod 모의 repository·번들 Cafe24/Cupertino 폰트로 일반/수정/저장 실패/320px/375px/큰 글자2배/모의 키보드/가로/태블릿의 14개 PNG와 measurements.json을 생성한다. 루트에서 `flutter test --no-pub artifacts/profile_edit_redesign_2026-11-11/render_test.dart`로 재생성한다. [기본 화면](../artifacts/profile_edit_redesign_2026-11-11/normal.png), [계정 정보](../artifacts/profile_edit_redesign_2026-11-11/normal_bottom.png), [변경 후](../artifacts/profile_edit_redesign_2026-11-11/edited.png). 이름·전화·이메일·기관은 예시다.
- 검증/영향/롤백: 최종 테스트/분석 수치는 WORKLOG의 완료 항목을 따른다. 위젯/모의 repository·키보드 inset 검증으로 실제 OS 사진/키보드·실서버·VoiceOver 인수를 대체하지 않는다. 앱 기존 라이트 테마 범위다. 이번 화면·테스트·렌더·문서 변경만 되돌리면 직전 디자인으로 복구되며 DB 마이그레이션은 없다. 기존 미커밋 작업은 보존한다.

## 프로필 수정 화면 재설계 제안 (2026-11-11)

- 상태/목적: 당시 사용자에게 요소·배치·크기·색상 제안을 제공한 기록이며 후속 승인으로 구현했다. 최신 동작은 상단 구현 절과 ADR-0043을 따른다. 기존 ProfileSetupPage 전체·AppTheme·최신 편집 캡처와 관련 컨텍스트/ADR/WORKLOG를 확인했다.
- 제안: 상단 뒤로가기/제목 → 72px 사진·이름 요약/44px 사진 변경 → 기본 정보(이름·휴대폰) → 선택 근무 정보(직종·소속/부서) → 읽기 전용 이메일 → 하단 단일 저장. 반복 편집 안내·필드별 장식 아이콘·섹션 필수 배지는 줄이고 필드 라벨에 필수를 표시한다. 근무 정보 삭제 안내는 보존한다. 인증 여부를 증명하는 데이터 없이 이메일에 인증됨 배지를 표시하지 않는다.
- 규격: Flutter 적용 제안의 논리 픽셀 기준 좌우 20(작은 화면 16), 섹션 24, 필드 16, 입력/버튼 최소 높이 52, 입력 반경 12, 계정 카드 16, 본문 16/보조 14/제목 18/이름 요약 20. 넓은 화면은 기존 공통 480 최대 너비를 따르고 글자 확대 시 세로 확장/스크롤한다. AppTheme의 primary #0061A4·배경 #F8F9FB·표면 #FFFFFF·본문 #191C1E·보조 #414750·경계 #C1C7D2를 유지한다.
- Behavior change 제안: 변경 없을 때 저장 비활성화, 포커스 이탈 후 필드 인접 검증과 첫 오류 포커스, 변경 후 이탈 확인, 서버 실패의 입력 보존과 재시도 안내를 권장한다. 시안은 변경 감지·이름 요약·모의 저장·필수 오류/첫 오류 포커스·예시 복원을 구현하며 실제 route 이탈 확인/비동기 업로드·서버 실패는 구현하지 않는다. 실제 앱 적용 시 기존 미변경 레거시 전화 검증 예외·부분 수정·빈 선택값 삭제·타임존 유지 계약을 보존해야 한다.
- 신규 파일 역할/의존성/사용 예: `artifacts/profile_edit_proposal_2026-11-11/profile-editor.html`은 대화에서 탐색하는 독립 HTML 조각이다. 외부 통신/앱 의존성 없이 예시 이름·전화·직종·소속을 바꾸고 변경 전 상태로 복원한다. 사진은 브라우저에서 로컬 미리보기만 하며 서버 전송하지 않는다. 호스트 Lucide/선택적 Tweak(반경·섹션 간격·사진 크기)을 사용한다. 시안은 라이트 테마·시스템 폰트이며 실제 Flutter에서는 기존 Cafe24/Cupertino를 유지한다. 이름·전화·이메일·기관은 예시다. 화면 전체를 펼친 시안으로 하단 고정/키보드 동작은 실제 Flutter 검증 대상이다.
- 검증/영향/롤백: Node VM으로 마크업 ID 유일성·리터럴 조각·JS 문법과 변경 감지/미변경 비활성/이름 미리보기/모의 저장/필수 오류/첫 오류 포커스/취소 복원/선택 정보 비우기를 확인했다. diff 검사 통과. 실제 브라우저 렌더·사진 파일 선택·Flutter/실기기·큰 글자·VoiceOver는 미검증이다. 앱·서버·DB·기존 ADR 변경 없음. 시안과 이번 컨텍스트/로그 항목만 제거하면 롤백된다. UI UX Pro Max의 초기 전체 시스템 검색은 웹 랜딩/금색 방향이라 채택하지 않았고, 후속 라벨/인접 검증 결과와 기존 토큰을 사용했다.

## 근무 타입 편집 재설계 구현 (2026-11-11)

- 목적/상태: 사용자가 아래 시안의 적용을 요청해 공용 추가/편집 화면에 반영했다. 정책은 ADR-0041과 기본값/뒤로가기 후속 ADR-0042다. 기존 root route·인증 조건·저장 콜백·Riverpod 갱신 흐름을 유지하고 별도 analytics는 추가하지 않는다.
- UI: 52px 원형 코드와 이름/시간 요약, 이름 → 캘린더 표시 코드 → 표시 색상 → 시간 지정 스위치, 상단 뒤로가기 화살표와 하단 단일 저장이다. 본문 16/보조 14·입력 반경 12·최소 터치 44·최대 본문 너비 480을 사용한다. 시간 필드는 가용 너비 340 미만 또는 16pt 확대 크기 20 초과 시 세로로 배치한다. 폼은 SingleChildScrollView로 전체 입력을 유지하며 하단 버튼은 스크롤과 분리하고 안전영역/키보드를 반영한다.
- 시간: 기존 시간 중 하나라도 있으면 지정 상태, 신규는 시간 지정 켬으로 시작하고, 기존 시간 없는 타입은 해제로 복원한다. 스위치를 꺼도 폼 메모리에 시간을 보존해 저장 전 다시 켜면 복원한다. 해제 저장은 기존 수정 DTO가 start_time/end_time을 명시적 null로 전송하고 생성 DTO는 생략한다. 지정 상태는 두 시간이 모두 있어야 저장한다. 다음 날/총 시간은 로컬 서버 shiftTemplateService.calculateTimeInfo와 대조한 분 단위 간격으로, 휴게시간을 차감하지 않으며 시작=종료는 기존 서버처럼 0시간이다.
- 입력/오류: 이름 키보드 다음은 코드, 코드 완료는 닫기다. 시간은 버튼으로 선택하며 시작 적용 후 종료 시트를 연다. 중복 코드는 기존 포커스 이탈/저장 시점 검증·안정적인 TextField/오버레이를 유지한다. 필수 이름/코드와 시간 쌍 오류는 각 필드 옆에 표시하고 첫 오류로 포커스/스크롤한다. 서버 오류는 하단 저장 옆에서 입력을 보존한다. 저장 중 입력·뒤로가기·중복 요청을 차단한다. 모든 controller/focus/scroll/notifier는 화면에서 dispose한다.
- 파일 역할/의존성/사용 예: 기존 shift_type_form_modal.dart와 폼/저장 테스트를 수정했다. 신규 `artifacts/shift_type_redesign_2026-11-11/render_test.dart`는 실제 위젯·번들 Cafe24/Cupertino 폰트·Flutter test로 일반/무시간/추가/320px/큰 글자 2배/키보드 inset/가로/태블릿의 12개 PNG와 measurements.json을 생성한다. 루트에서 `flutter test --no-pub artifacts/shift_type_redesign_2026-11-11/render_test.dart`로 재생성한다. [편집 화면](../artifacts/shift_type_redesign_2026-11-11/normal.png), [시간 요약](../artifacts/shift_type_redesign_2026-11-11/normal_bottom.png), [오프](../artifacts/shift_type_redesign_2026-11-11/no_time.png). 이전 시안/캡처는 당시 기록으로 보존한다.
- 검증/영향/롤백: 최종 검증 수치는 WORKLOG를 따른다. 앱의 기존 라이트 테마·모의 위젯/콜백 검증 범위이며 실기기/실서버/VoiceOver 검증을 대체하지 않는다. 폼·회귀/렌더·문서만 변경하며 이번 변경만 되돌리면 직전 UI로 복구된다. API/DB/색상 저장·기준색/농도 계약은 유지한다.

## 근무 타입 편집 화면 재설계 제안 (2026-11-11)

- 상태/목적: 당시 디자인 제안이며 후속 사용자 요청으로 구현했다. 최신 동작은 상단 구현 절과 ADR-0041/0042를 따른다. 현재 폼과 ADR-0009/0015/0038/0040을 기준으로 정보 위계와 시간 없는 타입의 발견 가능성을 검토했다.
- 제안: 96px 단독 원형을 코드·이름·시간의 작은 요약으로 바꾸고, 이름 → 캘린더 표시 코드 → 색상 → 근무 시간 순으로 편집한다. 시간 지정 스위치, 다음 날 종료/총 시간 안내, 하단 단일 저장 버튼과 필드 인접 오류를 권장한다. 앱의 파랑·중립 배경·16px 본문을 유지한다.
- Behavior change 제안: 시간 지정 해제 시 두 시간을 전송하지 않는 선택을 명시한다. 이는 기존 개별 X 삭제/중간 상태 허용 정책(ADR-0009)과 달라 채택 시 ADR 갱신과 기존 시간 복원·null 전송 확인이 필요하다. 시간 합계는 휴게시간을 차감하지 않는 단순 간격이며 동일 시작/종료의 24시간 의미는 확정하지 않는다. 코드 중복·색상 기준색/농도·비동기 저장 계약은 유지해야 한다.
- 파일 역할/의존성/사용 예: `artifacts/shift_type_proposal_2026-11-11/shift-type-editor.html`은 대화에서 보는 독립 HTML 시안이다. 외부 통신·앱 의존성 없이 이름/코드/색상/시간을 바꾸어 결과를 살펴본다. 선택적인 호스트 Tweak은 모서리만 조절한다. 시스템 폰트와 브라우저 시간/색상 입력은 시연용이며 실제 구현에서는 기존 Cafe24·Cupertino·색상 페이지를 사용한다. 야간/N/22:00–07:00은 예시 데이터다.
- 검증/영향/롤백: HTML ID/리터럴 마크업·JS 문법 확인과 Node VM의 시간 유무/다음 날 9시간/코드 미리보기/필수 입력/예시 복원 동작 확인. 실제 브라우저·Flutter 렌더·실기기 검증은 수행하지 않았다. 앱·API·DB·기존 ADR은 변경하지 않았으며 시안과 이번 문서 항목만 제거하면 된다.

## 커스텀 색상 선택 재디자인 (2026-11-11)

- 프리셋 여백 보정: 카드 내부 GridView의 패딩은 0으로 명시해 safe-area가 중첩되지 않도록 한다. 카드의 16px 패딩만 적용하며, 렌더러가 첫/마지막 행의 위아래 간격(테두리 포함 각각 17px)을 측정한다. 수정 전 아래쪽에 추가되던 34px을 제거했다.
- 농도 통합 완료(ADR-0040): 사용자 승인에 따라 프리셋 화면은 선택/완료와 `선택한 색상 조절` 진입만 제공한다. 농도 슬라이더는 커스텀의 RGB 아래에 있다. HEX/RGB/휠은 기준 색상을 편집하고 농도는 별도 유지한다. `적용될 색상`은 흰색 혼합 후 최종 RGB를 표시한다. 최신 ADR-0069는 키보드 여부와 관계없이 미리보기를 고정하고 낮은 본문에서는 작게 표시한다. 프리셋 새 선택은 100%, 커스텀 완료/재진입은 기준색/농도를 보존하고 취소는 원래 선택을 유지한다.
- 최근 색상: `shift_custom_recent_selections_v2`에 기준 HEX/정수 농도의 JSON 문자열 목록을 저장한다. 유효 값만 복원하며 최종 RGB 기준 중복 제거·최신순·최대 6개다. v2에 유효 기록이 없으면 v1 RGB를 기준색/100%로 복원한다. 완료 시 v1에도 최종 HEX를 기록해 이전 버전과 호환한다. API/DB의 base_color/color_intensity 및 불투명 흰색 혼합 계약은 변경하지 않는다.
- 신규 `lib/features/calendar/presentation/widgets/shift_color_selection.dart`: 두 선택 화면이 공유하는 결과값 `ShiftColorSelection`과 `calculateShiftColor`를 기존 프리셋 파일에서 이동했다. 의존성은 dart:ui이며 예: `calculateShiftColor(const Color(0xFF4355B8), 50)` → `0xFFA1AADC`. 기존 프리셋 파일도 이 파일을 export해 호출부 호환성을 유지한다. 커스텀 route 반환형도 Color에서 ShiftColorSelection으로 바꿨다.
- 최신 검증 산출물 `artifacts/custom_color_intensity_2026-11-11/render_test.dart`: Flutter test/SharedPreferences 모의 저장소/번들 폰트에 의존하며 프리셋과 농도 50% 커스텀의 10개 PNG/measurements.json을 생성한다. 루트에서 `flutter test --no-pub artifacts/custom_color_intensity_2026-11-11/render_test.dart`로 재생성한다. [프리셋](../artifacts/custom_color_intensity_2026-11-11/preset.png), [RGB와 농도](../artifacts/custom_color_intensity_2026-11-11/intensity_bottom.png). 이전 디자인 폴더는 해당 작업 시점 기록이다.

- 후속 제스처 수정(ADR-0039): `ShiftCustomColorPickerPage` 내부 `_ColorWheelPanGestureRecognizer`가 휠 원 내부 누름을 즉시 수락한다. 첫 손가락으로 원 밖까지 이동해도 드래그가 유지되며, 원 밖 모서리/주변 여백에서 시작하면 기존 ListView가 스크롤한다. 종료/취소 시 기본 PanGestureRecognizer의 추적 정리를 사용하므로 전역 스크롤 잠금 state는 없다. 색상 값 계산은 기존 함수를 사용한다. 기존 페이지 테스트에 실제 포인터 드래그/취소/다중 터치 회귀 4개를 추가했다.
- 사용자 재디자인 요청으로 `ShiftCustomColorPickerPage`만 후속 정리했다. 56px 모서리 둥근 미리보기와 HEX 입력을 상단 카드로 묶고, 색상 휠 아래 RGB를 `채널 문자 / 가로폭을 채운 슬라이더 / 숫자` 한 행씩 배치한다. RGB의 접근성 이름은 빨강/초록/파랑이며 값 계산·6자리 코드 검증·완료/취소 계약은 그대로다.
- 최근 색상은 44px 버튼을 줄바꿈하며 선택 체크·접근성 선택 상태·눌림 반응을 제공한다. 작은 화면은 세로 스크롤, 큰 글자는 미리보기/코드 입력을 세로로 분리하며 가로·태블릿의 본문 최대 너비는 480이다. 동작 줄이기 설정에서 휠 마커 애니메이션을 생략한다. UI state·SharedPreferences 저장 키/최대 6개/중복 제거 정책은 유지한다.
- 검증 산출물: `artifacts/custom_color_redesign_2026-11-11/render_test.dart`는 Flutter test·SharedPreferences 모의 저장소·번들 폰트를 사용하는 전용 렌더러다. 저장소 루트에서 `flutter test --no-pub artifacts/custom_color_redesign_2026-11-11/render_test.dart`로 재생성한다. 같은 폴더의 PNG 8개와 `measurements.json`은 일반/작은 화면/큰 글자/키보드 inset/가로/태블릿 캡처와 예외 기록이다. [최신 화면](../artifacts/custom_color_redesign_2026-11-11/normal.png). 이전 전체 화면 비교 이미지는 재디자인 전 기록으로 보존한다.
- 영향/롤백: 커스텀 화면·기존 회귀 테스트·전용 렌더러·문서만 변경했다. 이번 후속 변경만 되돌리면 직전 공통 UI로 복구된다. API/DB/라우팅/저장 형식 변경 없음. 실제 OS 키보드·VoiceOver는 미확인이고 앱의 기존 라이트 테마 범위에서 검증했다.

## 공통 폼·고정 하단 탭 구현 (2026-11-10 착수, 11-11 완료)

- 목적/상태: 사용자가 수정 방향을 승인해 앱에 반영했다. 정책은 ADR-0038, 화면별 범위는 [수정 방향서](UI_DESIGN_DIRECTION_2026-11-10.md), 결과 이미지는 [화면 비교](../artifacts/design_update_2026-11-10/comparison.png)를 참조한다.
- 진입/상태: AuthWrapper가 로그인·가입 프로필·MainTabPage를 분기한다. 소셜 로그인/가입 페이지의 직접 pushReplacement는 제거했다. 인증 사용자 id가 바뀌면 탭 컨테이너를 새로 생성하고 로그아웃 시 root 탐색 이력을 정리한다. 각 탭 Navigator와 지연 IndexedStack은 선택 날짜·친구/그룹·목록·상세 이력을 유지한다. 탭/observer는 dispose하며 domain provider는 기존 계정별 무효화 정책을 유지한다.
- 내비게이션: 하단은 캘린더·친구·알림, 오늘은 달력 헤더, 친구/그룹은 상단 세그먼트다. 설정·생성/편집/초대는 root로 열며 푸시는 폼을 덮지 않고 root가 현재 화면으로 복귀한 뒤 알림 탭을 연다. 알림 재진입은 목록/읽음 상태를 갱신한다. 별도 analytics 시스템은 추가하지 않는다.
- 폼: 설정·근무 타입·색상의 전체 0.8 배율 제거, 본문 16/보조 14·카드 16·입력 12·터치 최소 44 목표. 미지원 설정은 ADR-0073에 따라 표시하지 않는다. 개인 일정 날짜/시간은 별도 줄, 커스텀 색상은 세로 스크롤·한글 라벨·6자리 코드 검증을 사용한다. 근무 타입/개인 일정 저장은 콜백 완료까지 중복 입력/이탈을 막고 실패 시 입력을 보존한다. 알림 수락/거절은 최소 높이 44, 처리 중 표시와 중복 액션 방지를 제공한다.
- 반응형: 가용 높이 580 미만 또는 16pt 기준 확대 크기 20 초과인 메인은 본문 스크롤을 허용한다. 달력의 750px 기준 월/2주 정책은 유지한다. 고정 달력 셀 날짜는 한 줄 FittedBox, 큰 글자의 일정 헤더는 줄바꿈한다. 프로필/근무 타입/색상 등 저장 내용과 API 형식은 유지한다.
- 시간대: 그룹 수정은 도시/현재 UTC 시차 검색 선택을 지원하나 ADR-0142에 따라 기본 숨김 상태다. 재노출 시 기존 검색 선택을 사용한다. 기존 timezone 패키지의 위치 목록을 사용하고 목록에 없는 기존 값도 보존한다. 서버는 Intl.DateTimeFormat 검증을 수행하며 미지원 후보는 기존 API 오류로 안내한다. UTC 시차는 현재 날짜의 서머타임을 반영한다.
- 신규 파일 역할/의존성/사용 예:
  - `lib/core/navigation/main_tab_page.dart`: 인증 후 세 탭·badge·탭 이력과 pending 처리. Cupertino/Riverpod/기존 화면 provider에 의존. AuthWrapper가 `MainTabPage(key: ValueKey(user.id))`로 생성한다.
  - `lib/core/navigation/app_navigation.dart`: root route 변경 observer와 탭 선택 InheritedWidget. 앱 root Navigator에 `rootNavigationObserver`를 등록하고 `AppTabNavigation.maybeOf(context)?.openFriends()`로 친구 목록 경로에 이동한다(ADR-0067).
  - `lib/features/group/presentation/widgets/group_timezone_picker.dart`: 기존 timezone DB 기반 검색 페이지와 도시/시차 라벨. `GroupTimezonePicker(selected_timezone: current)`가 선택한 기존 식별자를 반환한다.
  - `test/core/navigation/main_tab_page_test.dart`: 모의 인증/달력/친구/알림으로 탭 상태·오늘·상세 복귀·푸시 보류·로그인/가입/로그아웃을 검증한다.
  - `test/features/calendar/presentation/widgets/form_save_state_test.dart`: Completer 기반 저장 중복 방지/실패 후 입력 보존 검증.
  - `test/features/group/presentation/widgets/group_timezone_picker_test.dart`: 도시 표시·미등록 현재 값 보존·검색과 식별자 반환 검증.
  - `artifacts/design_update_2026-11-10/render_update_test.dart`: 실제 위젯/번들 폰트/모의 provider의 28개 캡처 생성. `flutter test --no-pub artifacts/design_update_2026-11-10/render_update_test.dart`로 실행한다. `measurements.json`은 각 파일명·화면 크기·글자 배율·키보드 높이·예외·스크롤 측정 결과이며 같은 이름의 PNG가 대응한다. 실제 네트워크/계정은 사용하지 않는다.
  - `artifacts/design_update_2026-11-10/compose_comparison.swift`: macOS AppKit으로 주요 캡처 9개를 원본 그대로 합성한다. 저장소 루트에서 `swift artifacts/design_update_2026-11-10/compose_comparison.swift`로 `comparison.png`를 재생성한다.
- 검증/영향/롤백: 결과 수치는 WORKLOG 완료 항목을 따른다. 위젯 렌더/모의 회귀이며 실기기·실제 푸시·실서버 시간대 저장·VoiceOver 확인을 대체하지 않는다. 변경된 UI/내비게이션/테스트와 이번 문서·산출물만 되돌리면 복구되며 스키마/데이터 롤백은 필요 없다. 이전 검토·스킬 설치 작업은 보존한다.

## 화면·하단 내비게이션 수정 방향 (2026-11-10)

- 목적/상태: 사용자가 앞선 검토 결과에 공감하고 하단 바까지 포함한 수정 방향을 요청했다. [수정 방향서](UI_DESIGN_DIRECTION_2026-11-10.md)의 방향을 사용자 후속 요청으로 구현했다. 최신 동작은 상단 구현 절과 ADR-0038을 따른다.
- 제안: 캘린더·친구·알림 고정 탭, 오늘 액션의 달력 헤더 이동, 친구/그룹 상단 세그먼트, 화면 전체 0.8 배율 대신 역할별 크기, 설정·폼·색상·그룹 수정·알림의 통일. 인증/푸시 진입과 탭 상태 보존도 적용 범위에 포함한다.
- 파일 역할/의존성/사용 예: 방향서는 기존 검토 보고서·AppTheme·현재 진입 코드에 근거한 화면별 변경안과 후속 검증 조건이다. 구현 시 해당 화면 절과 완료 조건을 체크리스트로 사용한다.
- 검증/영향/롤백: 코드 진입점·기존 정책 대조 및 문서 검사. 방향 수립 당시에는 문서만 변경했으며 후속 구현·검증 결과는 상단 구현 절을 따른다. 롤백은 방향서와 이번 컨텍스트/로그 항목만 제거한다.

## 전체 화면 디자인 검토 (2026-11-10)

- 사용자 요청으로 앱 내부 일관성과 일반적인 모바일 UI 관례를 동일 비중으로 검토했다. 19개 페이지 정의와 관련 폼/공용 UI 코드를 확인하고, 실제 Flutter 위젯의 15개 렌더링 사례를 비교했다.
- 결과: [디자인 검토 보고서](UI_DESIGN_AUDIT_2026-11-10.md)에 작은 화면의 커스텀 색상 하단 접근 불가, 미구현 설정의 활성 토글 표현, 화면별 타이포 밀도, 하단 메뉴 역할, 터치 크기, 그룹 정보 수정 폼, 안내문 대비·언어 차이를 근거와 우선순위로 정리했다. 기존 0.8 배율·스크롤 차단이 문서에 기록된 의도라는 점과 그룹 플래그별 진입 조건도 구분했다. 이는 수정 전 검토 기록이며 후속 사용자 승인·구현은 ADR-0038과 상단 구현 절을 따른다.
- 파일 역할/의존성/사용 예: `_docs/UI_DESIGN_AUDIT_2026-11-10.md`는 검토 범위·발견·근거·후속 제안이다. `artifacts/design_audit_2026-11-10/render_audit_test.dart`는 기존 Flutter test/모의 의존성과 번들 폰트·아이콘으로 화면을 캡처한다. 루트에서 `flutter test --no-pub --reporter expanded artifacts/design_audit_2026-11-10/render_audit_test.dart`로 실행한다. 같은 폴더의 15개 화면 PNG·`measurements.json`은 시각/치수 근거, `comparison.png`는 주요 6개 화면 비교용이며 개별 파일 목록은 보고서를 참조한다.
- 검증/영향/롤백: 렌더러 1 test 완료·수집된 Flutter 예외 0, 분석 진단 0건 및 PNG 시각 확인. 320×568 커스텀 색상 초과 높이 147.4·드래그 전후 위치 0, 알림 버튼 높이 34·하단 버튼 높이 36을 측정했다. 앱 코드·DB·정책 변경은 없으며 새 ADR은 추가하지 않는다. 롤백은 이번 보고서·산출물 폴더·컨텍스트/로그 항목만 제거한다.

## UI UX Pro Max 개발 스킬 (2026-11-10)

- 목적/설치: 사용자 요청으로 `nextlevelbuilder/ui-ux-pro-max-skill`의 커밋 `6ae86f61f520d6ca229d2f40e070410638c908c5`에서 `.claude/skills/ui-ux-pro-max`를 공식 `skill-installer` 도우미로 사용자 공용 경로 `/Users/parkhyunseo/.agents/skills/ui-ux-pro-max`에 설치했다. 다른 프로젝트에서도 사용하는 로컬 개발 도구이며 앱 빌드 의존성은 없다.
- 파일 역할/의존성: `SKILL.md`는 적용 조건·검색 흐름, `scripts/search.py`는 CLI 진입점, 나머지 Python 모듈은 검색·디자인 제안 생성, `data/`는 CSV/JSON 검색 자료, `references/`는 UX 점검 기준이다. Python 3 표준 라이브러리로 실행하며 설치 당시 Python 3.13.0을 확인했다. 원본 검색 코드·데이터는 유지하고 manifest의 Claude 전용 실행 경로 11곳만 실제 설치 경로와 `python3` 명령으로 맞췄다.
- 사용 예: 다음 메시지에서 `$ui-ux-pro-max ShiftMate의 Flutter 캘린더 화면 UX를 검토해줘. 기존 Cupertino 구조와 AppTheme 토큰을 유지하고 개선안을 먼저 제시해줘.`처럼 호출한다. 새 스킬이 보이지 않을 때는 Codex를 재시작한다.
- 직접 실행 예: `python3 /Users/parkhyunseo/.agents/skills/ui-ux-pro-max/scripts/search.py "safe area accessibility" --stack flutter -n 2`. 새 시안 제안은 같은 스크립트에 `"calendar scheduling productivity" --design-system -p ShiftMate --json`을 전달한다. `--design-system` 모드는 `--stack`을 무시하므로 Flutter 검색은 별도 명령으로 수행한다.
- 적용 기준: 기존 Shift Harmony/Cupertino·`AppTheme` 규칙을 기준으로 검토한다. 생성 결과는 참고용이며 앱 코드 자동 변경이 아니다. 설치 검증의 디자인 제안에는 웹 랜딩페이지 패턴이 포함됐고 Flutter CSV의 결과는 3.44.x 대상이므로, 실제 프로젝트 버전과 화면에 맞는지 코드를 확인한 뒤 적용한다. 이번 검증에서는 `--persist`를 사용하지 않아 별도 디자인 문서를 생성하지 않았다.
- 검증/영향/롤백: Flutter 접근성 검색 2건과 디자인 제안의 `Calendar & Scheduling App` 분류·JSON 생성 성공을 확인했다. 변경 범위는 로컬 스킬과 이 문서·WORKLOG이며 앱 코드·UI·DB 변경은 없다. 롤백은 설치 디렉터리와 이번 문서 항목만 제거한다. 앱 설계·정책 변경이 없어 ADR은 추가하지 않는다.
- 근거: [원본 저장소](https://github.com/nextlevelbuilder/ui-ux-pro-max-skill), [OpenAI 공식 스킬 문서](https://learn.chatgpt.com/docs/build-skills).

## 프로필 편집 작업 검토·커밋·푸시 (2026-11-10)

- 프로필 편집·사진 변경·관련 테스트·서버 요청서의 기존 변경 16개 파일을 검토해 `44595b6`으로 보존하고, 이전 로컬 커밋 `9516c5a`와 함께 origin/main에 일반 push했다. push 후 로컬 HEAD와 origin/main 일치를 확인했다. 추가 앱 코드 수정은 없다.
- 전체 Flutter 테스트 227 pass·기존 skip 1, 변경 Dart 12개 분석 진단 0건·포맷 변경 0건 및 diff 검사를 통과했다. 목적·영향·롤백·검증 세부 결과는 WORKLOG의 같은 날짜 완료 항목을 참조한다. 서버 반영·실기기 사진 교체 및 별도 iPhone 진단 TODO는 후속 작업으로 유지한다.

## 설정 프로필 수정 (2026-11-10)

- 진입: 인증된 사용자가 설정의 프로필 카드 → `ProfileSetupPage.edit(user: user)`를 `CupertinoPageRoute`로 push한다. 저장 성공은 현재 route를 pop해 기존 설정으로 복귀한다. 별도 analytics 시스템은 추가하지 않는다.
- 가입 화면과 이름·전화·직종·소속 입력/검증·사진 선택·미리보기·저장 로직을 공유한다. 후속 ADR-0043은 편집 표시를 분리해 현재 값으로 초기화하고 이메일을 읽기 전용 계정 영역으로 배치한다. 최신 규격/편집 UX는 상단 재설계 구현 절을 따른다.
- 흐름: `ProfileSetupPage.edit` → `AuthNotifier.updateProfile` → `AuthRepositoryImpl` → `AuthRemoteDataSource` → `POST /api/v1/auth/profile`. 가입 완료 endpoint를 호출하지 않는다.
- 편집 UI state(입력 controller·사진 bytes·로딩)는 화면이 소유하고 dispose한다. 최신 사용자 domain state는 기존 `authProvider`가 관리한다. 저장 성공 시 서버 완료 boolean을 보존하고 사진 업로드 성공 시 `profileImageBytesProvider`를 무효화한다.
- Behavior change: 설정 프로필 카드의 준비 중 안내를 실제 편집으로 대체한다. 변경 필드만 보내며 변경이 없으면 저장을 비활성화해 API를 호출하지 않는다. 선택 직종/소속을 비우면 빈 문자열을 보내 서버에서 null로 지운다. 레거시 직종 코드는 한글로 표시하지만 미수정 값은 다시 보내지 않는다. 편집은 저장된 타임존을 바꾸지 않으며 기존 전화는 미수정 시 재검증/전송하지 않는다.
- 사진은 기존 1024px·품질 85·최종 5MB 제한을 공유한다. 사진이 없으면 JSON, 있으면 multipart `profile_image` 파일을 전송한다. 편집은 저장/사진 선택 중 입력·뒤로가기·중복 작업을 막는다. 저장 실패는 입력·미리보기를 유지하고 하단 서버 오류/다시 저장을 표시하며 사진 선택 실패·제한 초과는 기존 다이얼로그를 사용한다.
- 기존 Dio 토큰 갱신 후 재시도에서 finalized multipart를 clone해 사진/필드를 다시 보낼 수 있게 한다. 다른 설정 메뉴는 변경하지 않는다.
- **서버 선행 조건**: 로컬 서버 코드는 일반 수정에 multipart parser가 없고 직종 enum 제한이 남아 있다. 사진 수정·자유 직종은 서버 반영 및 Stage/운영 인수 전 사용 가능으로 간주하지 않는다. 확인한 것은 로컬 소스이며 원격 배포 상태는 미확인이다. 상세 요청은 [PROFILE_EDIT_SERVER_HANDOFF.md](PROFILE_EDIT_SERVER_HANDOFF.md).
- 파일 역할/의존성/사용 예:
  - `lib/features/auth/presentation/pages/profile_setup_page.dart`: 가입/편집을 명시적인 생성자로 구분한 공용 입력 화면. Riverpod·기존 User·image_picker에 의존. 가입은 `ProfileSetupPage(user: user)`, 편집은 `ProfileSetupPage.edit(user: user)`.
  - `lib/features/auth/presentation/pages/settings_page.dart`: 기존 사용자 프로필 카드에서 편집 route push. 성공 후 authProvider 갱신으로 카드도 다시 표시한다.
  - auth datasource/repository/provider: 선택 `ProfileImageUpload`를 일반 수정까지 전달하고 공용 multipart 변환을 가입/편집에서 재사용한다. 예: `updateProfile(profile_image: image, workplace: '')`.
  - `lib/core/network/api_client.dart`: 기존 인증·갱신 경로에서 multipart 재전송을 지원한다.
  - 기존 auth 페이지/provider/datasource 테스트: 초기값·부분 저장·삭제·취소·실패 재시도·사진 bytes/캐시·401 재전송과 가입 회귀를 모의 검증한다. login 테스트 fake는 선택 이미지 인자 계약만 맞춘다.
  - `_docs/PROFILE_EDIT_SERVER_HANDOFF.md`: 서버 수정 위치·계약·DB/env·OpenAPI·정리/실패/롤백·인수 체크리스트. 서버 코드를 읽은 근거와 구현 요청을 구분한다. 사용 예: 서버 작업 이슈 첨부.
- 롤백: 이번 편집 생성자/설정 연결/일반 수정 이미지 전달·재전송 변경을 되돌린다. 서버 배포 후 자유 직종 데이터가 있으면 enum 제약을 강제 복구하지 않는다.
- 검증: 전체 Flutter 테스트 227 pass·기존 skip 1, 변경 Dart 12개 분석 진단 0건·포맷 변경 0건. 실제 서버/S3·실기기 사진 변경은 서버 인수 후 확인한다.

## 미커밋 변경 정리·재검증 (2026-11-09)

- Debug 전용 호환 번호 테스트 옵션·실행 구성, 로그인/설정의 개인정보처리방침 공용 링크, 빌드 1.0.0+4 및 출시 진행 문서의 기존 변경 14개 파일을 검토해 로컬 커밋으로 보존한다. 상세 파일 역할·의존성·사용 예·Behavior change는 아래 관련 절과 ADR-0036을 따른다. 추가 앱 코드 변경은 없다.
- 전체 Flutter 테스트 214 pass·1 skip, Debug 번호 0 적용/-1 기본값 복구 각각 2 pass, 변경 Dart 7개 분석 진단 0건·포맷 변경 0건 및 실행 JSON·diff 검사를 통과했다. 이번 작업에서 스토어·서버 상태를 재검증하거나 변경하지 않았다. 롤백은 해당 정리 커밋의 일반 git revert이며 검증 세부 결과는 WORKLOG를 참조한다.

## 앱 개인정보 선언 게시 (2026-11-08)

- Chrome에서 15개 데이터 유형의 목적·연결·추적 응답을 실제 저장하고, Apple 최종 게시 동의에 사용자 확인을 받은 뒤 23:09(Asia/Seoul) 게시했다. ‘몇 초 전에 게시함’ 문구와 새로고침 후 게시 기록·15개 응답 유지를 직접 확인했다. 아래 과거 유형 화면까지 진행/미게시 상태는 이 기록으로 대체한다. 최종 App Review는 미제출이다.
- 이름·이메일·전화·대략적인 위치·연락처(친구/그룹 관계)·사진/비디오·고객 지원·기타 사용자 콘텐츠·사용자 ID·기기 ID·제품 상호 작용·기타 사용 데이터·실적 데이터·기타 진단 데이터·기타 데이터 유형을 선언했다. 모두 사용자 연결 있음·추적 없음. 고객 지원은 문의 보관에 대한 사용자 확인을 반영했다.
- 실제 빌드의 GoogleSignIn/Firebase/Kakao 수집 선언과 서버 저장/운영 로그를 대조했다. 사용자 ID·기기 ID·기타 진단·기타 데이터는 앱 기능과 분석, 기타 사용 데이터는 분석, 나머지는 앱 기능 목적이다. 목적별 근거는 APP_STORE_RELEASE_CHECKLIST 상단 표를 참조한다. 개인정보 선언만 변경했으며 실제 수집 동작·API·동의 계약은 변경하지 않았다. 수정/롤백은 포털 답변 편집·재게시로 수행한다.

## 개인정보처리방침 링크·빌드 4 (2026-11-08)

- 사용자 제공 패치를 검토하고 앱/테스트/버전 변경 부분을 실제 적용했다. 공용 URL 열기/오류 안내로 정리하여 로그인 화면 `개인정보처리방침 보기`와 설정 → 지원 → `개인정보처리방침`에서 동일한 `https://www.shiftmate.co.kr/privacy`를 외부 브라우저로 연다. 일반 약관 안내 문구·OAuth/가입 동의 계약·수집 항목·API 호환 번호는 변경하지 않는다.
- 신규 `lib/core/utils/privacy_policy.dart`: Cupertino·기존 url_launcher에 의존하는 공개 정책 URL·`PrivacyPolicyLauncher` 경계·`openPrivacyPolicy(context, launcher: ...)`를 제공한다. 로그인/설정 생성자의 `launch_privacy_policy` 콜백으로 외부 브라우저 열기를 대체하여 검증한다. 실패/플랫폼 예외는 URL이 포함된 재시도 안내로 처리하고 화면 해제 후에는 다이얼로그를 표시하지 않는다. 앱 전역 상태나 새 Provider/Route를 추가하지 않는다.
- Behavior change: 로그인 전후 정책 페이지에 실제 접근 가능한 진입점 추가. `pubspec.yaml`은 1.0.0+4이며 Release 호환 번호는 1이다. 빌드 3의 IPA·Archive는 `build/ios/releases/1.0.0-3/`의 `ipa/`·`Runner.xcarchive`로 보존했다. 신규/기존 로그인·설정·프로필·인증 상태·업데이트 테스트 44개, 변경 Dart 분석 진단 0건을 확인했다. 빌드 4 생성·배포 서명/운영 설정·무결성 검증, Transporter 전송과 Connect 처리/기존 동일 수출 규정 답변을 완료했고 제출용 빌드를 4로 교체·저장했다. 새로고침 후 빌드 4 유지도 직접 확인했다. WORKLOG/출시 체크리스트에 산출물 해시·검증·시간을 기록했다. 개인정보 설문 게시·실기기 링크 확인·최종 심사 제출은 남아 있다.
- 사용자 보고: 빌드 3 전송/처리 완료, 연령 등급 글로벌 16+/대한민국 15+ 저장 및 콘텐츠 권리 1번 저장 완료. 앱 개인정보는 수집함 선택/유형 화면까지 진행했고 세부 답변·게시는 미완료다. 아래 과거 출시 상태보다 이 보고를 우선하며 직접 포털 조작/검증으로 확대하지 않는다.
- 롤백: 이번 링크·공용 helper·검증·빌드 번호 변경만 되돌리거나 보존한 빌드 3을 선택한다. 기존 Debug 버전 테스트 변경과 서버 정책은 유지한다.

## 잔여 작업 전체 보존 (2026-11-08)

- 후속 사용자 요청으로 업데이트 기능 커밋에서 제외했던 프로필 이미지 인증·계정 전환 캐시 무효화, 로컬 API 디버그, iPhone 전용 설정, 출시/개인정보 문서 및 스크린샷도 이번 커밋 범위에 포함한다. 빌드 2에 포함된 기존 프로필 이미지 수정 등의 소스를 함께 보존한다.
- 영향: 보호된 프로필 이미지 요청과 개발 실행 옵션, iPhone 지원 범위 및 출시 전달 자료. 각 기능의 동작·검증·파일 역할은 아래 관련 절과 ADR-0030~0034, 출시 체크리스트를 참조한다. 환경 파일·서명 비밀값·Archive/IPA는 Git에 추가하지 않는다.
- 롤백: 이번 잔여 변경 커밋을 일반 `git revert`로 되돌린다. 서버 배포·앱 업로드·심사 제출 상태는 그대로다.
- 보존 결과: 잔여 변경 35개 파일을 `a123a07`로 origin/main에 push했으며 원격 HEAD 일치를 확인했다. 상세 범위·검증 결과는 WORKLOG의 같은 날짜 완료 항목에 기록했다.

## 서버 API 호환 버전·필수 업데이트

- 로컬 실기기 QA: `DEBUG_API_COMPATIBILITY_VERSION=0`은 Debug에서만 적용하며 Profile/Release 번호는 1을 유지한다. `ShiftMate (debug local update test v0)` 구성으로 로컬 최소값 1보다 한 단계 낮은 앱을 실행한다. 서버값 0은 비활성이다. 설정·복구·파일 역할은 APP_VERSION_POLICY의 로컬 실기기 구버전 테스트 절을 참조한다. 2026-11-08 사용자 서버 배포 완료 보고 및 Stage/운영 정책 GET 200·최소값 0을 확인했으며, 후속 사용자 정정에 따라 이번 실기기 테스트 대상은 로컬 서버다. 아래 미배포 설명은 이전 작업 시점 이력이다.
- 실기기 결과: 로컬 공개 정책 최소값 1·HTTP 200을 직접 확인하고 사용자가 iPhone의 ‘업데이트가 필요해요’ 화면을 확인했다. 차단 검증 완료이며 Store 이동·복귀와 기본 번호 1 복구는 후속이다. 테스트 코드·문서는 WORKLOG에 기록했다.

- [APP_VERSION_SERVER_HANDOFF.md](APP_VERSION_SERVER_HANDOFF.md)는 서버 담당자 전달용 코드 반영·초기 env·실제 HTTP 수용 기준·배포 순서·롤백·결과 회신 가이드다. 서버 기능 커밋 90ece07 및 앱 정책 계약에 의존한다. 사용 예: 서버 담당자에게 가이드와 전달 패치를 넘기고 배포 결과를 회신받는다. 메시지 전송·운영 배포는 수행하지 않았다.

- 재빌드 완료: Archive·IPA 1.0.0(2), 앱 내부 호환 번호 1. 현재 작업 트리 전체 테스트 206 pass·1 skip 및 변경 파일 분석 진단 0건, 서버 선택 테스트 23건·TypeScript 통과. IPA의 새 게이트/API 경로·스토어 플러그인·운영 API·배포 서명/권한·무결성을 검증했다. 빌드 2에는 작업 당시 미커밋 프로필 이미지 수정 등도 포함되며 업데이트 기능 선별 커밋과 소스 범위가 달랐다. 후속 요청에 따라 이 잔여 소스도 별도 커밋 범위에 포함한다. 이전 빌드 1은 `build/ios/releases/1.0.0-1/`로 보존했다. 서버 커밋 `90ece07`은 origin 기능 브랜치로 push했고 전달 패치를 준비했다. 서버 배포·앱 업로드·심사 제출은 미수행이다.

- 사용자 확정(2026-11-08): App Store 버전/빌드 번호와 별도인 앱 내부 `AppConstants.api_compatibility_version=1`을 서버 최소값과 비교하고, 최소값 미만이면 업데이트 전까지 이용을 차단한다. Apple ID `6831957246`은 스토어 이동용이다. 현재 사용자 표시 버전은 1.0.0, 새 빌드 번호는 2다.
- `CupertinoApp.builder → AppUpdateGate → AppUpdateController → AppUpdateRepository(Dio/SharedPreferences) → GET /app/version-policy` 흐름이다. 시작/복귀에 5초 내 확인하고 이미 확인된 차단은 장애에도 유지한다. 캐시 없는 최초 실패는 허용한다. 앱 전역 domain state는 ProviderScope 수명, 스토어 버튼 상태는 UI state다.
- 신규 feature/테스트의 파일 역할·의존성·사용 예, FE/BE 계약·선택 env·운영 적용 순서·rollback은 [APP_VERSION_POLICY.md](APP_VERSION_POLICY.md), 결정은 ADR-0035를 참조한다. 서버 구현은 develop 기반 `codex/app-compatibility-policy` 작업이며 실제 배포는 미수행이다. 서버 최소값을 올리기 전에 해당 내부 호환 번호를 지원하는 앱을 스토어에 먼저 공개해야 한다.

## App Store 출시 준비 문서

- 2026-11-08 스크린샷 폰트 검증: Figma 실제 홍보 텍스트는 Noto Sans KR Black/Medium/Regular 32개. 공식 SIL OFL 1.1·FAQ 및 앱 화면의 Cafe24 Ssurround/Air 로컬 라이선스 네 페이지 확인 결과, 제작 PNG의 상업 홍보 사용이 허용된다. 이미지 안의 폰트 출처 표기·별도 구매는 필요하지 않다. 폰트 파일 자체 재배포 시 라이선스 동봉은 별도 조건이며, 앱 바이너리 동봉 상태·전체 콘텐츠 권리 검증은 이번 범위 밖이다. 근거·조건·검증은 출시 체크리스트의 폰트 라이선스 확인 절을 참조한다.

- 2026-11-08 빌드 완료: 후속 첨부 화면에서 심사 로그인 정보 및 보조 계정 메모 입력 확인(비밀번호 미기록). Xcode 27.1(27A9275)·iOS SDK 27.1·Flutter 3.38.5/Dart 3.10.4로 `build/ios/archive/Runner.xcarchive` 및 `build/ios/ipa/ShiftMate.ipa` 1.0.0(1) 생성. Release 운영 API·Production OAuth/Firebase·iPhone 전용·배포 서명/권한·IPA 무결성 검증 완료, 기존 테스트 196 pass·1 skip. 전체 정적 분석은 기존 info 33건(error/warning 0). 기본 LaunchImage 안내 1건 유지. 산출물 역할·의존성·명령·SHA-256·롤백은 출시 체크리스트의 제출용 빌드 결과를 참조한다. Connect 업로드·Apple 서버 검증·실기기 실행·심사 제출은 미수행이며, 과거 Xcode 16.2 및 빌드 미생성 상태는 당시 이력이다.

- 2026-11-08 심사 계정 후속 보고: `shiftmate.review1@gmail.com`, `shiftmate.review2@gmail.com` 두 Google 계정 생성 및 ShiftMate 회원가입 완료(사용자 보고). 친구·그룹 연결, 예시 근무표, 제출 빌드 접속 서버에서의 로그인 및 Connect 계정 정보 저장은 미확인이다. 비밀번호는 저장소에 기록하지 않는다. 아래의 Google 심사 계정 준비 대기 설명 중 생성·가입 단계만 이번 보고로 대체한다.

- 2026-11-08 최신 사용자 보고: Connect에 저작권 `2026 박현서`, 심사 연락처, 설명·홍보 문구·키워드·지원/개인정보 URL·심사 메모를 저장했고 무료·대한민국 한정 및 iPhone 스크린샷 4장 등록을 확인했다. Codex 직접 포털 검증은 아니다. Google 심사 계정·제출용 빌드·개인정보 설문·연령 등급·콘텐츠 권리 확인이 남아 있다. 현재 승인 후 자동 출시이며 최종 제출 전 재확인한다. 심사는 미제출이다. 아래 과거 기록의 포털 미입력 상태는 이번 명시 항목에 한해 대체하며, 공개 개인정보 페이지 최종 검증 완료로 확대하지 않는다. 심사용 연락처 입력은 공개 지원 이메일 변경을 뜻하지 않는다.

- 2026-11-08: 실제 앱 첨부 화면으로 [Figma 출시 스크린샷](https://www.figma.com/design/bkMSAJCfP2X28FuyNJu1Ej?node-id=2-2) 4종을 제작했다. `artifacts/app_store_screenshots/`의 두 규격 폴더(1290×2796, 1179×2556)는 제출용 RGB PNG 각 4장, `preview.png`는 구성 확인용, `ShiftMate_AppStore_Screenshots.zip`은 전달용 묶음이다. 원본 `../design/KakaoTalk_Photo_2026-11-08-19-29-18 001.png`~`004.png`와 Figma 편집본에 의존하며 앱 런타임 의존성은 없다. 사용 예: ZIP 해제 후 해당 규격의 01~04 이미지를 Connect에 등록한다. 문구·원본 매핑·검증·롤백은 아래 출시 체크리스트의 2026-11-08 제작 결과를 참조한다. 실제 Connect 등록·심사 제출은 미수행.

- [`APP_STORE_RELEASE_CHECKLIST.md`](APP_STORE_RELEASE_CHECKLIST.md): 첨부 체크리스트 전체와 심사 준비 진행 상태·근거·다음 작업을 관리한다.
- 의존성: 이 문서의 앱 식별자, iOS Xcode 설정, Apple Developer / App Store Connect 실제 상태.
- 사용 예: 계정·서명·심사 자료 검증을 완료할 때 체크 상태와 날짜별 증거를 갱신한다. 등록·결제는 사용자 확인 완료이며 포털 활성화·배포 서명은 별도 검증한다.

- 출시 문서 상단의 「2번 준비」는 구현 근거에 맞춘 한국어 등록 문구, 아이콘 검사 결과, iPhone 촬영 계획 및 후속 iPad 지원 과제와 공개 URL 미결 항목을 포함한다. 포털 등록 완료와 로컬 초안을 구분한다.

## App Store 공개 페이지 전달 파일

- [`app_store_web/FE_PRIVACY_CONTRACT_REPLY.md`](app_store_web/FE_PRIVACY_CONTRACT_REPLY.md): BE-05 화면·상태·DTO·오류·SDK 경계 FE 회신안. 기존 인증 코드와 BE 제안에 의존한다. 합의 후 계약 테스트/구현 기준으로 사용하며 현재 후보 필드를 전송하지 않는다.


- [`app_store_web/PRIVACY_ACTION_PLAN.md`](app_store_web/PRIVACY_ACTION_PLAN.md): 문서 수정 완료·FE/BE 프로그램 요청·운영 확인을 ID/담당/완료 기준으로 나눈 작업표. API·운영 결과 회신 후 상태를 갱신한다.
- [`app_store_web/BACKEND_PRIVACY_REQUEST.md`](app_store_web/BACKEND_PRIVACY_REQUEST.md): 서버 담당자 전달용 이미지 삭제·탈퇴 감시·기기/작업 정리·가입 계약 요청서. 코드 근거와 수용 기준·운영 회신 양식을 포함하며 직접 전송하지 않았다.


- `_docs/app_store_web/support.html`: 확정된 지원 이메일·문의 방법·탈퇴 요청 경로를 제공하는 독립 HTML. 외부 자산·빌드·API 의존성 없음. 사용 예: 서버 `/support` 응답.
- `_docs/app_store_web/PRIVACY_POLICY.md`: 운영자가 채택한 보관 정책·실제 코드 근거 기반 개인정보처리방침 편집 정본. 2026-10-18 시행 v1.0 공개 문안으로 정리했다.
- `_docs/app_store_web/privacy.html`: 위 MD와 동일 본문의 단일 HTML. 검토 배너·개발 메모를 제거했다. 실제 계약/국외 이전 고지 대조와 공개 재게시·제출은 별도다. 두 파일을 함께 갱신하고 최종 HTML을 서버 `/privacy` 응답으로 사용한다.
- [`app_store_web/PRIVACY_REVIEW.md`](app_store_web/PRIVACY_REVIEW.md): 코드 근거·실제 URL 응답·운영 확정 목록. 서버 담당자의 공개 전 검토에 사용하며 웹에 게시하지 않는다.
- [`app_store_web/DEPLOY_GUIDE.md`](app_store_web/DEPLOY_GUIDE.md): 서버 담당자용 Nginx·파일 배치·검증·롤백 및 정책 확정 체크리스트. 서버 환경에 맞춰 적용하며 실제 배포는 담당자가 수행한다.

### 개인정보 운영 정책 채택 (ADR-0032)

- 최신 사용자 확정: 최초 시행일 2026-10-18, 일반 로그/DB 백업 30일·문의 완료 후 1년 삭제 적용 완료, 이미지 별도 백업 없음. 개인정보 MD/HTML은 공개 문체 v1.0으로 갱신. 계정별 외부 처리/국외 이전 고지의 완결성은 실제 계약 대조 필요. 서버 재게시·심사 제출 미수행.


- BE-05 최신 상태: 구현·검증 완료(2026-10-18 사용자 명시 확인). 이전 미구현/합의 대기 설명은 당시 이력이다. Codex 직접 코드/테스트 검증은 아니며 제안 DTO를 실제 계약으로 확정하지 않는다. 다른 운영 검증 대기 항목에는 이 완료 상태를 확대 적용하지 않는다.


- 최신 사용자 전달: BE-01~04 main 코드 배포 완료. 기존 배포 미확인 기록을 대체한다. 실삭제·cleanup·호스트 timer/SMTP·로그/백업/메일 보관 설정은 별도 검증 대기.
- AWS 개인 계정·개인용 Gmail 확인 완료. S3 서울·복제/CDN 없음에 더해 버전 관리 off 확인. 프로필 사진 별도 백업은 미확인. 시행일은 조건부 제안으로 미확정.


- 최신 사용자 정정: ‘모두 완료’ 답변 철회. BE-01~04는 구현 및 DB migration/S3 조회 권한 준비 보고가 있으나 운영 배포·파기·감시·보관 설정은 미검증/미완료.
- 국내 홈서버 수동 Stage·운영 DB 백업 존재 보고. 최대 보관 기간·30일 순환 삭제·정기 백업·복원 시험 미확인. 이미지 별도 백업 유무도 미확인. 시행/개정일과 AWS/Gmail 계정 유형은 미확정. 상세 증거 상태는 PRIVACY_REVIEW의 최신 운영 상태 표를 우선 적용한다.


- 2026-10-18 사용자 정정: 프로필 이미지는 AWS S3 저장. API·DB 홈서버 운영과 분리한다. 이미지 서울 리전 ap-northeast-2·복제/CDN 없음 사용자 확인. 별도 백업 위치·계약 법인·실제 파기는 미확인. 기존 이미지까지 국내 홈서버 설명을 대체한다.


- BE-01~04 결과 전달서 수신 및 인접 서버 c1af0f7 핵심 소스 확인: 관리 이미지 파기·탈퇴 감시·기기 cleanup·retention 강제 구현. 실제 홈서버 적용은 대기다.
- BE 보고의 추가 승인 정책: 무연결 비활성 기기 30일 경과 후 정기 정리, 완료 탈퇴/종료 푸시 30일, 미완료 7일 초과 경보·30일 이내 운영자 최종 조치. 실제 일일 cleanup 주기와 예외는 운영 절차를 따른다.
- BE-05는 합의 전 제안. 신규 API·DB·가입 필드·연령 차단·SDK 호출 순서 변경은 아직 수행하지 않았다.


- 개인정보처리자·보호 담당자: 박현서. 연락처 `sspp8585@gmail.com`.
- 사용자 채택: 탈퇴 처리 목표 7일 이내, 일반 서버/Nginx 로그 최대 30일, 백업 최대 30일 순환 삭제, 문의 처리 완료 후 1년. 법정 의무 기록은 별도 적용. 운영 설정 구현 완료를 뜻하지 않는다.
- 만 14세 미만 가입·이용 미허용 정책. 가입 제한의 실제 구현·운영은 후속 확인 필요.
- 분석·충돌 수집 SDK는 도구 미정·현재 미도입. 도입 전에 정책·App Privacy를 갱신한다. 기존 FCM·Gmail의 외부 처리는 별도다.
- 공개 지원 URL: `https://www.shiftmate.co.kr/support`(2026-10-18 GET 200 확인). `/privacy`는 최초 확인에서 404였으나 후속 GET 200으로 검토본 공개 확인. 최종 정책 확정·재게시가 필요하다.

## 프로젝트 개요

**ShiftMate**는 교대 근무 일정 관리 및 공유를 위한 Flutter 모바일 애플리케이션입니다.

### 주요 기능

- 교대 근무 일정 관리 (데이/이브닝/나이트 등)
- 캘린더 기반 일정 조회 및 편집
- 친구 간 일정 공유
- 카카오·네이버·Google·Apple OAuth 로그인
- FCM 친구·그룹 푸시 알림과 인앱 알림 목록 연결

### 기술 스택

- **프레임워크**: Flutter (Cupertino 디자인)
- **상태관리**: Flutter Riverpod 2.6.1
- **네트워크**: Dio 5.7.0
- **인증**: 카카오 Flutter SDK, 네이버 iOS/Android 네이티브 SDK,
  `google_sign_in` 7.2.0, `sign_in_with_apple` 7.0.1
- **로컬 저장소**: Flutter Secure Storage, Shared Preferences
- **푸시**: Firebase Core/Messaging, Flutter Local Notifications
- **코드 생성**: Freezed, JSON Serializable

### 최초 App Store 출시 범위

- 2026-10-18 사용자 확정: 대한민국 한정, 무료, 앱 내 결제 없음(ADR-0031).
- 공개 고객 문의 이메일: `sspp8585@gmail.com`.
- 서비스는 앱으로 제공하며 지원·개인정보처리방침은 기존 `shiftmate.co.kr` 도메인에 정적 HTML로 제공할 방향이다. 실제 www 호스트의 `/support`·`/privacy`는 GET 200 확인했으며 정책의 공개 최종 내용은 별도 검증 대상이다. 2026-11-08 사용자 보고로 App Store Connect 무료·대한민국 한정 설정 및 지원/개인정보 URL 저장 완료를 확인했다.

### iOS 지원 기기

- 최초 출시는 iPhone 전용이다(2026-10-18 사용자 결정, ADR-0030).
- `ios/Runner.xcodeproj/project.pbxproj`의 Debug/Profile/Release `TARGETED_DEVICE_FAMILY = 1`을 사용한다.
- iPad 네이티브 지원·UI 검증·전용 스크린샷은 후속 업데이트 과제다. iPhone 앱의 iPad 호환 실행 차단을 뜻하지 않는다.

### 앱 브랜드 및 플랫폼 식별자

- 사용자 노출 브랜드명과 Android/iOS 표시 이름은 `ShiftMate`를 사용한다.
- Dart 패키지명은 `shift_mate`를 사용한다.
- Android `namespace`와 `applicationId`, Kotlin 패키지는 `com.hspark.shiftmate`를 사용한다.
- iOS Runner Bundle ID와 네이버 전용 URL Scheme은 `com.hspark.shiftmate`를 사용한다.
  Google iOS client와 Android OAuth client도 같은 Bundle ID/package name을 등록한다.
- `calendar`는 캘린더 기능·도메인을 나타내는 명칭에만 사용하고 앱 브랜드 식별자로 사용하지 않는다.

### UI 디자인 시스템

- 디자인 기준은 Shift Harmony 문서(`../design/DESIGN.md`,
  `../design/design prompt/DESIGN.md`,
  `../design/design prompt/flutter_fe_development_prompt_shift_harmony.md`)를 따른다.
- 앱 구조는 기존 Flutter Cupertino 기반을 유지하고, Material 3 전환은 하지 않는다.
- 공용 팔레트/타이포/보더 토큰은 `lib/core/theme/app_theme_tokens.dart`, 접근 facade·형태/간격은 `app_theme.dart`에 둔다. 화면은 `AppTheme.of(context)`로 실제 Cupertino 밝기에 맞는 값만 사용한다(ADR-0145).
- Cafe24 폰트는 사용자 요청으로 재활성화했다. 본문·버튼·탭·피커는
  `AppTheme.default_font_family` (`Cafe24SsurroundAir`), 공용 제목은
  `AppTheme.heading_font_family` (`Cafe24Ssurround`)를 사용한다.
- `assets/fonts/Cafe24SsurroundAir-v1.1.ttf`와 `Cafe24Ssurround-v2.0.ttf`는
  pubspec에 별도 family로 등록된 본문/제목 자산이다. 사용 예는 `body_large`/`heading_small`이다.
  `License-Ssurround.pdf`와 `License-SsurroundAir.pdf`는 라이선스 원본 보관용이며 runtime 의존성은 없다.
- ADR-0028 구성을 재적용하며 ADR-0029의 해제 상태는 종료했다.
  기존 fontWeight는 유지하므로 굵은 본문도 Air를 사용하고 필요하면 굵기를 합성한다.
- 핵심 토큰(라이트 기준, 다크 대응값은 ADR-0145 계획 7절과 실제 AppThemeTokens):
  - 배경: `#F8F9FB`
  - Primary: `#0061A4`
  - Surface: `#FFFFFF`
  - Surface container: `#F2F4F6`, `#ECEEF0`, `#E0E3E5`
  - Text: `#191C1E`, 보조 텍스트 `#414750`
  - Outline: `#C1C7D2`
- 카드/섹션은 현재 테마 surface(라이트 흰색/다크 #1C1F24) + 16px radius + 얇은 outline을 기본으로 한다.
  무거운 shadow는 쓰지 않고, 선택/상태 강조는 색상 tint와 border로 표현한다.
- 입력/작은 컨트롤은 12px radius, badge/chip은 pill 성격의 16px radius를 사용한다.
- 근무 타입 색상, 공휴일 빨간색, 성공/오류/소셜 로그인 브랜드 색처럼 의미가 있는 색은
  공용 surface 규칙과 별도로 유지한다.
- 파일 역할/의존성/사용 예:
  - `lib/core/theme/app_theme.dart`와 `app_theme_tokens.dart`: Shift Harmony의 정적 형태·라이트 기준 및 context 기반 공용 표시 토큰과 `CupertinoThemeData`를 제공한다.
    `AppTheme.of(context).cardDecoration()`·`AppTheme.of(context).body_large`처럼 사용한다. 페이지/위젯은 색·타이포를 직접 하드코딩하지 않는다.
    `surface_container_highest_color`는 비활성/최대치 도달 버튼 배경처럼 더 높은 surface 상태에 사용한다.
    `theme.readableForegroundColor(fill, canvas_color: parent)`는 합성 배경의 상대휘도 대비를 계산해 4.5:1을 만족하는 선호색, 고정 밝은/어두운 ink, 필요 시 black/white를 선택한다. `theme.markerOutlineColor(fill, parent)`는 두 모드에서 합성된 채움색과 배경의 대비가 2:1 미만일 때 테두리 색을 반환한다. `theme.markerBorderColor(color, parent)`는 이미 테두리가 있는 위젯에 같은 조건을 적용한다.
  - `lib/core/utils/korean_holidays.dart`: 한국천문연구원 특일 정보 API의 요청 월 앞뒤 1개월
    공휴일을 조회하는 앱 공용 데이터 원천이다. 날짜·이름과 조회 완료 월을 메모리에 병합하고
    `SharedPreferences`의 `korean_holidays_cache_v1` JSON에 저장한다. `main.dart`는 앱 시작 시
    `initialize()`를 호출해 이전 실행의 캐시를 먼저 복원하며, 메인·친구 캘린더는 월 이동 시
    `getHolidaysForYear(year, month: month)`를 호출하고 동기 `isFixedHoliday()`로 렌더링한다.
    같은 연도/월의 동시 요청은 하나의 Future를 공유하고, 1월·12월 조회 결과는 실제 날짜 연도에
    나누어 저장한다. 사용 예는 날짜 셀의 `holidayPredicate`와 선택일 카드의 `getHolidayName()`이다.
  - `test/core/utils/korean_holidays_test.dart`: 가짜 API 조회 결과가 로컬 저장소에 기록되고 메모리
    초기화 후 다시 복원되는지, 연도 경계 날짜가 실제 연도 캐시에 보존되는지 검증한다.
  - `lib/features/calendar/presentation/pages/calendar_page.dart`: 메인 캘린더 화면.
    `TableCalendar`와 `/calendar/range` 응답을 결합해 저장된 근무표/개인 일정을 표시한다.
    월 헤더를 누르면 공용 `YearMonthPickerSheet`를 열고, 사용자가 선택한 연도/월로 이동한 뒤
    해당 기간의 캘린더와 공휴일 데이터를 로드한다.
    일반 달력은 별도 surface 카드 없이 페이지 배경에 바로 표시한다. 기본 상태에서 날짜 아래에
    근무 코드 배지를 노출한다. 화면 높이 750px 미만에서는 캘린더 형식을 2주 보기로 고정하고
    52px 행 높이를 사용하며, 750px 이상에서는 기존 월/2주/주 형식과 56px 행 높이를 유지한다.
    위로 드래그하면 기존 48px compact 점 표시로 접을 수 있으나 750px 미만의 2주 형식은 유지된다.
    날짜 셀은 행 높이를 다시 수동 계산하지 않고 `TableCalendar`가 전달한 실제 가용 높이를 채우며,
    2px 외부 여백을 제외한 영역에 날짜와 근무 배지를 배치해 작은 화면에서도 넘치지 않게 한다.
    선택일은 8% primary tint 배경과 2px primary dark outline 사각형, 굵은 날짜 텍스트로 표시하며
    별도 원은 그리지 않는다. 선택 여부가 날짜 의미 색상을 덮어쓰지 않으므로 토요일은 primary blue,
    일요일과 공휴일은 accent red를 선택 후에도 유지한다.
    선택 배경은 날짜 콘텐츠와 분리해 셀 전체 너비를 채우지 않는다. compact 점 보기에서는
    날짜와 점을 감싸는 48x48px, 근무 코드 보기에서는 58x58px 설정값을 사용하되 실제 크기는
    날짜 셀의 가용 너비·높이로 제한된다. 선택 배경의 하단 오프셋은 compact 8px, 근무 코드 보기
    4px이며, 날짜 콘텐츠는 선택 여부와 관계없이 2px 사방 padding을 사용해 숫자 위치를 고정한다.
    `CalendarStyle.tablePadding` 하단 8px이 마지막 행 선택 배경의 offset을 내부 `PageView` 경계에
    포함하고, 일정 카드 앞 외부 간격은 4px을 사용해 기존 달력 본문-to-카드 간격 12px을 유지한다.
    오늘은 선택 여부와 관계없이 옅은 캡슐 배경과 기존 폰트의 16px 숫자로 구분한다(ADR-0134).
    일요일과 공휴일은 red 계열, 토요일은 primary blue 글자색을 유지한다.
    우측 상단 `+` 버튼으로 근무 추가 모드에 들어가면 선택일 헤더 아래에 근무 타입 원형
    버튼을 표시한다. 날짜 헤더 오른쪽의 `완료` 버튼 높이는 최소 48dp다.
    원형 버튼은 최소 48dp이며 가능한 폭에서 한 행에 최대 5개를 배치한다. 버튼 행이 가용 높이를
    넘으면 카드 안에서 스크롤할 수 있다. 버튼 안에는 코드와 이름을
    표시하며, 선택 시 해당 타입 색상의 tint와 굵은 outline을 사용한다.
    버튼을 누르면 `_schedules`에 선택 근무를 임시 저장한 뒤 다음 날로 자동 이동한다.
    날짜 헤더/완료 버튼, 버튼 그리드, 안내 문구는 하나의
    `surface_container_low_color` 카드 영역 안에 둔다. 선택일 일정 카드와 근무 설정 카드는
    같은 `Expanded` 하단 슬롯을 사용해 `+` 버튼 전후 외부 크기를 유지한다. 근무 추가 모드 진입은
    현재 `CalendarFormat`과 확장/compact 상태를 변경하지 않으며, 행 높이도 기존 확장 52/56px 또는
    compact 48px을 유지한다. 확장 상태에서는 날짜 셀 아래 근무 코드 배지를 사용하고, compact
    상태에서는 기존 작은 marker를 사용한다. 입력 중에는 수직 드래그 확장/축소를 잠근다.
    화면 높이가 750px 미만이면 전역 반응형 규칙에 따라 2주 보기를 계속 유지한다.
    다음 날 자동 이동은 `_selected_day`와 `_focused_day`를 함께 갱신해 월/2주 보기의 표시 페이지가
    선택일을 따라가게 하며, 캘린더·공휴일 데이터 추가 조회는 월 경계를 넘을 때만 실행한다.
    근무 설정 카드의 헤더 아래 본문은 사방 8dp 패딩을 사용한다.
  - `lib/features/calendar/application/calendar_range_state.dart`,
    `calendar_range_notifier.dart`: 메인·친구 캘린더가 공유하는 조회 상태다. 페이지가 주입한
    loader로 전월 1일~다음월 말일을 조회하고, 월별 loaded/loading 집합과 in-flight Future로
    동일 월 요청을 합친다. `WorkShiftApiModel`과 `EventApiModel`을 정규화된 날짜 맵에 병합하며
    생성·근무 저장·삭제 결과를 같은 캐시에 반영한다. 오류는 `last_error`와 증가하는
    `error_revision`으로 UI에 전달한다. 메인은 `calendarRangeProvider`, 친구는 친구 ID를 키로 한
    `friendCalendarRangeProvider`를 사용하고 두 Provider 모두 `autoDispose`다.
  - `lib/features/calendar/presentation/providers/calendar_range_provider.dart`,
    `lib/features/friend/presentation/providers/friend_calendar_range_provider.dart`: 같은
    `CalendarRangeNotifier`에 각각 `CalendarService.getCalendarRange()`와
    `FriendService.getFriendCalendarRange(friend_user_id)` loader를 주입하는 조립 지점이다.
    페이지는 focused month를 `ensureMonthLoaded()`에 전달하고 state의 `workShiftFor()`와
    `eventsFor()`만 읽는다. 인증 계정 전환 시 `AuthNotifier`가 두 provider 캐시를 무효화한다.
  - `lib/features/calendar/presentation/models/calendar_day_presentation.dart`: API/더미 도메인
    데이터를 날짜 셀이 이해하는 `CalendarDayPresentation`으로 바꾸는 공용 표시 계약이다.
    단일 근무는 `CalendarBadgeIndicator`, compact 또는 다중 구성원 근무는
    `CalendarDotsIndicator`로 표현하고, 셀은 `compact`·`badge`·`dots` 레이아웃만 해석한다.
  - `lib/features/calendar/presentation/models/calendar_layout_policy.dart`,
    `controllers/calendar_viewport_controller.dart`: 750px 미만 2주 보기, compact 48px,
    상세 52/56px 규칙과 2000.01~2050.12 월 이동 경계를 한 곳에서 관리한다.
    focused/selected 날짜를 실제로 변경하고 월 변경 후 API를 요청하는 시점은 각 페이지가 소유한다.
  - `lib/features/calendar/presentation/widgets/calendar_viewport.dart`,
    `calendar_month_view.dart`: 메인·친구·그룹 캘린더가 함께 사용하는 연월 헤더, 수평 스크롤
    알림 경계와 `TableCalendar` 날짜 셀이다. 한국어 요일, 날짜 의미 색상, badge/dots,
    오늘 캡슐 배경, 선택 primary tint·2px outline을 한 곳에서 렌더링한다(ADR-0134). 각 페이지는
    `CalendarDayPresentation` builder와 날짜·페이지 선택 콜백만 주입하며, 메인의 근무 편집
    draft와 일정 추가, 친구 설정, 그룹 구성원 상세는 이 공용 위젯에 넣지 않는다.
    근무 코드 배지는 저장된 근무 색상을 배경으로 유지하고 코드 글자는 해당 배경과 대비되는
    공용 전경색을 사용한다.
  - `test/features/calendar/application/calendar_range_notifier_test.dart`,
    `test/features/calendar/presentation/controllers/calendar_viewport_controller_test.dart`,
    `test/features/calendar/presentation/models/calendar_layout_policy_test.dart`: 동일 월 요청 병합,
    3개월 범위·데이터 병합·실패 재시도·mutation 반영, 월 경계와 화면 높이별 형식/행 높이를
    각각 검증한다. 공용 캘린더 계약을 변경할 때 세 페이지 위젯 테스트와 함께 실행한다.
  - `lib/features/calendar/presentation/widgets/calendar_schedule_card.dart`: 메인·친구 캘린더가
    함께 사용하는 선택일 일정 카드. `CalendarScheduleHeader`는 일정 카드와 메인 근무 설정 카드가
    같은 16px 수평·8px 수직 padding, 최소28px 콘텐츠, 날짜/공휴일 타이포와 0.5px 하단
    구분선을 사용한다. ADR-0068에 따라 그룹도 같은 헤더를 사용하며 한 줄이면44.5px,
    좁은 폭/확대 글자에서는 필요한 만큼 높아진다. 선택일은
    `M월 d일 EEEE` 한국어 형식으로 표시하고 일정 수는 `N개의 일정` 문장 대신
    `CalendarScheduleSummaryChip`의 `일정 N개` pill로 배치하며, 일정이 없을 때도 `일정 0개`를
    명시한다. 이 공용 pill은 그룹의 `근무 N명`·`일정 N개`에도 사용한다. 일정 카드는 이 헤더와
    근무·개인 일정 행, 빈 상태를 제공한다. 메인은 근무 삭제 wrapper와 개인 일정 추가 footer를
    주입하고, 친구 캘린더는 기본 읽기 전용 근무 행을 사용한다.
  - `lib/features/calendar/presentation/widgets/shift_type_button.dart`: 근무 타입 선택 버튼 위젯.
    기존 `ShiftTypeButtonGroup`은 근무 추가 페이지/시트에서 Provider 기반 원형 버튼을 표시하고,
    `ShiftTypeSelectionGrid`는 메인 캘린더가 전달한 정렬된 `ShiftTypeInfo` 목록을 실제 너비와
    높이에 맞춰 최대 5열로 배치한다. 메인 그리드는 코드/이름, 선택 상태, 접근성 label을
    제공하며 선택 콜백으로 코드만 반환한다. 근무 색상을 코드 선호색으로 사용하되 버튼 배경과
    4.5:1 대비가 부족한 옅은 색은 공용 어두운 전경색으로 대체한다.
  - `lib/features/calendar/presentation/widgets/year_month_picker_sheet.dart`: 메인 캘린더와 근무 추가
    화면이 함께 사용하는 연도/월 선택 하단 시트. 현재 선택값 요약, `이번 달` 빠른 이동,
    연도·월 휠, 취소/이동 액션을 Shift Harmony surface/primary 토큰으로 표시한다.
    호출 화면은 자신의 `TableCalendar.firstDay`/`lastDay`와 같은 연도 범위를 전달하고,
    반환된 월의 1일을 focused day로 사용한다.
  - `lib/features/calendar/presentation/widgets/date_picker_sheet.dart`: 개인 일정의 시작일/종료일처럼
    일 단위 날짜를 선택하는 공용 하단 시트. 연도/월 선택 시트와 같은 핸들, 선택값 요약 카드,
    빠른 `오늘` 액션, surface 기반 피커 카드, 취소/적용 버튼을 제공한다. 호출 화면이 최소/최대
    날짜를 전달하며, 결과는 시간이 제거된 로컬 `DateTime`으로 반환한다.
  - `lib/features/calendar/presentation/widgets/time_picker_sheet.dart`: 개인 일정과 근무 타입의
    시작시간/종료시간처럼 시·분 단위 시간을 선택하는 공용 하단 시트. 선택 시간을 오전/오후
    형식으로 요약하고,
    `지금` 빠른 선택, 24시간 시·분 휠, 취소/적용 버튼을 날짜 선택 시트와 같은 구조로 제공한다.
    결과는 0~23시와 0~59분으로 정규화된 `Duration`으로 반환한다.
  - `test/features/calendar/presentation/widgets/year_month_picker_sheet_test.dart`:
    연도/월 선택 시트의 초기 선택값 표시, 선택 결과 반환, 취소 시 null 반환을 검증한다.
  - `test/features/calendar/presentation/widgets/date_picker_sheet_test.dart`: 날짜 선택 시트의 초기 날짜
    요약 표시, 선택 결과 반환, 취소 시 null 반환을 검증한다.
  - `test/features/calendar/presentation/widgets/time_picker_sheet_test.dart`: 시간 선택 시트의 초기 시간
    요약 표시, 선택 결과 반환, 취소 시 null 반환을 검증한다.
  - `test/features/calendar/presentation/pages/calendar_page_test.dart`: 캘린더/알림 서비스를 가짜 구현으로
    대체하고 390x740 크기에서는 2주 보기가 고정되는지, 390x750 경계 크기에서는 기존 월 보기가
    유지되는지 검증한다. 2주 보기의 두 번째 토요일에서 근무를 입력하면 선택일·focused day·표시
    페이지가 다음 일요일로 함께 이동하는 회귀도 확인한다. 390x740 compact 보기와 390x800 2주
    보기에서는 근무 설정 진입 전후 달력 형식·행 높이와 하단 카드 크기가 같은지도 검증한다.
    일정 카드와 근무 설정 카드의 헤더 좌표·크기·구분선 및 공휴일명이 같은지도 검증한다.
    근무 타입 수정 표시 업데이트를 발행하면 캘린더 range API를 다시 호출하지 않고 이미 로드된
    선택일 근무의 이름·색상·시간이 PUT 응답값으로 교체되는지도 검증한다.
    또한 선택된 토요일/일요일의 의미 색상과
    8% primary tint 배경·2px primary dark outline, 날짜·근무 배지 셀의 레이아웃 예외,
    확장/compact 보기의
    마지막 행 선택 사각형이 달력 경계 안에 포함되는지 검증한다.
  - `lib/core/navigation/main_tab_page.dart`: 인증 후 공통 하단 탭(캘린더·친구·알림).
    탭별 Navigator와 지연 생성 IndexedStack으로 날짜·목록·상세 탐색 이력을 보존한다.
    오늘 이동은 달력 헤더의 명시적 버튼이며 탭 재선택은 날짜를 초기화하지 않는다.
    `bottom_action_bar.dart`는 참조 없는 기존 ShiftAddPage용 레거시 위젯으로 남고 현재 메인/친구에서는 사용하지 않는다.
  - `test/features/calendar/presentation/widgets/shift_type_button_test.dart`:
    `ShiftTypeSelectionGrid`가 320x128 영역에서 타입 1~10개를 스크롤/오버플로우 없이 표시하는지,
    10개를 5개씩 2행으로 배치하는지, 선택 코드를 콜백으로 전달하는지, 옅은 근무 색상에서
    코드 글자가 공용 어두운 전경색으로 보정되는지 검증한다.
  - `lib/features/calendar/presentation/pages/shift_template_settings_page.dart`: 근무 패턴 설정 화면.
    `../design/stitch_shift_schedule_planner (4)/code.html` 시안의 중앙 `근무 패턴 설정`
    헤더, 근무 타입 수 배지, 카드형 근무 타입 목록, 하단 `근무 타입 추가` 버튼을
    Cupertino 기반 위젯으로 구현한다. 상단 `근무 패턴 설정` 헤더와 뒤로가기는
    `CupertinoPageScaffold.navigationBar`에 두어 설정 화면의 `CupertinoNavigationBar`와
    route 전환 시 같은 헤더 transition을 타게 한다. 근무 타입은 최대 10개까지 추가 가능하며,
    10개에 도달하면 추가 버튼을 `AppTheme.surface_container_highest_color` 배경으로
    비활성 표시하고 추가 모달 진입을 막는다. 이때 버튼 위에는 최대 10개 제한과 기존 타입
    삭제 후 추가 가능하다는 안내 문구를 표시한다. 추가 버튼은 스크롤 목록 안에 넣지 않고
    하단 안전영역을 반영한 고정 영역에 둬, 근무 타입이 10개여도 버튼과 마지막 카드가
    홈 인디케이터에 잘려 보이지 않게 한다. 시안 기준으로 이 화면 상단에는 템플릿 이름
    변경 액션을 노출하지 않는다.
  - `lib/features/calendar/presentation/widgets/shift_type_card.dart`: 근무 타입 목록 카드.
    원형 색상 배지 안에 코드, 오른쪽 본문에 이름과 시간 또는 `시간 없음`을 표시하고,
    삭제 버튼은 `CupertinoIcons.trash`와 outline 색상으로 표현한다. 카드는
    `ShiftTemplateSettingsPage`에서 편집/삭제 액션을 주입받아 사용한다. 원형 배지의 코드는
    저장된 근무 색상 명도에 따라 어두운색 또는 흰색을 선택해 낮은 농도에서도 읽을 수 있게 한다.
  - `lib/features/calendar/presentation/widgets/shift_type_form_modal.dart`: 근무 타입 추가/편집 화면.
    상단 뒤로가기, 52px 코드/이름/시간 요약 → 이름 → 표시 코드 → 표시 색상 → 시간 지정과 하단 저장이다.
    구체적인 반응형/시간 스위치/오류/포커스 정책은 상단 근무 타입 편집 재설계 구현 절과 ADR-0041을 따른다.
    기존 `CupertinoPageRoute`, 공용 `TimePickerSheet`, `HH:mm:ss` 요청과 코드 최대 3자/대문자 변환을 유지한다.
    중복은 입력 중 표시하지 않고 코드 포커스 이탈/저장 시 현재 템플릿 existingTypes와 대소문자 무관 비교하며
    편집 중인 자기 자신을 제외한다. 중복 notifier/포인터 비활성 오류 오버레이로 플랫폼 입력 연결을 유지한다.
    색상 행은 ShiftColorPickerPage의 완료 결과만 반영하며 최종색·기준색·정수 농도를 함께 보존한다.
    생성은 base_color/color_intensity를 함께 전송하고 색상 무변경 편집은 둘 다 생략한다.
    onCreate/onUpdate 콜백 성공 후에만 닫고 실패는 입력을 보존한다. 콜백 없는 테스트 호스트에는 DTO를 반환한다.
    UI state와 controller/focus/scroll/notifier는 화면이 소유·dispose한다.
  - `lib/features/calendar/presentation/widgets/shift_color_picker_page.dart`: 근무 타입 색상 선택 화면.
    좌측 뒤로가기/중앙 제목/우측 `완료`와 선택 미리보기→12개 프리셋→`선택한 색상 조절`을 제공한다.
    공통 16/14 타이포와 반경 16, 64px 미리보기, 52px 프리셋을 사용한다. 좁은 화면·큰 글자에서는
    미리보기를 세로로 배치하며 색상명 슬롯은 최소 24px에서 내용에 맞게 확장한다.
    뒤로가기는 값을 반환하지 않으며 완료만 최종 색상·기준 색상·정수 농도의 `ShiftColorSelection`을 반환한다.
    색상 농도는 서버 계약의 고정 흰색 `#FFFFFFFF`와 선택한 기준 색상을 정수 0~100 퍼센트로
    혼합하고 alpha를 항상 1로 고정한다. 각 RGB 채널을 서버와 같은 식으로 반올림해 테마 변경과
    무관하게 최종 색상을 일치시킨다. 0%는 불투명 흰색, 100%는 불투명 원본 색이며 중간값은
    배경이 비치지 않는 옅은 색이다. 계산/선택값은 `shift_color_selection.dart`에 공유한다.
  - `lib/features/calendar/presentation/widgets/shift_custom_color_picker_page.dart`: 커스텀 근무 색상
    선택 전체 화면. 상단 최종 색상 미리보기와 스크롤 가능한 기준 HEX→휠→RGB→농도→최근 색상을 제공한다.
    입력 컨트롤은 기준색, 고정 미리보기는 최종색이며 농도 0%에서도 기준색을 잃지 않는다.
    휠 원 내부는 즉시 제스처를 소유하고, 농도 트랙은 탭/가로 드래그·접근성 조절을 지원한다.
    작은 화면·큰 글자는 독립된 둥근 패널 안에서 스크롤하며 키보드가 열려도 미리보기를 유지한다. 낮은 본문은 미리보기를 작게 표시한다. 저장 중 입력/뒤로가기/중복 완료를 막는다.
    완료 시 유효한 6자리 HEX를 검사하고 `ShiftColorSelection`으로 기준색/농도/최종색을 반환한다.
    뒤로가기는 결과/최근 기록을 저장하지 않는다. 최근 색상의 v2 메타데이터와 v1 호환 규칙은 상단 농도 통합 절을 따른다.
  - `test/features/calendar/presentation/widgets/shift_type_form_modal_test.dart`: 작은 미리보기/하단 저장,
    이름→코드 포커스, 3자 대문자·조합 입력·중복 시 플랫폼 입력 연결, 대비색과 공용 색상/시간 페이지 왕복,
    기준색/농도 복원과 요청 생략, 시간 지정 해제의 명시적 null·재활성 복원·시간 쌍 오류,
    다음 날/분 단위 간격/동일 시간 0시간, 필수 입력 인접 오류와 포커스·취소 폐기를 검증한다.
  - `test/features/calendar/presentation/providers/shift_template_settings_provider_test.dart`:
    근무 타입 수정 요청이 진행되는 동안 설정 상태를 공용 로딩으로 전환하지 않는지, 서버 PUT 응답
    모델을 설정 목록에 그대로 반영하는지, 같은 응답을 기존 `shiftTypesProvider` GET 캐시 위에
    합성해 근무 입력용 표시 목록을 갱신하는지 검증한다. 가짜 템플릿/근무 타입 서비스를 주입해
    실제 네트워크 없이 Provider 상태 전이를 재현한다.
  - `test/features/calendar/presentation/widgets/shift_color_picker_page_test.dart`: 색상 선택 화면의
    뒤로가기/완료 헤더와 공통 폼 크기, surface 카드 안의 선택 원→구분선→색상명/HEX
    좌우 좌표·정보 세로 순서와 편집 아이콘 미노출, 프리셋→선택한 색상 조절 순서와 프리셋
    개수 문구 미노출, 모든 프리셋의
    색상명 슬롯 높이·스크롤 오프셋·각 섹션 Y 좌표 불변,
    고정 흰색 혼합의 0·50·100% 계산, 저장된 기준 색상·농도 초기 복원,
    커스텀 왕복/취소/재진입의 기준색·농도 보존, 적용 시 최종 색상·기준 색상·농도 반환과
    뒤로가기 폐기, 전체 화면 커스텀 색상 적용을 검증한다.
  - `test/features/calendar/presentation/widgets/shift_custom_color_picker_page_test.dart`: 커스텀 색상
    화면의 공통 치수와 세로 스크롤, 같은 카드 안의 휠 위·RGB 아래 배치,
    축소 없는 슬라이더, HEX·RGB·색상 휠·최근 색상 간 동기화, 완료 색상
    반환과 뒤로가기 폐기, 기준색과 최종색의 분리/0·50·100% 농도/트랙 탭·드래그, 로컬 최근 색상의 메타데이터·v1 복구·빈 상태·최신순·중복 제거·6개 상한을 검증한다.
  - `lib/features/auth/presentation/pages/login_page.dart`: 비인증 사용자의 로그인 화면.
    `AuthNotifier`의 카카오·네이버·Google·Apple 로그인 콜백과 공용 로딩 표시를 제공한다.
    Apple 버튼은 서버와 Apple Developer 설정이 준비된 빌드에서만
    `APPLE_LOGIN_ENABLED=true`로 노출하며, 기본값은 false다.
    Google 버튼은 별도 기능 플래그 없이 항상 노출한다. 네 provider는
    `assets/icons/kakao.png`, `naver.png`, `google.png`, `apple.png`의 원형 아이콘을 64px로
    표시하고, 각 아이콘과 접근성 터치 영역을 동일한 64x64로 구성한다. 버튼 중심 간 거리는
    72dp(64dp 터치 영역 + 8dp 간격)이다. `Wrap`이 390px에서 카카오→네이버→Google→Apple
    순서의 한 행을 만들고, 좁은 화면에서는 같은 순서로 자동 줄바꿈한다. 소셜 버튼 영역은
    가용 가로 너비를 채우고 `WrapAlignment.center`로 그룹을 화면 좌우 중앙에 배치하며,
    수평 위치 보정을 위한 px 기반 이동은 사용하지 않는다. 공용 로그인 요청 중에는
    아이콘을 유지한 채 모든 버튼을 비활성화·반투명 처리하고 아래 로딩 표시를 노출한다. 헤더부터
    약관까지를 하나의 중앙 콘텐츠 그룹으로 배치하고 헤더 설명과 소셜 버튼 사이 간격은 24dp로
    고정한다. flex `Spacer`로 화면 상·하를 분리하지 않으며, 콘텐츠가 화면 높이를 넘으면
    `SingleChildScrollView`로 전체 로그인 요소에 접근한다. Google·Apple 사용자 취소는 실패
    alert로 처리하지 않는다.
  - `assets/icons/kakao.png`, `assets/icons/naver.png`, `assets/icons/google.png`,
    `assets/icons/apple.png`: 로그인 화면의 원형 아이콘 이미지. 네 파일은 모두 176x176 PNG이며
    이미지 자체 의미는 중복 읽지 않도록 제외하고 버튼 단위의 `카카오 로그인`, `네이버 로그인`,
    `Google 로그인`, `Apple 로그인` 접근성 레이블을 제공한다.
  - `test/features/auth/presentation/pages/login_page_test.dart`: Google 상시 노출, Apple 기능 플래그,
    네 아이콘의 64x64 터치/시각 크기, 8dp 간격, 390px 한 줄과 좁은 화면 줄바꿈, 순서,
    176x176 원본 규격, 접근성 레이블, 공용 로딩 비활성화, 헤더-버튼 24dp 세로 간격과 작은 높이의
    스크롤/overflow 방지를 검증한다.
  - `lib/features/auth/data/services/naver_login_service.dart`: `naver_login_flutter`이 연결한
    iOS/Android 네이버 네이티브 SDK를 호출하고 Access Token만 Repository에 반환한다.
    iOS는 네이버 앱 설치 시 앱 인증을 우선하며 미설치 때만 SDK 인앱 브라우저로 fallback한다.
    Android 로그인 결과에 토큰이 직접 포함되지 않는 경우 SDK의 현재 Access Token을 추가로
    조회한다. `NaverLoginSdk` 경계를 통해 플랫폼 채널 없이 서비스 결과를 단위 테스트할 수 있다.
  - `test/features/auth/data/services/naver_login_service_test.dart`: 로그인 결과 토큰 반환,
    Android 토큰 추가 조회, 사용자 취소·네이티브 취소 오류 변환과 SDK 로그아웃 위임을 검증한다.
  - `lib/features/auth/data/services/google_login_service.dart`: `GoogleSignIn.instance` 초기화를 한 번만
    수행하고 사용자 탭에서 `authenticate()`를 호출해 서버 audience용 ID Token만 반환한다.
    `GoogleSignInSdk` 경계로 client ID, 토큰 누락, 사용자 취소, 설정 오류와 로그아웃을 플랫폼 채널
    없이 테스트할 수 있다. Android는 `serverClientId`, iOS는 `clientId`와 `serverClientId`를 전달한다.
  - `test/features/auth/data/services/google_login_service_test.dart`: SDK 초기화 1회, 플랫폼별 client ID,
    ID Token 반환·누락, 취소·설정 오류의 사용자용 예외 변환과 로그아웃을 검증한다.
  - `lib/features/auth/data/models/apple_auth_models.dart`: 서버 challenge와 Apple SDK 결과를
    플랫폼 독립적인 요청 모델로 정규화한다. 서버에는 authorization code, 선택적인 identity token,
    state/nonce와 최초 로그인 이름만 전송하며 클라이언트 이메일은 보내지 않는다.
  - `lib/features/auth/data/services/apple_login_service.dart`: iOS 네이티브 인증과 Android 웹 인증을
    `AppleSignInSdk` 경계로 호출한다. 서버가 발급한 nonce/state를 SDK에 전달하고 반환 state를
    로컬에서도 대조한다. Android Service ID와 HTTPS callback은 challenge 응답을 사용하며,
    Chrome Custom Tab이 앱으로 돌아오지 않으면 2분 뒤 재시도 가능한 오류로 종료한다.
  - `test/features/auth/data/services/apple_login_service_test.dart`: iOS/Android 옵션, nonce/state,
    state 불일치, 사용자 취소와 지원 불가 처리를 실제 플랫폼 채널 없이 검증한다.
  - `lib/features/auth/presentation/pages/settings_page.dart`: 설정 화면. `../design/stitch_shift_schedule_planner (3)/code.html`
    시안의 중앙 `설정` 헤더, 프로필 카드, 근무 관리/지원 카드 섹션,
    별도 로그아웃·회원 탈퇴 버튼을 Cupertino 위젯으로 구현한다. 미지원 메뉴와 빈 섹션은 표시하지 않는다(ADR-0073). 설정 화면 내부에는
    하단 내비게이션을 두지 않고, 메인 캘린더에서 push된 페이지로 뒤로가기를 제공한다.
    상단 `설정` 헤더와 뒤로가기는 `CupertinoPageScaffold.navigationBar`에 두어 메인
    캘린더의 `CupertinoNavigationBar`와 route 전환 시 같은 헤더 transition을 타게 한다.
    프로필/설정 섹션/로그아웃 버튼만 본문 `ListView`에서 스크롤한다.
    전체 축소 대신 본문 16/설명 14와 최소 높이 56의 행을 사용한다. 큰 글자는 행 안에서 줄바꿈한다. 섹션 카드는
    행 배경/구분선을 `ClipRRect`로 먼저 클리핑하고, `foregroundDecoration`이 primary
    tint 1px outline을 마지막에 그려 같은 크기의 내부 surface가 border를 덮지 않게 한다.
    실제 표시 항목은 프로필 편집, `ShiftTemplateSettingsPage`로 이동하는 근무 패턴 설정,
    화면(다크 모드 설정, ADR-0145), 문의 게시판, 고객지원(외부 웹), 개인정보처리방침, 버전 정보, 로그아웃, 회원 탈퇴이다. 회원 탈퇴는 로그아웃 아래의 별도 destructive 액션으로 노출하고,
    일정·근무표·친구·그룹 정보 삭제와 복구 불가를 최종 확인한 뒤만 요청한다.
    요청 중에는 로그아웃과 탈퇴 버튼을 모두 비활성화해 중복 요청을 막는다.
    프로필 편집은 상단 2026-11-10 절의 실제 편집 route를 사용한다. 과거 미지원 메뉴 중 다크 모드는 ADR-0145로 실제 화면 모드를 제공하며, 기본 알림 설정, 언어 및 지역, 글꼴 크기, 비밀번호 변경,
    로그인 생체 인증, 공지사항과 미지원 고객 센터는 UI에서 제거했다. 후속으로 실제 `/support` 페이지를 여는 고객지원 행과 앱 내 문의 게시판 행을 추가했다. 버전 정보는
    `AppConstants.app_version`을 표시한다.

### 아키텍처 개요

```
Page (UI)
  ↓
Provider/Notifier (State Management)
  ↓
Repository (Domain Interface)
  ↓
Service/DataSource (Data Layer)
  ↓
Dio (HTTP Client)
  ↓
API Server
```

캘린더 조회/표시의 구체 흐름은 다음과 같다.

```
CalendarPage / FriendCalendarPage
  → CalendarRangeNotifier(loader)
  → CalendarService / FriendService
  → Dio → API
  → CalendarRangeState
  → CalendarDayPresentation
  → CalendarViewport → CalendarMonthView
```

- 캘린더 UI state인 focused/selected 날짜, 선호 형식, 메인 근무 입력 draft는 페이지가 소유한다.
- 서버에서 조회한 근무·일정 domain state, 월별 로딩/완료/오류 상태는
  `CalendarRangeNotifier`가 소유한다.
- 실제 그룹 캘린더는 여러 소유자의 `owner_user_id`와 `calendar_access`를 보존하는
  `GroupCalendarRangeNotifier`를 사용한다. 그룹 timezone 변환과 월별 캐시는 그룹 전용 상태가
  담당하고, `CalendarDayPresentation`·공용 viewport·날짜 셀만 메인/친구 화면과 공유한다.
- `GROUP_API_ENABLED=false`인 기본 빌드는 서버 Stage 인수 전 rollback 경로로 결정적 더미
  `GroupCalendarPreviewPage`를 유지한다.

**에러 처리 흐름**:

```
DioException → handleApiError() → ApiException → UI (CupertinoAlertDialog)
```

### Dio 인증 로그포인트

- [ApiClient의 오류 인터셉터](../lib/core/network/api_client.dart#L56)에서 HTTP 401은 `DioExceptionType.badResponse`로 전달되며 Dio 5.9.0의 이 응답은 `error.error`가 `null`이다. VS Code 로그포인트에서 OS 오류 코드는 내부 오류의 런타임 타입이 `SocketException`일 때만 읽는다. 로그 메시지에는 HTTP 상태, Dio 오류 유형, OS 코드, 요청 경로와 호스트를 사용한다.

```text
SM monitor error status={error.response?.statusCode} type={error.type.name} osCode={error.error?.runtimeType.toString() == 'SocketException' ? (error.error as dynamic).osError?.errorCode : null} path={error.requestOptions.path} host={error.requestOptions.uri.host}
```

- 시작 시 `GET /auth/profile`의 401 뒤에 `POST /auth/refresh`가 401이면 갱신이 거절된 것이다. 현재 서버의 갱신 경로는 JWT 검증과 저장된 세션 검사를 거치며 두 검사에서 거절된 응답에 동일한 401을 사용한다. 이 상태만으로 만료나 폐기 여부를 확정할 수 없다. [Stage 디버그 세션 확인 결과](WORKLOG.md#2026-12-15-dio-인증-로그포인트-오류-진단)

### 푸시 알림·기기 동기화 흐름

```text
AuthWrapper 인증 상태
  → PushCoordinator
     ├─ 로그인/앱 시작: 기존 권한 흐름(계정 설정 활성 빌드는 ON일 때만 최초 요청) → APNs(iOS) → FCM token → PUT /devices/current
     ├─ onTokenRefresh: 강제 기기 동기화
     ├─ foreground 복귀: 권한 변경 즉시 sync, 변경 없는 동기화는 5분 debounce
     ├─ onMessage: notification_id 중복 제거 → 미읽음 갱신 → 로컬 계정 설정 OFF가 아니면 local banner
     └─ getInitialMessage/onMessageOpenedApp/local tap
          → pending destination
          → 인증·프로필 완료
          → NotificationPage
```

- 푸시 lifecycle은 인증 성공과 분리된 best-effort 동작이며 실패해도 로그인을 실패시키지 않습니다.
- 설치 UUID는 `InstallationIdService`가 secure storage에 만들고 logout 후에도 유지합니다.
- logout 요청에는 installation ID를 선택 필드로 보내 서버의 사용자-기기 귀속을 해제하며 local pending route와 중복 ID 상태는 지웁니다.
- foreground는 Firebase 자동 표시를 끄고 `shiftmate_high` local notification을 사용합니다. background/종료 상태 표시는 OS가 처리합니다.
- schema v1과 `destination=NOTIFICATIONS`만 수용하고 모든 알림 탭 이벤트는 세부 화면 대신 MainTabPage의 알림 탭(`NotificationPage`)으로 이동합니다.
- Debug는 Stage Firebase/API, Profile/Release는 Production Firebase/API를 사용합니다. 설정 값은 `--dart-define`으로 주입하며 없으면 push만 비활성화합니다.
- 전체 푸시 스위치는 ADR-0131/0132 및 `PUSH_PREFERENCES_UI_ENABLED`(현재 기본 true) 적용 시 인증 계정 서버 선호 GET/PUT를 별도 수행합니다. 기기 동기화와 계정 선호 저장은 독립입니다. 파일 역할·환경 변수·실기기 인수는 `_docs/PUSH_NOTIFICATION_GUIDE.md`, 기존 lifecycle 결정 근거는 ADR-0018을 정본으로 사용합니다.

### API 기본 URL 정책

- `ApiConstants.base_url`은 `kDebugMode`를 기준으로 빌드 모드별 주소를 선택한다.
- 디버그 빌드(개발/Stage): `https://stage-api.shiftmate.co.kr/api/v1`
- 릴리스 빌드(운영/Center): `https://api.shiftmate.co.kr/api/v1`
- `ApiClient.createDio()`가 선택된 값을 Dio `BaseOptions.baseUrl`에 적용하고,
  각 서비스는 `ApiConstants`의 상대 엔드포인트를 결합해 요청한다.
- 그룹 Stage 인수 시 테스트한 origin·서버 이미지·migration 적용 시각을 작업 로그에 기록한다.
- 기기 등록은 인증 `PUT /devices/current`를 사용하며 raw FCM token은 응답/로그에 노출하지 않는다.

### 카카오 인증 및 프로필 저장 흐름

```
LoginPage
  → Kakao Flutter SDK (카카오톡/카카오 계정 로그인)
  → Kakao Access Token
  → POST /api/v1/auth/kakao/token
  → 신규 사용자: ProfileSetupPage
  → POST /api/v1/auth/profile/complete
  → CalendarPage
```

- 현재 앱은 카카오 Flutter 네이티브 SDK가 인증과 Access Token 발급을 담당한다.
  Stage API 주소를 카카오 웹 Redirect URI로 사용하지 않는다.
- 네이티브 앱 콜백은 Android `AndroidManifest.xml`과 iOS `Info.plist`에서
  `kakao${KAKAO_NATIVE_APP_KEY}://oauth` 스킴으로 연결한다.
- 카카오 SDK는 `main.dart`에서 Native App Key로 초기화한다. 카카오 개발자 콘솔의 네이티브
  플랫폼 설정은 Android 패키지명 `com.hspark.shiftmate`와 빌드 서명 키 해시,
  iOS Bundle ID `com.hspark.shiftmate`를 사용한다. 카카오 로그인을 활성화하고
  닉네임·프로필 이미지·이메일 동의항목을 설정한다.
- Native App Key는 Debug(Stage)와 Profile/Release(Production)를 분리하되, 각 환경 안에서는
  Dart SDK 초기화 값과 네이티브 callback URL Scheme에 같은 키를 주입한다.
  `.env`에는 Stage용 `KAKAO_NATIVE_APP_KEY_STAGE`와 Production용
  `KAKAO_NATIVE_APP_KEY`를 두고 `--dart-define-from-file=.env`로 전달한다.
  `AppConstants`는 `kDebugMode`가 true일 때 Stage 키, 그 외 Profile/Release에서는 Production
  키를 선택한다. 네이티브 callback은 Android의 gitignored `android/secrets.properties`에
  같은 두 이름을 두고 Gradle build type별 Manifest placeholder로 선택하며, iOS의 gitignored
  `ios/Flutter/Secrets.xcconfig`에 같은 두 이름을 두고 Debug xcconfig만 Stage 키를 공용
  `KAKAO_NATIVE_APP_KEY` build setting으로 매핑한다. Profile/Release xcconfig는 Production
  `KAKAO_NATIVE_APP_KEY`를 그대로 사용한다. Dart define은 Gradle/Xcode build setting을
  자동으로 채우지 않으며 네이티브 secret 파일도 `String.fromEnvironment`를 채우지 않는다.
- `main.dart`는 현재 빌드가 선택한 Dart define 키가 비어 있으면 `StateError`로 시작을
  중단하고 누락된 환경변수 이름을 표시한다. 카카오 버튼이 항상 노출되는 현재 앱에서 빈 키로
  SDK를 초기화하지 않는다.
- `test/core/constants/app_constants_test.dart`는 Debug 테스트 빌드에 Stage sentinel을 Dart
  define으로 주입해 `AppConstants`가 Stage 키와 환경변수 이름을 선택하는지 검증한다.
- `AuthRepositoryImpl.loginWithKakao()`는 SDK 토큰을
  `AuthRemoteDataSource.loginWithKakaoToken()`에 전달하며, 서버 토큰 교환 요청 본문은
  `{"access_token": "<Kakao Access Token>"}`이다.
- 카카오 token endpoint의 Dio 실패는 공용 `handleApiError()`로 변환해 서버의 구조화된
  `error.code`, `error.message`, `request_id`를 `ApiException`에 보존한다. 토큰 발급 앱 불일치처럼
  인증이 거부된 이유를 일반 문자열 예외로 소실하지 않는다.
- 서버는 Redirect URI 없이 `POST /api/v1/auth/kakao/token`만 운영 계약으로 제공해야 하며,
  전달받은 토큰의 `/v1/user/access_token_info.app_id`를 서버의 기대 Kakao App ID와 비교한 뒤
  사용자 정보를 조회해야 한다. 상세 구현·환경변수·레거시 제거·테스트 계약은
  `_docs/KAKAO_LOGIN_SERVER_REQUEST.md`를 따른다.
- Express 서버의 일반 프로필 수정 계약은 `POST /api/v1/auth/profile`이고 가입 완료 계약은
  `POST /api/v1/auth/profile/complete`로 분리한다. 가입 화면의 필수 입력은 이름·휴대폰이며
  직종·재직 중인 회사/기관 및 부서·프로필 이미지는 선택이다. 직종은 특정 업종 enum을 고르는
  방식이 아니라 최대 20자의 자유 문자열을 직접 입력한다. 서버는 기존
  `NURSE/DOCTOR/EMT/OTHER` check와 enum validation을 제거한 뒤 Flutter보다 먼저 배포해야 한다.
  타임존 행은 노출하지 않고 `flutter_timezone`으로 조회한 기기 IANA timezone을 시스템 필드로
  전송한다. 조회 실패 시 서버 사용자 값 또는 앱 기본값을 쓴다.
- 가입 화면의 아바타를 누르면 `image_picker`로 사진 한 장을 선택한다. 앱은 최대 1024x1024,
  품질 85로 요청하고 5MB 초과 결과는 전송하지 않는다. 이미지를 선택하지 않으면 기존 JSON,
  선택하면 텍스트 필드와 `profile_image` 파일을 포함한 multipart 요청을 같은 완료 endpoint로 보낸다.
  서버 object storage 계약과 선배포 조건은 `_docs/PROFILE_ONBOARDING_SERVER_REQUIREMENTS.md`를 따른다.
- 서버 응답의 `requires_profile_setup`만 가입 화면 분기의 정본으로 사용한다. OAuth의
  `is_new_user`는 계정 생성 여부를 위한 서버 호환 필드이며 Flutter 화면 상태에 보관하거나
  분기 조건으로 사용하지 않는다. 따라서 앱 종료·재실행 뒤에도 서버의 영속 완료 상태로
  입력 화면을 재개한다.
- `../design/signup input personal data/code.html`은 프로필 설정의 UI/UX 검토용 HTML 시안이다.
  기본 정보는 `필수` 배지와 필수 표시를 사용하고, 근무 정보는 `선택` 배지 및
  `지금 입력하지 않아도 괜찮아요` 안내를 항상 노출한다. 선택 근무 정보가 비어 있어도
  하단의 단일 `저장하고 시작하기` 동작을 막지 않는다. 화면 배경 탭과 목록 드래그는 현재 입력
  포커스를 해제한다. 휴대폰은 숫자만 받아 입력 중 한국 형식(`010-1234-5678`, 10자리 번호는
  `01X-XXX-XXXX`)으로 하이픈을 표시하지만 API에는 숫자만 보낸다. 기본·근무 정보 카드는 내부
  행을 16px로 클립한 뒤 테두리를 foreground에 그려 하단 모서리와 outline이 잘리지 않게 한다.
  Flutter 화면과 클라이언트 계약은 구현됐고,
  서버의 DB/API/응답 변경과 선배포 조건은 `_docs/PROFILE_ONBOARDING_SERVER_REQUIREMENTS.md`를
  정본으로 따른다.
- 파일 역할/의존성/사용 예:
  - `lib/features/auth/data/datasources/auth_remote_datasource.dart`: 카카오 SDK 로그인,
    서버 토큰 교환, 프로필 조회·수정과 로그아웃 HTTP 요청을 담당한다.
    신규 사용자 프로필 완료 시 `completeProfile()`이 전용 POST 요청을 보낸다.
  - `lib/features/auth/presentation/pages/profile_setup_page.dart`: 필수 기본 정보와 선택 근무 정보를
    분리하고, 배경 탭 키보드 해제, 직종 자유 입력, 휴대폰 실시간 하이픈 표시, 카드 반경 보존,
    프로필 이미지 선택·미리보기와 기기 timezone 자동 조회 후 가입 완료 API를 호출한다.
  - `lib/features/auth/domain/entities/profile_image_upload.dart`: 선택 이미지의 byte, 파일명, MIME type을
    data 계층까지 전달한다. datasource가 multipart의 `profile_image` part로 변환한다.
  - `test/features/auth/data/datasources/auth_remote_datasource_test.dart`:
    실제 네트워크 대신 Dio 인터셉터로 요청을 가로챈다. 카카오·네이버 SDK Access Token과 Google
    ID Token이 각 `/auth/kakao/token`, `/auth/naver/token`, `/auth/google/token` 요청의 정확한 필드로 전달되는지,
    Google 응답의 `google_id`와 millisecond `expires_at`, 프로필 수정·가입 완료의 POST
    메서드·경로·선택값 생략·응답 파싱을 검증한다. 카카오 App ID 불일치 응답과 프로필 구조화
    오류의 코드·메시지·request ID 보존도 검증한다.
  - `test/features/auth/presentation/pages/profile_setup_page_test.dart`: 390x844 화면에서 필수·선택
    위계, 단일 CTA, 입력 밖 포커스 해제, 휴대폰 formatter·검증·숫자 전송, 직종 자유 입력,
    업종 중립 문구, 카드 클립·foreground outline과 선택값 생략/전달을 검증한다.
  - `build.yaml`: Freezed/json_serializable 입력을 실제 annotation 파일로 제한해 Dart SDK와
    analyzer 언어 버전 차이로 사용하지 않는 builder가 전체 소스를 분석하는 실패를 피한다.
    entity나 `@freezed` 모델을 새 위치에 추가하면 include 목록도 함께 갱신한다.
  - `_docs/PROFILE_ONBOARDING_SERVER_REQUIREMENTS.md`: 가입 완료 DB migration, Express 흐름,
    API·오류·개인정보·OpenAPI·테스트·서버 선배포 순서를 정의하는 서버 전달 정본이다.
  - `test/features/auth/data/repositories/auth_repository_impl_test.dart`:
    카카오 SDK Access Token이 server token datasource로 전달되고 서버 성공 후 ShiftMate JWT가
    저장되는지 검증한다. Apple challenge/code, Google ID Token, 회원 탈퇴 세션 정리 회귀도 함께
    고정한다.
  - `_docs/KAKAO_LOGIN_SERVER_REQUEST.md`: 현재 Flutter SDK 토큰 로그인과 키 주입 완료 범위,
    Express의 Kakao App ID 검증, SDK 전용 endpoint, Admin Key 탈퇴 worker, 배포·테스트·롤백
    인수 조건을 서버 담당자에게 전달하는 정본이다.

### 네이버 네이티브 인증 흐름

```
LoginPage
  → Naver iOS/Android Native SDK
  → 네이버 앱 우선 인증(미설치 시 SDK 브라우저 fallback)
  → Naver Access Token
  → POST /api/v1/auth/naver/token
  → 신규 사용자: ProfileSetupPage
  → POST /api/v1/auth/profile
  → CalendarPage
```

- 앱 내부 `InAppWebView`에서 네이버 ID/비밀번호를 직접 입력받거나 OAuth fragment를 파싱하지
  않는다. `naver_login_flutter` 3.0.4가 공식 iOS/Android SDK를 연결하며, iOS 로그인 동작은
  `appPreferredWithInAppBrowserFallback`이다.
- `AuthRepositoryImpl.loginWithNaver()`는 SDK Access Token을
  `AuthRemoteDataSource.loginWithNaverToken()`에 전달한다. 서버 요청 본문은
  `{"access_token": "<Naver Access Token>"}`이며 앱 JWT 저장 방식은 카카오와 같다.
- iOS Bundle ID는 `com.hspark.shiftmate`, 네이버 전용 URL Scheme과 `NidUrlScheme`은
  모두 `com.hspark.shiftmate`로 일치시킨다. 네이버 개발자 센터의 iOS `URL Scheme`에도
  `com.hspark.shiftmate`만 등록하며 `://naver/callback` 경로를 붙이지 않는다.
- Android 네이버 개발자 센터에는 패키지명 `com.hspark.shiftmate`를 등록한다.
  기존 WebView callback intent-filter는 사용하지 않으며, 공식 SDK가 인증 결과를 처리한다.
- 네이티브 SDK 키는 소스에 직접 넣지 않는다.
  - Android 로컬: gitignored `android/secrets.properties`에
    `NAVER_CLIENT_ID`, `NAVER_CLIENT_SECRET`을 설정한다.
  - iOS 로컬: gitignored `ios/Flutter/Secrets.xcconfig`에
    `NAVER_CLIENT_ID`, `NAVER_CLIENT_SECRET`을 설정한다.
  - CI/CD: 같은 이름의 Gradle project property/Xcode build setting을 주입한다.
- Android에서는 Manifest에서 읽은 네이버 Client ID·Secret·Name을 검증한 뒤 SDK를 초기화한다. 설정 누락 또는 초기화 예외가 발생하면 로그인 요청에서 `NAVER_CONFIGURATION_ERROR`를 즉시 돌려주고 Dart는 설정 오류 안내를 표시한다. 플러그인은 키 값과 SDK 디버그 로그를 출력하지 않는다. Android 키 변경 후에는 APK를 다시 빌드한다.
- 로그아웃은 서버 refresh token 폐기 시도 후 카카오·네이버·Google SDK 로컬 세션을 각각 정리하고,
  소셜 SDK 오류 여부와 관계없이 앱 JWT를 삭제한다.

### 회원 탈퇴 흐름

```text
SettingsPage 최종 확인
  → Google 현재 계정 disconnect / Naver 현재 SDK token disconnect
  → DELETE /api/v1/auth/account { confirmation: true }
  → 202: 로컬 JWT·소셜 로컬 세션·계정 Provider 캐시 정리
  → 로그인 화면으로 navigation stack 초기화
```

- 탈퇴는 서버의 비동기 삭제 작업을 시작하는 `202 Accepted`를 성공 기준으로 삼고
  삭제 완료 상태를 폴링하지 않는다.
- 요청은 boolean `confirmation: true`만 전송한다. 탈퇴 API의 `401`은 refresh token으로
  자동 재시도하지 않고 로컬 인증을 정리한다. `ACCOUNT_DELETION_IN_PROGRESS`도 이미
  접수된 상태로 보고 동일하게 로그인 화면으로 이동한다.
- `REAUTHENTICATION_REQUIRED`는 현재 JWT와 설정 화면을 유지하고 전용 안내를 표시한다.
  `다시 로그인` 선택 시 로컬 세션을 종료하고 로그인 화면으로 이동하며, 전체
  로그인 후 사용자가 탈퇴를 다시 확인해야 한다. access token refresh는 재인증이 아니다.
- Google은 현재 사용자의 `google_id`가 있을 때 연결을 해제한다. iOS의 선행 복원·갱신/동일 계정 확인 및 400 재로그인 분기는 ADR-0080과 위 2026-11-13 항목을 따른다.
  Naver는 SDK의 현재 access token이 있을 때만 `logOutAndDeleteToken()`으로 앱 연결을
  해제한다. Apple·Kakao provider revoke는 서버 비동기 삭제 작업이 담당한다.
- `ApiException.request_id`는 서버 오류 추적 ID를 보존한다. 미접수 오류는 request ID를
  로그에 남기고 로컬 로그인 상태를 유지하며, 서버 메시지를 alert로 표시한다.
- 파일 역할/의존성/사용 예:
  - `AuthRemoteDataSource.deleteAccount()`: refresh 자동 재시도를 비활성화한 DELETE 요청과
    `202` 성공 계약을 구현한다.
  - `AuthRepositoryImpl.deleteAccount()`: Google/Naver 사전 연결 해제, 서버 접수,
    로컬 credential 정리 순서를 소유한다.
  - `AuthNotifier.deleteAccount()`: API 오류 코드를 UI 결과로 변환하고 성공·이미 처리 중·
    미인증 시 계정 단위 Provider 캐시를 무효화한다.
  - `test/features/auth/presentation/pages/settings_page_test.dart`: 버튼 동시 노출, 복구 불가 확인,
    성공 후 로그인 이동과 재인증 안내를 검증한다.

### Google ID Token 인증 흐름

```text
LoginPage
  → GoogleLoginService → google_sign_in authenticate()
  → Google ID Token
  → POST /api/v1/auth/google/token { id_token }
  → 서버 verifyIdToken() 및 사용자 정책 적용
  → ShiftMate Access/Refresh Token
  → 신규 사용자: ProfileSetupPage
  → 기존 사용자: CalendarPage
```

- `google_sign_in` 7.2.0을 고정하며 Google API scope나 authorization code를 요청하지 않는다.
- `AuthRepositoryImpl.loginWithGoogle()`은 SDK ID Token을 서버에 전달하고 서버 성공 후에만 기존
  `TokenService`에 ShiftMate JWT를 저장한다. 서버 교환 실패 시 Google 로컬 세션을 정리한다.
- `AuthRemoteDataSource.loginWithGoogleIdToken()`은 public endpoint인 `/auth/google/token`에
  `{"id_token":"..."}`만 전송한다. 응답 `expires_at` 정수는 Unix epoch milliseconds로 파싱한다.
- Google 취소는 `GoogleLoginCanceledException`으로 분리해 `AuthNotifier`와 로그인 화면이 오류
  dialog를 표시하지 않는다. 다른 SDK/설정 오류와 서버 오류는 사용자용 메시지로 표시한다.
- `User.google_id`는 서버 전환 전후 응답을 함께 처리할 수 있는 nullable 필드다.
- 빌드 설정:
  - Android/iOS 공통 Dart define: `GOOGLE_SERVER_CLIENT_ID` (Web application OAuth client ID)
  - iOS Dart define: `GOOGLE_IOS_CLIENT_ID`
  - iOS xcconfig build setting: `GOOGLE_REVERSED_CLIENT_ID`; `Info.plist` URL scheme이 이를 참조한다.
  - Android는 `google-services.json` 없이 `serverClientId`를 전달한다. Google Cloud에 package
    `com.hspark.shiftmate`와 Debug/Stage/Release별 SHA-1·SHA-256을 등록한다.
- 파일 역할/의존성/사용 예:
  - `lib/core/constants/app_constants.dart`: 두 Google Dart define을 compile-time 상수로 제공한다.
  - `lib/features/auth/data/repositories/auth_repository_impl.dart`: Google SDK → 서버 → JWT 저장 순서와
    서버 실패/앱 로그아웃의 Google 세션 정리를 소유한다.
  - `_docs/GOOGLE_SIGN_IN_SERVER_GUIDE.md`: 실제 Express route/controller/service/model/migration과
    OpenAPI 구조에 맞춘 검증, 이메일 충돌, 오류, 환경변수, Stage/Center 배포·롤백 요구문서다.
  - Google 서버 구현의 핵심 정책은 검증된 `sub`만 로그인 키로 사용하고 같은 이메일의 기존 계정에
    자동 연결하지 않는 것이다.

### Apple 인증 흐름

```text
LoginPage
  → POST /api/v1/auth/apple/challenge { platform }
  → AppleLoginService
     ├─ iOS: AuthenticationServices 네이티브 인증
     └─ Android: Service ID + HTTPS callback 웹 인증
  → POST /api/v1/auth/apple
     { platform, authorization_code, identity_token?, state, nonce, name? }
  → 서버 Apple code/token/claim 검증
  → ShiftMate Access/Refresh Token
  → 신규 사용자: ProfileSetupPage
  → 기존 사용자: CalendarPage
```

- Flutter 3.38.5/Dart 3.10.4와 호환되는 `sign_in_with_apple` 7.0.1을 고정한다.
- `AuthRepositoryImpl.loginWithApple()`은 challenge → SDK → 서버 검증 순서를 소유하고 서버 성공
  이후에만 기존 `TokenService`로 앱 JWT를 저장한다.
- `AuthRemoteDataSource`는 public endpoint인 `/auth/apple/challenge`, `/auth/apple`만 호출한다.
  Android의 `/auth/apple/callback`은 Apple 서버와 plugin callback activity 사이의 경로이므로
  Flutter가 직접 호출하지 않는다.
- challenge 응답이 플랫폼별 `client_id`와 `redirect_uri`를 제공한다. 앱에 Apple Service ID나
  callback을 하드코딩하지 않는다.
- `AuthResponse`는 `data.requires_profile_setup`을 파싱해 인증 상태와 화면 분기에 전달한다.
  서버 메시지나 `is_new_user`는 가입 완료 여부를 추론하는 fallback으로 사용하지 않는다.
- iOS `Runner.entitlements`와 Xcode target에 Sign in with Apple capability를 선언한다.
  실제 실행에는 Apple Developer App ID capability와 갱신된 provisioning profile이 필요하다.
- Android manifest는 plugin의 `signinwithapple://callback` activity를 등록하며 기존 MainActivity의
  `singleTop`을 유지한다.
- 서버 구현 전 또는 Stage 검증 전에는 `APPLE_LOGIN_ENABLED=false`로 버튼을 숨긴다.
- 파일 역할/의존성/사용 예:
  - `lib/core/constants/app_constants.dart`: Apple 로그인 빌드 기능 플래그를 제공한다. 서버 활성화,
    Apple Developer 설정, 실기기 검증이 모두 끝난 환경에서만 `--dart-define`으로 true를 전달한다.
  - `lib/features/auth/data/datasources/auth_remote_datasource.dart`: challenge와 로그인 완료 HTTP 계약을
    구현하고 서버 오류를 `ApiException`으로 변환한다.
  - `lib/features/auth/data/repositories/auth_repository_impl.dart`: Apple SDK 결과를 서버가 검증하기
    전에는 앱 세션을 만들지 않으며 성공 응답의 앱 JWT만 secure storage에 저장한다.
  - `_docs/APPLE_SIGN_IN_SERVER_GUIDE.md`: 현재 Express route/controller/service/model/migration 규칙에
    맞춘 Apple code 교환, JWKS 검증, 이메일 충돌, token 암호화/revoke, OpenAPI, 테스트,
    Stage/Center 배포·롤백 가이드다. 서버 구현 티켓과 완료 감사 체크리스트로 사용한다.
  - `test/features/auth/data/repositories/auth_repository_impl_test.dart`,
    `test/features/auth/presentation/providers/auth_provider_test.dart`: challenge → SDK → 서버 → 앱 JWT
    순서와 사용자 취소 시 오류 미노출을 검증한다.

현재 `schema.drawio`와 `visibility_flow.drawio`는 Apple 인증 테이블과 `users.google_id`를 포함하지
않으며, `schema.drawio`는 최종 단일 캘린더 DDL보다 오래된 구조다. 서버에서 Google migration을
구현할 때 Apple 정본화 상태도 확인하고 서버 정본 DDL·AGENTS 문서·drawio를 함께 갱신해야 한다.

### 메인 캘린더 조회/표시 흐름

```
CalendarPage
  → calendarRangeProvider
  → CalendarRangeNotifier.ensureMonthLoaded()
  → CalendarService.getCalendarRange()
  → GET /api/v1/calendar/range
  → CalendarRangeResponse(work_shifts, events)
  → CalendarRangeState 날짜별 맵
  → CalendarDayPresentation
  → CalendarViewport + 선택 날짜 일정 카드
```

- 메인 캘린더의 저장된 근무표 표시는 서버가 반환한 `WorkShiftApiModel`을 기준으로 한다.
- 근무 타입 수정 흐름은 `ShiftTypeFormModal → PUT /shift-types/:id
  → UpdateShiftTypeResponse.data → ShiftTemplateSettingsState +
  shiftTypeDisplayUpdatesProvider → CalendarPage` 순서다. 수정 요청 중 설정 화면의 공용
  `is_loading`이나 별도 로딩 다이얼로그를 사용하지 않고, 서버 응답 모델로 목록의 해당 항목만 교체한다.
- 메인 달력은 근무 코드 배지를 기본 노출하고, compact 보기에서는 기존 색상 점을 표시한다.
  화면 높이 750px 미만에서는 2주 보기로 고정하며, 750px 이상에서는 기존 월/2주/주 형식 전환을
  유지한다. 좌우 기간 이동 동작은 두 경우 모두 유지한다.
- `work_shifts` 응답의 `shift_type_code`, `shift_type_name`, `shift_type_color`,
  `start_time`, `end_time`은 저장된 근무표 표시용 스냅샷이다.
- `shiftTypesProvider`는 현재 계정의 근무 타입 설정 조회 및 근무 입력 원형 버튼 표시용이다.
  `effectiveShiftTypesProvider`는 GET 결과 위에 같은 세션의 수정 PUT 응답만 합성해 추가 GET 없이
  근무 입력 버튼을 최신화한다.
- 저장된 근무표를 처음 화면에 그릴 때는 `shiftTypesProvider`의 코드별 캐시로 색상/이름/시간을
  재해석하지 않는다. 다만 화면이 유지된 상태에서 근무 타입 수정 응답이 도착하면
  `CalendarPage`가 수정 전 코드와 일치하는 `CalendarRangeState`와 편집용 `_schedules` 항목의
  코드·이름·색상·시간만 응답값으로 교체한다.
- 이 stale 표시는 `SharedPreferences`나 보안 저장소의 영속 로컬 데이터가 원인이 아니다.
  설정 route 아래에 계속 살아 있는 `CalendarPage`의 range provider 메모리 캐시가 수정 응답을
  전달받지 못하면 발생하므로, PUT 응답을 notifier의 `upsertWorkShifts()`로 직접 반영한다.
- 메인 캘린더 근무 추가 모드는 서버 저장 전 `_schedules`에 임시 선택값을 쌓는다.
  진입 시 기존 `CalendarFormat`/확장 상태를 저장하고 월 확장 보기를 활성화하며, 입력 중에는
  확장/축소 드래그를 잠근다. 완료/취소 시 기존 달력 형식과 확장 상태를 복구한다.
  선택일의 원형 버튼에서 근무 타입을 누르면 다음 날로 자동 이동하고, 근무 설정 카드 내부 `완료` 버튼을
  눌렀을 때 변경된 항목만 `WorkShiftService.batchUpsertWorkShifts()`로 저장한다.
- 로그인/로그아웃으로 계정이 바뀌면 근무 타입, 수정 응답 표시 업데이트, 근무 템플릿 설정,
  메인·친구 캘린더 range, 친구, 알림 Provider 캐시를 무효화한다.

### 내 캘린더 월별 근무 일수

- 내 캘린더 왼쪽 위 막대그래프 아이콘을 누르면 헤더에 표시된 연월의 하단 시트가 열린다.
  아이콘의 접근성 이름은 `월별 근무 일수 보기`다. 근무 편집 중에는 숨기고 근무 삭제의 실행 취소 유예
  또는 서버 처리 중에는 비활성화한다.
- `CalendarPage → showMonthlyWorkShiftSummary() → WorkShiftService.getWorkShifts() →
  GET /api/v1/work-shifts?start_date=YYYY-MM-DD&end_date=YYYY-MM-DD` 흐름이다. 시트를 여는 시점의
  연월을 고정하고 첫날과 마지막 날을 포함해 조회한다. 다시 열거나 오류에서 다시 시도하면 새로 요청한다.
  `AccountRequestScope`가 시트의 요청 수명과 계정을 결속하며 닫기·계정 전환 시 요청을 취소한다.
- 저장된 날짜당 한 번 집계하며 `OFF`와 사용자 정의 코드, 미래에 등록된 근무도 포함한다. 같은 코드는
  시간표 버전과 관계없이 합산하고 코드순으로 표시한다. 색상이 서로 다른 같은 코드는 중립색을 사용한다.
  시트는 집계 상태와 닫기 버튼을 제공하고, 큰 글자에서는 본문을 스크롤할 수 있다.
- [monthly_work_shift_summary_sheet.dart](../lib/features/calendar/presentation/widgets/monthly_work_shift_summary_sheet.dart)는
  공용 `PickerSheetFrame`, 인증 상태, `WorkShiftService`에 의존한다. 호출 예는
  `showMonthlyWorkShiftSummary(context, month: focused_day, account_id: account_id)`다.
  [ADR-0153](DECISIONS.md#adr-0153--기존-근무표-조회로-월별-등록-일수를-집계한다)

### 개인 일정 생성/표시/삭제 흐름

```
CalendarPage
  → PersonalEventFormModal
  → CalendarService.createEvent()
  → POST /api/v1/events
  → EventApiModel
  → 선택 날짜 일정 목록에 즉시 반영
```

```
CalendarPage 개인 일정 왼쪽 스와이프
  → CalendarService.deleteEvent(event_id)
  → DELETE /api/v1/events/{event_id}
  → CalendarRangeNotifier.removeEvent(event_id)
  → 모든 날짜 캐시에서 즉시 제거
```

- 메인 캘린더 선택일 카드는 하단 탭 위 16px(`AppTheme.spacing_md`) 여백을 제외한 달력 아래 남은
  `Expanded` 하단 슬롯을 채운다(2026-11-11 사용자 피드백 반영). 근무 설정 카드도 같은 슬롯/간격을
  사용한다. 작은 화면·큰 글자의 기존 스크롤 배치는 목록 끝에서 같은 16px 여백을 유지한다. 일정이 가용 높이를
  넘을 때만 목록을 내부 스크롤한다. `일정 추가하기...`는 카드 하단의 구분선 없는 primary 인셋
  액션으로 표시하며 개인 일정 추가 모달을 띄운다.
- 선택일 카드의 공휴일명은 날짜 아래에 별도 줄을 만들지 않고 날짜 오른쪽 하단에 한 줄 accent red
  라벨로 표시한다. 공휴일명이 길면 말줄임해 오른쪽 일정 수를 유지하며, 공휴일 유무와 관계없이
  날짜·일정 수 헤더 높이는 동일하게 유지한다.
- 선택일의 근무 일정은 왼쪽 스와이프로 삭제한다. `Dismissible.onUpdate.progress`와 항목 너비로
  현재 노출 폭을 계산하고, 그 폭 자체를 가진 12px radius 삭제 배경을 오른쪽 정렬해 부분 스와이프
  중에도 노출 영역의 양쪽 모서리가 둥글게 보이게 한다. 삭제 API는 기존처럼 `confirmDismiss`에서
  호출하며 실패 시 항목을 원래 위치로 복원한다.
- 본인 개인 일정도 근무 일정과 같은 왼쪽 스와이프, chevron, 삭제 배경을 사용한다. 삭제 요청은
  body 없이 `DELETE /api/v1/events/{event_id}`로 보내고 요청 중 같은 ID의 중복 실행을 막는다.
  `200`이면 응답의 `data.event_id`를 기준으로 다일 일정을 포함한 모든 날짜 캐시에서 제거한다.
  `404 EVENT_NOT_FOUND`도 서버 활성 상태가 이미 삭제된 것이므로 요청 ID를 로컬에서 제거하고
  `이미 삭제된 일정입니다.`를 안내한다. `500`·네트워크 오류는 항목을 유지해 재시도할 수 있게 하며,
  `400 INVALID_EVENT_ID`는 오류 안내 후 현재 월 범위를 다시 조회한다. 친구·그룹 캘린더는 읽기
  전용이므로 타인 일정 삭제 액션을 제공하지 않는다.
- 입력 필수값은 `title`, `all_day`, `start_at`, `end_at`, `visibility_level`이다.
- 선택값은 `place`, `memo`이며, 빈 문자열은 요청에서 제외한다.
- `owner_user_id`, `created_by_user_id`는 서버가 인증 사용자 기준으로 채운다.
- 프론트는 로컬 `DateTime`을 UTC ISO 문자열로 변환해 요청하고, 응답의 `start_at`/`end_at`은 로컬 시간으로 파싱해 표시한다.
- 종일 일정은 `end_at`을 배타적 종료 시각으로 사용한다. 하루짜리 종일 일정은 선택일 00:00부터 다음 날 00:00까지로 저장한다.
- `event_api_model.dart`의 `addEventToCalendarDateMap()`이 메인·친구 응답을 같은 날짜별 맵으로
  변환한다. 자정인 배타적 종료일은 제외하고, 같은 일정 ID는 중복 제거한 뒤 시작 시각순으로 정렬한다.
- 공개 판단은 서버 책임이다. 내 일정을 친구가 볼 때 서버는 `friend_level_settings.owner_user_id = 내 user_id`,
  `friend_level_settings.friend_user_id = 조회자 user_id`, `can_view=true`,
  `friend_level >= events.visibility_level` 조건을 적용한다.
- API 서버 요청 문서는 기능별 가이드에 둔다.
  - 개인 일정 생성: `_docs/EVENT_API_GUIDE.md`
  - 개인 일정 삭제: `../shift_calendar_server/_docs/EVENT_DELETION_FRONTEND_API_GUIDE.md`
  - 근무 타입 기준 색상·농도 영속화 계획:
    `_docs/SHIFT_TYPE_COLOR_METADATA_API_GUIDE.md`
- 파일 역할/의존성/사용 예:
  - `lib/features/calendar/presentation/widgets/personal_event_form_modal.dart`:
    개인 일정 입력 모달. `CalendarPage`에서 `showCupertinoModalPopup`으로 호출하고
    저장 시 `CreateEventRequest`를 반환한다. 최신 UI/입력 정책은 ADR-0047/0048과 상단 구현 절을 따른다.
    전체 화면에서 제목·일시·공개 범위·선택 장소/메모를 편집하고 키보드 위 하단 저장을 사용한다.
    인라인 공개 방식과 공용 `LevelSelector`(1~5 정수 숫자 탭/좌우 드래그, ADR-0141)를 사용한다. 나만 보기는 is_private boolean으로 전송한다.
    시작일/종료일은 공용 `DatePickerSheet`, 시작시간/종료시간은 공용 `TimePickerSheet`를 재사용한다.
    날짜가 반대편을 넘으면 기존 선후 보정을 유지한다. 시간은 `Duration` 상태와 검증을 유지한다.
    저장 중 이탈/입력은 막고 실패 시 입력을 보존한다. 그 외 손잡이/본문 최상단 아래 끌기·닫기/OS 복귀는 폐기 확인 없이 닫는다.
  - `_docs/EVENT_API_GUIDE.md`: 개인 일정 생성 API, 입력 필수/선택값,
    공개 레벨 규칙, 서버 DDL 확인 요청을 정리한 서버 구현 문서다.
  - `test/features/calendar/data/services/calendar_service_test.dart`:
    개인 일정 삭제가 body 없는 정확한 DELETE path를 사용하고 성공 응답 ID와
    `EVENT_NOT_FOUND` 구조화 오류를 보존하는지 검증한다.
  - `test/features/calendar/application/calendar_range_notifier_test.dart`:
    생성·근무 저장·삭제 mutation과 다일 개인 일정 삭제 시 모든 날짜 캐시 제거를 검증한다.
  - `test/features/calendar/presentation/pages/calendar_page_test.dart`:
    개인 일정 스와이프 삭제의 `200` 즉시 제거, `404` 제거·안내, `500` 항목 유지·재시도를
    메인 캘린더 위젯에서 검증한다.
  - `_docs/SHIFT_TYPE_COLOR_METADATA_API_GUIDE.md`: 근무 타입 색상 설정의 기준 색상과
    농도를 재진입 시 복원하기 위한 API 계약, Express 변경 지점, PostgreSQL
    expand/backfill/enforce migration, 배포·검증·롤백 순서를 정리한 구현 전 계획 문서다.
    현재 서버 저장소의 모델·route·controller·service와 migration 운영 규칙에 의존하며,
    서버·Flutter 구현 및 실제 DB 적용 전 계약 검토에 사용한다.
  - `test/features/calendar/data/models/event_api_model_test.dart`: 일정 날짜별 매핑의 자정
    배타적 종료 처리와 일정 ID 중복 제거·시작 시각 정렬을 검증한다.

### 친구 추가 검색 흐름

최신 UI 배치는 ADR-0077, 높이/제스처 정책은 ADR-0079(2026-11-13)이다. 사용자가 명확히 한 요구는 이메일/전화번호 유일성·정확 일치·계정 단일 반환이며, ADR-0076의 큰 도입/검색 결과 제목·카드·검색/요청 버튼 병렬 표시·비율 기반 높이·접이식 공유 안내를 아래 구성으로 대체한다.

```
FriendListPage → AddFriendModal
  입력 → [친구 찾기] → SearchUserNotifier → FriendService
  → GET /api/v1/users/search?query=... → 정확히 일치하는 data.user 한 명
  → 중앙 프로필 확인 → [친구 요청 보내기] → FriendRequestsNotifier
  → POST /api/v1/friend-requests → 기존 보낸 요청 목록 갱신
  → 같은 프로필/수락 대기 상태 → [완료] → 시트 닫기
입력 수정/지우기 → 이전 프로필/오류 제거 → [친구 찾기]
받은 요청 → [받은 요청 확인] → Navigator.pop(true)
  → 호출부가 기존 AppTabNavigation.selectTab(2)
  → 탭 컨테이너가 없으면 독립 NotificationPage push
```

- 크기/색상 — 라이트에서는 흰 배경과 연한 회색 입력, 다크에서는 시트 표면과 현재 모드의 입력·액션 토큰을 사용한다. 상단 반경 24dp, 최대 폭 560dp, 본문 좌우 16dp, 상하 24dp와 하단 안전영역을 적용한다. 입력 라벨 14dp, 입력 16dp·최소 높이 52dp·반경 12dp, 제목 20dp, 닫기 버튼 48×48dp, 핸들 36×5dp를 사용한다. 헤더와 본문은 같은 시트 배경에 표시한다.
- 높이/스크롤: 기본은 mainAxisSize.min Column+Flexible(fit:loose)/SingleChildScrollView의 실제 내용 높이다. 최대 상태는 개인 일정 추가와 같은 `keyboard>0 ? max_height : min(screen_height*0.88,max_height)`이며 `max_height=screen_height-viewPadding.top-keyboard_height-12`를0~화면 높이로 제한한다. 기본 높이도 이 상한 안에서 스크롤하고 최대는 tight Flexible로 남은 본문 공간을 채운다. 작은 화면/키보드/큰 글자에서도 동일한 본문 스크롤을 사용한다.
- 단계/제스처: bool _is_expanded만 높이 선택으로 저장하고 임의 drag height는 저장하지 않는다. 헤더 드래그 중 크기를 바꾸지 않고 아래 translation만 최대180px까지 따라간다. 놓을 때 위48px 이상은 최대, 최대에서 아래48px 이상은 거리와 관계없이 기본으로 접는다. 기본 상태에서 시작한 아래120px 이상 제스처만 닫는다. 더 짧으면 기존 단계를 유지하고 속도만으로 닫지 않는다. 입력/검색/요청 완료·키보드 전환은 선택한 높이 단계를 유지한다.
- 높이/위치 전환: 일반 상태의 AnimatedSize는 드래그 전후 같은 요소를 유지하고260ms/easeOutCubic으로 보간한다. 드래그 중 이 위젯을 제거하면 종료 때 새 RenderAnimatedSize가 최종 크기에서 첫 레이아웃을 수행해 확대가 순간 전환되는 것을 실제 프레임 테스트로 재현했다. 배경/라운드 클리핑은 AnimatedSize 바깥의 add-friend-visible-surface에 두고 topCenter 정렬로 헤더가 움직이는 상단에 계속 붙도록 한다. translation은 드래그 중 즉시 반영하고 종료 때260ms로 복귀한다.
- 키보드/동작 줄이기/취소: AnimatedSize의 ValueKey는 viewInsets.bottom이며 IME 값이 바뀌는 프레임은 새 애니메이션 요소의 첫 배치로 즉시 반영한다. 같은 inset 안의 사용자 단계 전환은 정상 보간한다. 동작 줄이기는 AnimatedSize 자체를 우회한다. Duration.zero RenderAnimatedSize 재진입 회귀를 피하는 정책을 유지하며, 기존 GlobalKey를 KeyedSubtree에 두어 애니메이션 경계 변경에도 controller/포커스/스크롤 subtree를 보존한다. Listener.onPointerCancel과 onVerticalDragCancel은 거리/translation/플래그를 초기화하고 비활성 onEnd를 무시한다.
- 프로필/버튼: 사진64px·이름20px·이메일14px를 카드 없이 중앙 세로 배치하고 긴 값은 줄바꿈한다. 프로필 위24px·사진 뒤12px·이름 뒤4px를 둔다. 주요 버튼은 항상 정확히 하나이며 최소52px/글자16px/반경12px·primary 색이다. 계정 확인 전에는 친구 찾기(통신 실패는 같은 버튼의 다시 시도), 계정 확인 후에는 친구 요청, 이미 친구/보낸 요청/방향 불명 대기는 완료, 명시적인 받은 요청은 받은 요청 확인으로 바뀐다. 가입 정보 입력/수락 대기 절차의 일반 설명은 표시하지 않으며 오류·이미 친구·요청 대기 같은 실제 상태만 표시한다.
- 검색/오류: 입력 수정/지우기는 검색 상태와 입력/요청 오류를 즉시 초기화한다. 기존 이메일/국내 전화번호/+82 검증과 하이픈 정규화를 유지하며 부분 검색·자동 완성/추천/목록은 제공하지 않는다. 유효하지 않은 값은 API 호출 없이 필드 아래 오류로 안내한다. USER_NOT_FOUND와 통신 실패도 필드 아래에서 구분한다. 검색 중 주요 버튼 안에 진행 표시와 비활성화를 적용하고 입력 수정 후 새 검색은 가능하다. 검색 generation으로 역순/초기화 이전/해제 뒤의 응답을 버리는 앞선 보호를 유지한다. 키보드 검색도 같은 계정 확인을 실행하되 이미 확인한 계정에서 다시 누르더라도 요청을 자동 전송하지 않는다.
- 요청/수명: 요청 중 입력/지우기/중복 전송을 막고 닫기는 제공한다. 응답 뒤 mounted를 먼저 확인한다. 실패 시 프로필/입력을 보존하고 오류와 같은 요청 버튼으로 재시도한다. 성공 시 프로필/수락 대기 상태와 완료 버튼을 표시하고 완료로 닫는다. 같은 시트에서 보낸 사용자 ID Set과 기존 비-autoDispose domain provider 정책을 유지한다. controller/FocusNode는 dispose한다. 실제 친구 수락/공유 ACL/레벨/기본 설정은 바꾸지 않는다.
- 파일 역할/의존성/사용 예(모두 기존 파일): add_friend_modal.dart는 Cupertino/Riverpod/AppTheme/ProfileImage 및 기존 검색·요청 provider에 의존하는 폼이다. `showCupertinoModalPopup<bool>(builder: (_) => const AddFriendModal())`로 열고 기존 friend_list_page.dart가 true 결과를 받은 요청 확인으로 연결한다. 기존 add_friend_modal_test.dart가 API 모의 service·입력·단일 행동 전환·오류/요청·높이 단계/취소·키보드·실제 폰트 렌더를 검증한다. 테스트는 기존 PersonalEventFormModal과 intl 한국어 날짜 초기화에 의존해5개 화면/키보드/상단 안전영역 조건에서 실제 최대 높이 일치를 비교한다. _buildTestApp은 CupertinoApp.builder에서 Navigator와 popup 전체에 같은 MediaQuery/캡처 경계를 적용하고 테스트 scaffold의 resizeToAvoidBottomInset=false로 모달이 실제 popup처럼 키보드 inset을 직접 받게 한다. 드래그 도중 pump한 뒤 종료 직후/80ms/완료의 실제 표면 높이·헤더 상단·하단을 검증한다. 이번 수정은 모달/해당 테스트만 바꾸며 기존 route/접근권한·탭 호출부·analytics/logging·API/DTO/Entity·DB/env·패키지는 변경하지 않는다.
- 렌더 사용 예: `ADD_FRIEND_RENDER_OUTPUT=/private/tmp/shiftmate_friend_motion_2026-11-13/render flutter test --no-pub test/features/friend/presentation/widgets/add_friend_modal_test.dart --dart-define=KAKAO_NATIVE_APP_KEY_STAGE=test-stage-key --reporter=expanded`. 기존 테스트의 선택적 캡처가 dart:io/dart:ui·RepaintBoundary/FontLoader로 확대 전/종료 직후/중간/완료 프레임과 초기/확인/완료/최대 단계·작은 화면/가로/태블릿/큰 글자/키보드/어두운 OS 선호 PNG를 지정 경로에 생성한다. 새 저장소 파일/스크립트·의존성은 없다.
- 검증/롤백: 최종 결과와 실행 조건은 WORKLOG를 따른다. 모의 API/위젯 렌더 범위이며 실기기/VoiceOver·운영 API 인수는 별도다. 이번 모달/관련 테스트·ADR-0079/문서 변경만 되돌리고 기존 미커밋 변경과 앞선 검색 최신성·알림 이동을 보존한다.

### 친구 캘린더 조회 흐름

- **Behavior change(UI, ADR-0155)** — 친구 캘린더 상단에서 `내 근무 같이 보기`를 전환할 수 있다. 진입 시 계정별 기기 기본값을 적용하며 저장값이 없으면 끄기다. 화면의 아이콘은 현재 진입에 적용하고 `설정 → 화면 → 내 근무 표시` 스위치는 이후 진입 기본값을 저장한다. 친구 근무와 공개 일정에 내 근무표를 읽기 전용으로 추가한다. [친구 캘린더의 내 근무 비교](FRIEND_FEATURE_DESIGN.md#내-근무-같이-보기)
- [기기 기본값](../lib/features/friend/presentation/providers/friend_calendar_shift_preference.dart)은 기존 `SharedPreferences`의 `friend_calendar_show_own_shifts_v1_<account_id>` bool을 Riverpod 상태로 읽고 저장한다. `SettingsPage`는 `friendCalendarShiftPreferenceProvider(account_id).notifier`의 `setEnabled()`를 호출하고 `FriendCalendarPage`는 해당 계정의 저장값을 진입 시 복원한다. 읽기 실패는 끄기로 처리하며 저장 중에는 재조작을 잠그고 실패하면 이전 값을 복구한다.
- [내 근무 비교 조회](../lib/features/friend/presentation/providers/friend_work_shift_comparison.dart)는 같은 계정·화면에서 `WorkShiftService.getWorkShifts()`와 `CalendarRangeState`의 날짜·월 캐시를 사용한다. 화면은 열람 성공 후 `FriendWorkShiftComparison.show(viewport)`를 호출하며 전월~다음 월 데이터를 `work_date`로 표시한다. 끄기는 진행 요청을 취소하고 성공 캐시를 화면 수명 동안 재사용한다. 친구 열람 거절·계정 변경·화면 폐기 때 `AccountRequestScope`를 취소하며 앞선 응답을 버린다. 본인 조회 실패는 친구 조회 상태와 독립적으로 처리한다.
- **Behavior change(UI, ADR-0156)** — 비교 중 `CalendarCellLayout.comparison`은 친구의 채운 배지를 윗줄, 내 테두리 배지를 아랫줄에 배치한다. 한 사람의 근무만 있어도 같은 줄을 쓴다. 상세 행은 18dp를 더 확보하고, 월간 개요는 두 줄 아래에 개인 일정 막대를 최소 한 줄 배치할 높이를 확보한다. 화면 위 범례를 제거하고, 토글 ON/OFF는 같은 색상의 채운 아이콘과 윤곽 아이콘으로 구분한다. 로컬 TableCalendar의 `daySemanticsLabelBuilder`는 같은 날짜의 소유자와 전체 코드를 스크린리더에 전달한다.
- 선택일 카드의 비교 행은 본인 근무 미등록·로딩·조회 실패를 구분하고, 헤더의 `친구 일정 N개`는 친구 캘린더 항목을 센다. 영향과 회귀 결과는 [WORKLOG](WORKLOG.md#2026-12-13-친구-캘린더-비교-배지-두-줄-배치)를 따른다.

- 공유 해제 처리(2026-11-21, ADR-0093 / Behavior change): 사용자 피드백으로 ADR-0091의 잠금 안내/설명/재확인 버튼을 제거했다. `403 + CALENDAR_ACCESS_DENIED`에서는 오류 팝업 없이 달력과 하단 일정 카드의 배경·테두리·크기·날짜 헤더를 유지하고 카드 안만 빈칸으로 표시한다. 기존 CalendarScheduleCard의 선택적 `is_content_hidden`(기본 false)은 일정 수·본문·“일정 없음” 안내/footer를 숨긴다. FriendCalendarPage가 거절 상태를 해당 옵션으로 전달하며 나머지 화면의 기본 표시는 유지한다. 친구 이름/설정/뒤로가기·AppTabBody와 기존 CalendarPageBody 배치는 유지한다.
- 상태/동시성: autoDispose family인 `friendCalendarRangeProvider`만 `access_denied_when` 판정을 주입한다. 공용 `CalendarRangeState.is_access_denied`는 기본 false다. 거절 시 전체 근무/일정·loaded/loading 캐시와 진행 요청 등록을 폐기하고 접근 revision 이전의 늦은 성공/실패를 무시한다. 재확인은 전용 버튼 없이 오늘/월 이동/날짜 선택·화면 재진입의 기존 조회를 사용한다. 거절 상태는 조회 시작/실패에 유지하고 성공에서만 해제해 일정 카드를 복구한다. 일반403·통신/서버 오류는 기존 ApiException 팝업을 유지한다. 본인 캘린더는 옵션을 주입하지 않아 기존 오류/캐시 정책을 유지한다.
- 경계/검증: 새 route·API/DB·환경변수/패키지·analytics는 추가하지 않는다. 목록 canView로 상대 열람 권한을 추정하지 않으며 열린 화면의 원격 설정 변경은 다음 서버 조회 응답부터 반영한다. 기존 두 테스트 파일에 실제 FriendService/Dio 오류 변환·화면 복구/설정·작은 화면/글자2배/가로·캐시 폐기/늦은 응답 회귀를 추가했다. 새 영구 파일은 없다. 구체 실행 결과·임시 렌더러 역할/사용법·실기기 인수 한계·이번 변경만 되돌리는 롤백은 WORKLOG 해당 항목을 따른다.

- 수정 전 공유 해제 오류 알림 진단 이력(2026-11-21): 현행 로컬 서버는 친구→조회자의 `can_view=false`/설정 없음에 `403 CALENDAR_ACCESS_DENIED`와 “친구 캘린더를 볼 수 없습니다.”를 반환한다. 앱은 진입 즉시 조회하며 `FriendService → handleApiError(ApiException) → CalendarRangeNotifier.last_error/error_revision → FriendCalendarPage.ref.listen → _showErrorDialog`로 전달해 제목 “오류”를 표시한다. 공유 비활성 상태를 별도로 처리하지 않는 UI 경로를 동일403을 주입한 격리 위젯2건으로 재현했다. 목록의 `FriendModel.canView`는 나→친구 공유 설정이므로 역방향 열람 판정에 사용할 수 없다. 제품 동작은 이번 조사에서 수정하지 않았다. 실제 사용자 응답/운영 로그는 미확인이며 상세 근거·테스트12 pass·재현 파일 역할/사용법·롤백은 WORKLOG 해당 항목을 따른다.

```
FriendListPage
  → FriendCalendarPage
  → FriendService.getFriendCalendarRange()
  → GET /api/v1/friends/:friend_user_id/calendar/range
  → API Server
  → v_visible_work_shifts_for_friend / v_visible_events_for_friend
```

- 친구 목록 항목 선택 시 기존 `FriendDetailPage`가 아니라 `FriendCalendarPage`로 진입한다.
- `FriendCalendarPage` 오른쪽 설정 버튼은 기존 `FriendDetailPage`로 이동한다.
- `FriendCalendarPage` 상단은 내비게이션 바의 친구 이름만 유지하고 동일한 이름/이메일 프로필 행을
  반복하지 않는다. 월 이동 헤더는 달력 바로 위에 배치하며 좌우 버튼·수평 스와이프와 함께
  연/월 제목을 눌러 공용 `YearMonthPickerSheet`로 직접 이동할 수 있다. 헤더 오른쪽의 `오늘`
  버튼은 포커스 월과 선택일을 현재 날짜로 함께 이동하고 해당 월 데이터를 조회한다. 달력의
  가로 PageView가 생성하는 시작/갱신 스크롤 알림은 달력 경계에서 소비해 상위
  `CupertinoNavigationBar`가 빌드 중 상태를 변경하지 않게 하며, `onPageChanged` 상태 반영은
  다음 프레임에서 처리한다.
- 친구 달력은 메인 달력과 같은 화면 높이 규칙을 사용해 750px 미만에서는 2주 보기와 52px 행으로
  고정하고, 750px 이상에서는 월 보기와 56px 행을 사용한다. 근무 코드 배지, 8% primary tint 배경과
  2px primary dark outline 선택 사각형, 오늘 밑줄을 사용하며 일요일은 accent red, 토요일은
  primary blue로 표시한다. `KoreanHolidays` 공용 캐시의 공휴일도 accent red로 표시하고 선택일
  카드 날짜 오른쪽에 공휴일명을 표시하며, 선택 후에도 해당 날짜 의미 색상을 유지한다. 달력 내부에는
  `CalendarStyle.tablePadding`으로 8px 하단 여유를 두어 `PageView`가 마지막 행의 4px offset 선택
  사각형까지 포함하도록 한다. 일정 카드 앞에는 별도 8px 간격을 두어 달력 표 본문부터 카드까지
  총 16px을 확보한다.
- 선택일 일정 카드는 메인 캘린더와 같은 날짜 헤더, 일정 수, 근무/개인 일정 항목, 빈 상태 표현을
  사용한다. 친구 일정은 읽기 전용이므로 일정 추가와 스와이프 삭제 액션은 제공하지 않는다.
  카드 아래에는 시스템 하단 안전영역과 최소 16px 여백을 적용해 화면 바닥 및 홈 인디케이터와
  맞닿지 않게 한다.
- `FriendDetailPage`는 완료 결과를 `FriendDetailResult.saved`와
  `FriendDetailResult.deleted`로 구분해 `FriendCalendarPage`에 반환한다. 삭제 성공이면
  `FriendCalendarPage`가 자기 자신을 닫아 친구 리스트로 복귀한다.
- `FriendDetailPage`의 친구 레벨/캘린더 공유 토글은 화면 안에서 먼저 변경하고, 상단 `저장`을
  눌렀을 때 기존 `PUT /api/v1/friends/:friend_user_id/settings` API로 `friend_level`과
  `can_view`를 함께 저장한다. 저장에 성공하면 이전 친구 캘린더 화면으로 자동 복귀하며,
  `FriendCalendarPage`는 `GET /api/v1/friends`로 친구 목록을 새로고침한 뒤 같은 `user_id`의
  최신 `FriendModel`을 현재 화면에 반영한다. 따라서 설정 화면 재진입 시 최신 레벨과 공유값을
  사용한다. 실패하면 상세 화면을 유지하고 오류 다이얼로그를 표시한다. 저장 전 뒤로가기는
  변경값을 폐기하며 새로고침하지 않는다.
- 친구 설정 화면은 컴팩트 레이아웃을 기본으로 하며, 프로필 사진 위 편집 아이콘은 표시하지 않는다.
  친구 레벨은 공용 `LevelSelector`의 0~5 탭/드래그 트랙으로 조정한다. 개인 일정 추가·수정은 같은 위젯의 1~5 범위를 사용한다(ADR-0141).
- 친구 캘린더 응답은 기존 `CalendarRangeResponse` 형식(`work_shifts`, `events`)을 재사용한다.
- 공개 판단은 서버 책임이다. 서버는 `friend_level_settings.owner_user_id = friend_user_id`,
  `friend_level_settings.friend_user_id = viewer_user_id`, `can_view=true`,
  `friend_level >= events.visibility_level` 조건을 적용한 결과만 반환한다.
- 친구 근무표 색상/이름/시간은 현재 사용자 템플릿 Provider가 아니라
  `WorkShiftApiModel` 응답 필드를 직접 사용한다.
- 파일 역할/의존성/사용 예:
  - `lib/features/friend/presentation/pages/friend_calendar_page.dart`: 친구 이름과 설정 진입,
    화면 높이별 2주/월 읽기 전용 달력 및 선택일 일정 카드를 표시한다.
    `friendCalendarRangeProvider(friend_user_id)`가 `FriendService`의 서버 공개 필터링 결과를
    공용 range state로 관리하고 화면은 `WorkShiftApiModel`/`EventApiModel`을
    `CalendarDayPresentation`으로 변환한다. 공용 `CalendarViewport`, `CalendarMonthView`,
    `CalendarScheduleCard`, `YearMonthPickerSheet`를 사용한다. 메인과 동일한 이벤트 날짜 매핑을
    사용하므로 종일 일정의 배타적 종료일을 중복 표시하지 않는다. 진입·월 이동·오늘 복귀 때
    `KoreanHolidays`의 월별 공용 캐시를 요청해 메인과 같은 공휴일 색상과 이름을 표시한다.
    설정 저장 결과를 받으면 `friendListProvider`의 친구 목록을 서버에서 다시 조회하고 현재
    `user_id`의 로컬 친구 모델을 교체한다.
  - `lib/features/friend/presentation/pages/friend_detail_page.dart`: 친구별 `friend_level`과
    `can_view`를 편집하고 `friendListProvider`를 통해 저장한다. 저장 성공 시 이전 화면으로
    `FriendDetailResult.saved`를 반환하고, 삭제 성공 시 `deleted`를 반환한다. 실패 시 현재
    입력값을 유지한 채 오류를 표시한다.
  - `test/features/friend/presentation/pages/friend_detail_page_test.dart`: 가짜 `FriendService`로
    캘린더 공유 설정 저장 요청값, 성공 후 이전 화면 복귀와 `saved` 결과 반환을 검증한다.
  - `test/features/friend/presentation/pages/friend_calendar_page_test.dart`: 가짜 `FriendService`로
    명시적 `MediaQuery` 높이 740px에서 2주 보기 고정, 750px에서 월 보기 유지 여부를 검증한다.
    390x800 월 보기에서는 중복 프로필 제거, 선택된 토요일/일요일·공휴일의 의미 색상과 공휴일명,
    8% primary tint 배경·2px
    primary dark outline 사각형 선택 표시, 근무 시간 포맷,
    마지막 행 선택 사각형이 달력 경계 안에 포함되는지, 달력과 선택일 일정 카드 사이 및 카드 하단의
    최소 16px 여백, 3개월 뒤에서 오늘로 복귀할 때 빌드 중 setState 예외가 없는지와 연/월 이동
    시트 노출을 검증한다. 설정 저장 후 친구 목록 GET을 다시 호출하고 서버 응답의 최신 `can_view`로
    설정 화면에 재진입하는지도 검증한다.

### 친구·그룹 상단 세그먼트, 실제 그룹 API와 미리보기 fallback

```
MainTabPage 친구 탭 → FriendListPage 상단 세그먼트
  → 친구 | 그룹 목록
  → GROUP_API_ENABLED=true: GroupRoomListView → GroupCalendarPage
  → GROUP_API_ENABLED=false: `우리 병동` 카드 → GroupCalendarPreviewPage
```

- 친구 탭은 상단 `CupertinoSlidingSegmentedControl` 또는 본문 좌우 스와이프로 친구/그룹을 전환한다. 하단은 공통 세 탭을 유지한다.
- 친구 목록의 `FriendListItem`은 이메일을 한 줄로 표시하고, 프로필과 레벨 배지 사이에 확보된 폭을 넘는 부분은 끝에 말줄임표를 표시한다.
- 두 목록은 PageView와 파일 내부 keep-alive 래퍼로 상태·스크롤 위치를 보존하고 그룹 목록은 처음 선택할 때 생성한다(ADR-0061).
  그룹 선택 시 제목은 `그룹 방`, 친구 추가 액션은 숨기고 미리보기 또는 실제 목록을 표시한다.
- 그룹 생성은 root 전체 화면에서 저장 후 group_id를 반환한다. 친구 탭은 목록 갱신 후 내부 Navigator로 새 그룹을 연다.
  그룹 수정·초대도 root 폼에서 처리하고 완료 시 기존 탐색 화면으로 복귀한다.
- 실제 그룹 API는 기본 비활성 rollout gate 뒤에 구현되어 있다. `GROUP_API_ENABLED=true`면
  그룹 목록·생성·상세·캘린더·초대·그룹 알림을 사용하고, false면 기존 Flutter 전용 미리보기를
  표시한다. `GROUP_P1_ENABLED=true`는 Stage P1 확인 후에만 수정·멤버 관리·탈퇴·소유권·삭제
  액션을 추가 노출한다. 두 플래그 기본값은 빌드 모드와 관계없이 false다.
- 실제 그룹 화면은 서버가 기존 `friend_level_settings`로 필터링한 row만 표시한다.
  `SELF`/`VISIBLE`은 받은 row를 보여주고 `DENIED` 멤버는 목록에 남기되 `캘린더 공개 안 함`으로
  표시한다. 숨겨진 근무·일정이나 개수는 추정하지 않으며 `DENIED`를 `근무 없음`으로 표시하지 않는다.
- 그룹 event의 UTC `start_at`/`end_at`은 `timezone` package로 응답 `group.timezone`에 변환한다.
  `work_date`는 timezone 변환 없이 날짜 그대로 사용하고, 현지 자정의 배타적 종료일은 전날까지만
  날짜 맵에 포함한다.
- 구성원은 박현서·김민수·이지연·이동욱 4명으로 고정한다. 날짜를 기준으로 결정적으로 생성한
  데이터가 4명→3명→2명→1명→0명 근무를 5일 주기로 반복하고, 하루 전체 개인 일정은 2개와
  3개를 번갈아 구성원에게 분배한다. 근무자는 `D`·`E`·`N`·`F` 코드와 근무 시간을,
  비근무자는 `OFF`와 `근무 없음`을 표시한다.
- 그룹 보기 main 영역은 `../design/group_view ver2/DESIGN.md`, `code.html`, `screen.png`의
  정보 계층을 참고하되 기존 ShiftMate의 Shift Harmony 컴포넌트 규칙을 우선한다. 내비게이션은
  그룹명 `우리 병동`과 primary tint의 `4명` 요약만 표시해 중복된 별도 멤버 섹션을 제거한다.
  월 헤더는 메인·친구 캘린더의 공용 `CalendarMonthHeader`를 재사용하고 연/월 선택,
  이전·다음 이동과 `오늘` 액션을 같은 위치·타이포·surface 규칙으로 제공한다.
- 월/2주 캘린더는 둥근 외곽 카드와 셀 구분선, 별도 흰색 surface 없이
  `AppTheme.background_color` 페이지 배경에 직접 표시해 메인·친구 캘린더와 같은 바탕을 사용한다.
  미리보기의 날짜별 `N명 근무` 문구 대신 실제 근무자의 근무색 5px 점을 최대 4개 표시해 7열에서도
  구성원의 근무 분포를 빠르게 비교한다. 선택일은 앱 공통 8% primary tint와 2px primary dark
  outline 사각형, 오늘은 공통 primary 밑줄을 사용한다. 선택된 토요일은 primary blue,
  선택된 일요일은 accent red를 유지한다. HTML 시안에서 설명을 위해 생략한 주차는 실제 Flutter
  달력에서는 생략하지 않는다.
- 날짜 선택 시 캘린더와 8px 간격을 두고, 좌우 16px 여백·16px 반경·얇은 outline을 사용한
  독립된 흰색 surface 영역에 날짜, 공용 `CalendarScheduleSummaryChip`을 사용한
  `근무 N명`·`일정 N개` 요약 pill 및
  4명의 근무/개인 일정 목록을 함께 표시한다. 헤더와 스크롤 목록 사이는 0.5px 선으로 구분하고,
  카드 하단은 시스템 안전영역과 최소 16px 떨어뜨린다. 각 사람 카드는 흰색 surface,
  16px radius와 outline, 4px 근무색 왼쪽 바를 사용한다. 원형 아바타는 멤버 고유색으로
  사람을 구분하고 근무색 점·solid 근무 코드 배지는 당일 근무 타입을 구분한다. 본문은
  이름 → `데이 · 07:00–15:00` 또는 `휴무 · 근무 없음` → 개인 일정 chip 순서로 배치하고,
  개인 일정이 여러 개면 해당 행만 가로 스크롤한다. 연/월 제목은 공용
  `YearMonthPickerSheet`를 열며, 화면 높이 750px 미만에서는 2주 보기와 52px 행,
  그 이상에서는 월 보기와 56px 행을 사용한다.
- 파일 역할/의존성/사용 예:
  - `lib/features/friend/presentation/pages/friend_list_page.dart`: `friendListProvider` 기반 기존
    친구 목록과 그룹 방 목록을 페이지 내부 상태·PageController/상단 세그먼트로 전환한다.
    좌우 스와이프를 지원하며 목록은 keep-alive로 보존한다. 그룹 API 플래그가 켜지면 실제 목록·받은 초대·생성
    진입을 제공하고, 꺼지면 `우리 병동` 카드를 눌러 `GroupCalendarPreviewPage`를 연다.
  - `lib/features/friend/presentation/pages/group_calendar_preview_page.dart`: 고정 구성원,
    결정적 날짜별 더미 데이터 생성기, 0~4명의 근무색 점 캘린더와 선택일 구성원 상세를 한
    파일에서 제공한다. 더미 날짜 데이터를 `CalendarDotsIndicator`로 변환해 공용
    `CalendarViewport`·`CalendarMonthView`와 `YearMonthPickerSheet`에 의존하며
    달력은 페이지 배경에 직접 배치하고 선택일 헤더·구성원 목록만 공용 카드 토큰으로 영역화한다.
    `GROUP_API_ENABLED=false`일 때 `FriendListPage`의 그룹 방 목록 카드가 이 화면을 연다.
    실제 그룹 화면과 상태는 `features/group`에 분리하며 이 결정적 생성기는 rollout fallback과
    공용 캘린더 표시 회귀 검증용으로 유지한다.
  - `test/features/friend/presentation/pages/group_calendar_preview_page_test.dart`: 5일 근무
    인원 순환, 하루 2~3개 일정, 근무색 점의 개수·색상, 내비게이션 멤버 수, full-width
    background calendar와 무경계, 하단 선택일 surface 영역의 반경·outline·헤더 구분선·안전 여백,
    선택일 tint/outline과 주말 의미 색상, 구성원 카드의 근무색 바·16px radius·이름/근무 시간/
    개인 일정 순서, 월/2주 반응형 렌더링, 0명 날짜의 휴무 상세, 상단 세그먼트의 친구/그룹 양방향
    전환, 그룹 방 목록 카드 진입 경로와 390px 화면 오버플로 부재를 검증한다.
  - `_docs/GROUP_API_SERVER_REQUEST.md`: 더미 그룹 방을 실제 서버 데이터로 전환하기 위한 구현
    요청서다. 최종 단일 캘린더 DDL을 기준으로 `groups`·`group_members`·`group_invitations`
    migration, 그룹 생성/목록/상세/관리·초대 API, 기존 친구 ACL을 재사용하는 그룹 캘린더
    aggregate 응답, 역할별 권한·오류·트랜잭션·성능·테스트·Swagger 완료 조건을 정의한다.
    이 문서는 제안 계약이며 서버 적용 전 공개 권한, 멤버 수, timezone 정책을 확정해야 한다.
  - `_docs/group_api_guide/GROUP_FRONTEND_API_GUIDE.md`: 서버 구현 결과에서 추출한 Flutter 소비
    계약이다. endpoint별 request/response, 역할 매트릭스, `calendar_access`, 오류, 알림 상태,
    Stage 인수 조건의 기준으로 사용한다.
  - `_docs/GROUP_FRONTEND_IMPLEMENTATION_PLAN.md`: P0/P1 구현 범위, rollout 플래그, 화면/API 매핑,
    테스트와 Stage 출시 체크리스트를 관리한다.
  - `lib/features/group/domain/entities/group_models.dart`: 그룹·멤버·초대·캘린더 aggregate entity와
    `OWNER/ADMIN/MEMBER`, `SELF/VISIBLE/DENIED`, 초대 상태의 안전한 unknown 파싱을 제공한다.
  - `lib/features/group/domain/repositories/group_repository.dart`,
    `lib/features/group/data/datasources/group_remote_datasource.dart`,
    `lib/features/group/data/repositories/group_repository_impl.dart`: 화면과 Dio를 분리하는 그룹
    Repository 계약, P0/P1 HTTP 호출, wrapper 파싱을 담당한다. 근무색과 `owner_user_id`, UTC
    timestamp를 손실 없이 domain entity로 변환한다.
  - `lib/features/group/application/group_providers.dart`: 그룹 목록·상세, 받은/보낸 초대와 행 단위
    요청 상태를 관리한다. 목록은 page 1 교체/다음 page ID 병합, 수락은 그룹 목록 갱신,
    관리 mutation은 상세 재조회를 사용한다.
  - `lib/features/group/application/group_calendar_range_state.dart`,
    `group_calendar_range_notifier.dart`, `group_calendar_provider.dart`: 그룹 전용 멀티 소유자
    캘린더 상태와 3개월 범위 로더다. 월별 loaded/loading/in-flight, 그룹 timezone 이벤트 날짜 맵,
    날짜별 근무·일정과 멤버 순서를 보존한다.
  - `lib/features/group/presentation/widgets/group_room_list_view.dart`: `GroupSummary`만 사용해 그룹명,
    멤버 수, 내 역할과 최대 4명 아바타를 표시하고 목록 새로고침·페이지네이션을 제공한다.
  - `lib/features/group/presentation/pages/group_create_page.dart`, `group_invite_page.dart`,
    `received_group_invitations_page.dart`: 그룹 생성, 기존 친구 bulk 초대, 받은 초대 수락/거절을
    담당한다. 활성 멤버 20명과 메시지 200자 제한, 초대 행별 처리 상태를 UI에서 선검증한다.
  - `lib/features/group/presentation/pages/group_calendar_page.dart`: 공용 캘린더 표시 계약 위에 실제
    그룹 aggregate를 렌더링한다. ADR-0138에 따라 날짜별 근무색 점과 인원 집계는 시작·종료 시간이
    모두 있고 SELF/VISIBLE인 근무자의 수(최대20명)를 사용한다. `시간 없음` 근무는 선택일 상세에
    남기되 인원/점에서는 제외한다. 멤버별 근무·일정과 DENIED 잠금 상태를 표시한다. 공개 멤버에게 근무 객체가 없으면
    `근무 없음` 문구나 근무 행을 만들지 않고 이름과 개인 일정만 표시한다. `GROUP_NOT_FOUND`면 일반
    문구로 목록에 복귀한다.
  - `lib/features/group/presentation/pages/group_management_page.dart`, `group_edit_page.dart`: 역할별
    관리 UI다. P0 초대 진입은 OWNER/ADMIN에게 제공하고, P1 플래그가 켜질 때 수정·초대 취소·
    멤버 제거/역할·소유권·탈퇴·삭제를 서버 권한표와 같은 조건으로 노출한다. 보낸 초대 목록은
    OWNER/ADMIN 화면이 Provider를 구독한 뒤에만 조회하며, MEMBER는 관리자 전용 endpoint를 호출하지
    않는다. outgoing invitation의 비동기 결과는 notifier가 dispose된 뒤 상태에 반영하지 않는다.
  - `lib/features/friend/data/models/notification_model.dart`,
    `presentation/providers/notification_provider.dart`, `presentation/pages/notification_page.dart`:
    그룹 알림 payload/status를 보존하고 PENDING+accept/reject와 받은 초대 API 결과가 모두 유효할
    때만 액션을 노출한다. 그룹 초대는 친구 요청 API와 분리해 응답하고 수락 시 그룹 목록을 갱신한다.
  - `lib/core/network/api_client.dart`: 여러 요청이 동시에 401을 받아도 단일 refresh Future를
    공유한다. 공개 refresh endpoint의 401은 재귀 갱신하지 않고, 원 요청은 새 토큰으로 한 번만
    재시도하며 두 번째 401이면 토큰을 정리한다.
  - `test/features/group/**`,
    `test/features/friend/data/models/group_notification_model_test.dart`,
    `test/features/friend/presentation/providers/group_notification_provider_test.dart`: 그룹 응답 파싱,
    unknown enum, 3개월/중복 월 요청, timezone·배타 종료일, DENIED UI, 그룹 알림 조건과 친구/그룹
    API 분리를 검증한다.

### 친구 요청 알림 응답 흐름

```
NotificationPage
  → NotificationNotifier.handleNotificationAction()
  → 원본 FRIEND_REQUEST 알림을 처리 완료 알림으로 즉시 교체
  → FriendService.respondToRequest()
  → PUT /api/v1/friend-requests/:request_id/respond
  → 응답 data.notification으로 알림 카드 최종 교체
```

- 친구 요청 알림의 수락/거절 버튼을 누르면 프론트는 서버 응답을 기다리기 전에
  기존 알림 카드를 `FRIEND_REQUEST_ACCEPTED` 또는 `FRIEND_REQUEST_REJECTED`
  상태로 낙관적 교체한다.
- 낙관적 알림은 `actions=[]`, `is_read=true`, `read_at/responded_at=현재 시각`,
  `payload.request_status=ACCEPTED|REJECTED`를 사용해 버튼이 즉시 사라지도록 한다.
- 서버 성공 응답에 `data.notification`이 있으면 그 객체로 같은 알림 카드를 다시 교체한다.
  서버가 이전 계약처럼 `notification`을 반환하지 않으면 `responded_at` 기준으로 만든
  낙관적 완료 알림을 유지한다.
- 수락 액션이 성공하면 `NotificationPage`는 친구 목록을 다시 조회한 뒤
  `payload.related_user_id`와 일치하는 친구를 찾아 친구 탭의 친구 목록→`FriendCalendarPage` 경로로 이동한다(ADR-0067).
  거절 액션은 알림 상태만 갱신하고 화면 이동하지 않는다.
- 응답 처리 중 또는 처리 직후 알림 목록 재조회가 실행되어 서버 목록에 완료 알림이 빠져 있어도,
  프론트는 같은 `notification_id` 또는 `payload.request_id`의 로컬 처리 완료 알림을 병합해
  현재 화면에서 카드가 사라지지 않게 한다.
- 서버 실패 시에는 교체 전 원본 알림 목록으로 롤백하고 기존 에러 다이얼로그 흐름을 사용한다.
- 알림 타입 파서는 서버 신규 타입 `FRIEND_REQUEST_ACCEPTED`/`FRIEND_REQUEST_REJECTED`와
  기존 타입 `FRIEND_ACCEPTED`/`FRIEND_REJECTED`를 모두 수용한다.
- 알림 목록은 `SafeArea(bottom: false)`와 목록 끝 footer 여백을 함께 사용해 마지막 카드가
  홈 인디케이터/화면 끝에서 잘린 것처럼 보이지 않게 한다. 추가 페이지가 남아 있거나 로딩 중이면
  footer 문구 대신 하단 여백만 표시하고, 마지막 페이지에서만 완료 문구를 표시한다.

### 푸시 수신 파일과 상태 규칙

- `lib/core/push/firebase_environment_options.dart`: Debug Stage/Profile·Release Production 옵션 선택
- `lib/core/push/installation_id_service.dart`: secure storage 설치 UUID 생성·검증·재사용
- `lib/core/push/device_remote_datasource.dart`: 인증 기기 API와 safe response parsing
- `lib/core/push/push_coordinator.dart`: 권한, APNs/FCM token, lifecycle, local banner, persistent dedupe
- `lib/core/push/push_providers.dart`: Riverpod coordinator와 pending navigation 상태
- 푸시의 보류 여부는 `pendingPushNotificationNavigationProvider`, 현재 탭/탐색 이력은 MainTabPage가 소유하고, 서버 알림 domain state와 미읽음 개수는 기존 `notificationProvider`가 소유합니다.
- 기기 동기화의 로딩/실패 UI는 표시하지 않으며 오류는 민감값 없이 runtime type만 debug log에 남깁니다.
- Android 최소 버전은 API 24입니다. `flutter_local_notifications 22.2.0`이 API 24를 선언하므로 계획의 API 23을 강제 override하지 않습니다.

### iOS 로컬 빌드 규칙

- iOS Runner, RunnerTests와 Podfile의 최소 deployment target은 15.0입니다.
- Push Notifications entitlement와 Background Modes의 `remote-notification`/`fetch`가 필요하며 APNs method swizzling은 기본 활성 상태를 유지합니다.
- VS Code의 `.vscode/launch.json`은 `lib/main.dart`와 프로젝트 루트를 명시하고,
  `.env`의 compile-time define은 앱 인자 `args`가 아니라 Flutter 도구 인자
  `toolArgs`의 `--dart-define-from-file=.env`로 전달한다.
- Xcode 전역 DerivedData 위치가 커스텀 경로여도 Flutter가 사전 조회한
  `TARGET_BUILD_DIR`과 실제 `flutter run` 산출 경로가 달라지지 않도록, VS Code 실행은
  `XCODE_XCCONFIG_FILE=.vscode/xcode_build_location.xcconfig`를 전달한다. 이 파일은
  `SYMROOT`만 프로젝트의 `build/ios`로 한정하며 Xcode 전역 설정은 변경하지 않는다.
- CLI Release 설치 시 `build/ios/iphoneos/Runner.app`이 이전 Debug 산출물로 남을 수 있다.
  2026-10-14 실행에서는 Release 빌드 성공 후 해당 경로의 Debug 엔진이 실행되었다.
  실제 AOT 산출물인 `build/ios/Release-iphoneos/Runner.app`을 확인하고
  `xcrun devicectl device install app --device <UDID> build/ios/Release-iphoneos/Runner.app`으로
  직접 설치한 뒤 `device process launch --device <UDID> com.hspark.shiftmate`로 실행했다.
- CocoaPods 의존성이 있는 iOS 앱은 Xcode에서 `ios/Runner.xcworkspace`를 연다.
  `Runner.xcodeproj`만 열면 Pods target이 빌드 그래프에 포함되지 않아
  `Framework 'Pods_Runner' not found`가 발생할 수 있다.
- Flutter CLI와 Xcode를 번갈아 사용한 뒤 같은 링크 오류가 발생하면 프로젝트 루트에서
  `flutter clean`, `flutter pub get`을 순서대로 실행하고 `ios/`에서
  `pod install --deployment`을 실행해 `Generated.xcconfig`와 Pods workspace를 다시 맞춘다.
- Debug/Profile/Release Runner 구성은 각각 동일한 이름의 Flutter xcconfig를 사용하며,
  각 파일은 해당 `Pods-Runner.<configuration>.xcconfig`, `Generated.xcconfig`,
  로컬 `Secrets.xcconfig`를 포함한다.
- Google 로그인 iOS 빌드는 `GOOGLE_IOS_CLIENT_ID`, `GOOGLE_SERVER_CLIENT_ID`를 Dart define으로,
  `GOOGLE_REVERSED_CLIENT_ID`를 xcconfig build setting으로 주입한다. `Info.plist`의 Google URL scheme은
  마지막 값을 참조하므로 로컬 `Secrets.xcconfig`와 CI secret 설정에 reversed client ID가 필요하다.
- 파일 역할/의존성/사용 예:
  - `.vscode/launch.json`: VS Code/Cursor의 Flutter Debug·Release 실행 진입점.
    Dart/Flutter 확장의 `toolArgs`로 `.env` define을 전달하고, iOS 실행 시
    `XCODE_XCCONFIG_FILE`로 프로젝트 전용 산출 경로 설정을 연결한다.
  - `.vscode/xcode_build_location.xcconfig`: VS Code에서 시작한 Xcode 빌드의
    `SYMROOT`를 `build/ios`로 고정하는 실행 전용 설정. `launch.json`의 `env`가
    이 파일을 가리키며, 전역 DerivedData가 커스텀 경로인 환경에서
    `flutter run`이 `Runner.app`을 찾지 못하는 문제를 방지한다.
  - `ios/Flutter/Profile.xcconfig`: Profile 빌드의 CocoaPods 검색 경로와 Flutter 생성 설정,
    로컬 secret 설정을 연결한다. `Runner.xcodeproj`의 Runner/Profile base configuration에서
    참조하며 `xcodebuild -workspace ios/Runner.xcworkspace -scheme Runner
    -configuration Profile ...` 실행 시 사용한다.

# 사용하는 DB Schema

아래는 **PostgreSQL 기준으로 "바로 실행 가능한 DDL"**이야.
그리고 DDL 안에 COMMENT ON ...으로 테이블/컬럼 역할 설명까지 같이 넣었어(=DB에서 바로 의미 확인 가능).

전제

- UUID 사용 (RDS Postgres에서 흔히 사용)
- 시간은 timestamptz로 UTC 저장을 권장
- Soft delete는 deleted_at 기준

/\* =========================================================
FINAL SCHEMA (PostgreSQL) — Single-calendar-per-user
요구사항 반영 요약

- 사용자 1명 = 캘린더 1개 (calendars 테이블 제거)
- 공유 = "내 캘린더를 친구에게 열람 허용" (calendar_shares 제거)
- 친구별 설정 = friend_level_settings에서 일괄 관리
  - can_view (내 캘린더 열람 허용/차단)
  - friend_level (레벨 비교로 일정 노출)
- 노출 규칙:
  - (can_view = true) AND (friend_level >= visibility_level)
  - work_shifts.visibility_level = 0 고정
- UUID 사용: pgcrypto + gen_random_uuid()
- 시간: timestamptz (UTC 저장 권장)
- Soft delete: deleted_at

※ 참고: "UTC 저장"은 컬럼 타입(timestamptz) + DB/세션 timezone 설정으로 보장 권장
========================================================= \*/

-- =========================================================
-- 0) PUBLIC SCHEMA 삭제 및 재생성
-- ⚠️ 경고: 기존 모든 데이터가 삭제됩니다!
-- =========================================================
DROP SCHEMA IF EXISTS public CASCADE;
CREATE SCHEMA public;
GRANT ALL ON SCHEMA public TO postgres;
GRANT ALL ON SCHEMA public TO public;

-- =========================================================
-- 1) Extensions
-- =========================================================
CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- =========================================================
-- 2) USERS
-- =========================================================
CREATE TABLE users (
user_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
email text NOT NULL,
name text NOT NULL,
profile_image_url text,
timezone text, -- 예: 'Asia/Seoul'
kakao_id text, -- 카카오 OAuth 사용자 ID
apple_id text, -- 애플 OAuth 사용자 sub
password text, -- 패스워드 인증용 bcrypt 해시 (OAuth 사용자는 null)
created_at timestamptz NOT NULL DEFAULT now(),

CONSTRAINT uq_users_email UNIQUE (email)
);

-- 카카오/애플 OAuth ID 인덱스
CREATE UNIQUE INDEX idx_users_kakao_id ON users(kakao_id) WHERE kakao_id IS NOT NULL;
CREATE UNIQUE INDEX idx_users_apple_id ON users(apple_id) WHERE apple_id IS NOT NULL;

COMMENT ON TABLE users IS '앱 사용자. 사용자 1명당 캘린더 1개(=모든 일정/근무 owner_user_id=user_id)';
COMMENT ON COLUMN users.user_id IS '사용자 PK(UUID)';
COMMENT ON COLUMN users.email IS '로그인/식별용 이메일(유니크)';
COMMENT ON COLUMN users.timezone IS '사용자 선호 타임존(렌더링용)';
COMMENT ON COLUMN users.kakao_id IS '카카오 OAuth 사용자 ID';
COMMENT ON COLUMN users.apple_id IS '애플 OAuth 사용자 sub';
COMMENT ON COLUMN users.password IS '패스워드 인증용 bcrypt 해시 (OAuth 사용자는 null)';

-- =========================================================
-- 3) FRIEND REQUESTS (요청/수락 플로우)
-- =========================================================
CREATE TABLE friend_requests (
request_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
requester_user_id uuid NOT NULL,
addressee_user_id uuid NOT NULL,
status text NOT NULL DEFAULT 'PENDING', -- PENDING | ACCEPTED | REJECTED | CANCELED
message text,
created_at timestamptz NOT NULL DEFAULT now(),
responded_at timestamptz,

CONSTRAINT fk_friend_requests_requester FOREIGN KEY (requester_user_id) REFERENCES users(user_id),
CONSTRAINT fk_friend_requests_addressee FOREIGN KEY (addressee_user_id) REFERENCES users(user_id),
CONSTRAINT ck_friend_requests_status CHECK (status IN ('PENDING', 'ACCEPTED', 'REJECTED', 'CANCELED')),
CONSTRAINT ck_friend_requests_not_self CHECK (requester_user_id <> addressee_user_id)
);

-- 같은 두 사람 사이에 "대기중(PENDING)" 요청 1개만 허용(방향 포함)
CREATE UNIQUE INDEX uq_friend_requests_pending_pair
ON friend_requests (requester_user_id, addressee_user_id)
WHERE status = 'PENDING';

-- 받은 요청함
CREATE INDEX idx_friend_requests_addressee_status
ON friend_requests (addressee_user_id, status, created_at DESC);

-- 보낸 요청함
CREATE INDEX idx_friend_requests_requester_status
ON friend_requests (requester_user_id, status, created_at DESC);

COMMENT ON TABLE friend_requests IS '친구 요청/수락. ACCEPTED 시 friendships + friend_level_settings(양방향) 자동 생성';

-- =========================================================
-- 4) FRIENDSHIPS (수락된 친구 관계, 대칭 1건)
-- - user_id_a < user_id_b 규칙으로 중복 저장 방지
-- =========================================================
CREATE TABLE friendships (
user_id_a uuid NOT NULL,
user_id_b uuid NOT NULL,
created_at timestamptz NOT NULL DEFAULT now(),

CONSTRAINT pk_friendships PRIMARY KEY (user_id_a, user_id_b),
CONSTRAINT fk_friendships_a FOREIGN KEY (user_id_a) REFERENCES users(user_id),
CONSTRAINT fk_friendships_b FOREIGN KEY (user_id_b) REFERENCES users(user_id),
CONSTRAINT ck_friendships_order CHECK (user_id_a < user_id_b)
);

-- 친구 목록 조회는 양방향 모두 필요
CREATE INDEX idx_friendships_user_a ON friendships(user_id_a);
CREATE INDEX idx_friendships_user_b ON friendships(user_id_b);

COMMENT ON TABLE friendships IS '수락된 친구 관계(대칭). user_id_a < user_id_b로 1건만 저장';

-- =========================================================
-- 5) FRIEND LEVEL SETTINGS (owner -> friend 방향성)
-- - can_view: 내 캘린더 열람 허용 여부(ACL)
-- - friend_level: 레벨 기반 노출 판단값
-- =========================================================
CREATE TABLE friend_level_settings (
owner_user_id uuid NOT NULL,
friend_user_id uuid NOT NULL,

can_view boolean NOT NULL DEFAULT true, -- 내 캘린더를 이 친구에게 보여줄지
friend_level smallint NOT NULL DEFAULT 0, -- 0 이상

created_at timestamptz NOT NULL DEFAULT now(),
updated_at timestamptz NOT NULL DEFAULT now(),

CONSTRAINT pk_friend_level_settings PRIMARY KEY (owner_user_id, friend_user_id),
CONSTRAINT fk_fls_owner FOREIGN KEY (owner_user_id) REFERENCES users(user_id),
CONSTRAINT fk_fls_friend FOREIGN KEY (friend_user_id) REFERENCES users(user_id),
CONSTRAINT ck_fls_level CHECK (friend_level >= 0),
CONSTRAINT ck_fls_not_self CHECK (owner_user_id <> friend_user_id)
);

-- "내가 설정한 친구 목록" / "내 캘린더 열람 허용된 친구"
CREATE INDEX idx_fls_owner ON friend_level_settings(owner_user_id);

-- 정렬/필터(레벨 기반 노출 판단용) 최적화
CREATE INDEX idx_fls_owner_can_view_level
ON friend_level_settings(owner_user_id, can_view, friend_level DESC);

COMMENT ON TABLE friend_level_settings IS '친구별 열람 설정(ACL + 레벨). 노출 조건: can_view=true AND friend_level>=visibility_level';

-- =========================================================
-- 6) SHIFT TEMPLATES / VERSIONS / TYPES / SCHEDULES
-- - 사용자별(=owner_user_id)로 템플릿 관리
-- =========================================================
CREATE TABLE shift_templates (
template_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
owner_user_id uuid NOT NULL,

name text NOT NULL,
created_at timestamptz NOT NULL DEFAULT now(),
deleted_at timestamptz,

CONSTRAINT fk_shift_templates_owner FOREIGN KEY (owner_user_id) REFERENCES users(user_id),
CONSTRAINT uq_shift_templates_name UNIQUE (owner_user_id, name)
);

CREATE INDEX idx_shift_templates_owner
ON shift_templates(owner_user_id)
WHERE deleted_at IS NULL;

COMMENT ON TABLE shift_templates IS '근무 템플릿(사용자 단위). 예: 기본 3교대';

CREATE TABLE shift_template_versions (
template_version_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
template_id uuid NOT NULL,

version_no int NOT NULL,
effective_from date NOT NULL DEFAULT CURRENT_DATE, -- 사용자 timezone 기준 해석은 앱에서
created_by_user_id uuid NOT NULL,
created_at timestamptz NOT NULL DEFAULT now(),

CONSTRAINT fk_shift_versions_template FOREIGN KEY (template_id) REFERENCES shift_templates(template_id),
CONSTRAINT fk_shift_versions_creator FOREIGN KEY (created_by_user_id) REFERENCES users(user_id),
CONSTRAINT uq_shift_versions_no UNIQUE (template_id, version_no),
CONSTRAINT uq_shift_versions_effective UNIQUE (template_id, effective_from),
CONSTRAINT ck_shift_versions_no CHECK (version_no > 0)
);

CREATE INDEX idx_shift_versions_template_effective
ON shift_template_versions(template_id, effective_from DESC);

COMMENT ON TABLE shift_template_versions IS '템플릿 시간표 버전 스냅샷. 설정 변경은 UPDATE가 아니라 버전 INSERT';

CREATE TABLE shift_types (
shift_type_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
template_id uuid NOT NULL,

code text NOT NULL, -- 예: 'D', 'E', 'N', 'OFF', 'VAC' 등 사용자 정의
name text NOT NULL, -- 예: '데이'
color int, -- 예: 0xFFF5A623 (앱과 동일하게 사용)
sort_order smallint,

created_at timestamptz NOT NULL DEFAULT now(),
deleted_at timestamptz,

CONSTRAINT fk_shift_types_template FOREIGN KEY (template_id) REFERENCES shift_templates(template_id)
);

CREATE INDEX idx_shift_types_template
ON shift_types(template_id)
WHERE deleted_at IS NULL;

COMMENT ON TABLE shift_types IS '근무 타입(사용자 정의). code/name/color 지원. (template_id, code) 중복 허용';

CREATE TABLE shift_type_schedules (
schedule_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
shift_type_id uuid NOT NULL,
template_version_id uuid NOT NULL,

start_time time,
end_time time,
crosses_midnight boolean NOT NULL DEFAULT false,
duration_minutes int NOT NULL DEFAULT 0,

created_at timestamptz NOT NULL DEFAULT now(),

CONSTRAINT fk_shift_schedules_type FOREIGN KEY (shift_type_id) REFERENCES shift_types(shift_type_id),
CONSTRAINT fk_shift_schedules_version FOREIGN KEY (template_version_id) REFERENCES shift_template_versions(template_version_id),
CONSTRAINT uq_shift_schedules UNIQUE (template_version_id, shift_type_id),

-- 시간 있는 타입은 start/end 필수, OFF류는 null 허용
CONSTRAINT ck_shift_schedule_time_required CHECK (
(start_time IS NULL AND end_time IS NULL)
OR
(start_time IS NOT NULL AND end_time IS NOT NULL)
),
CONSTRAINT ck_shift_schedule_duration CHECK (duration_minutes >= 0)
);

CREATE INDEX idx_shift_schedules_version
ON shift_type_schedules(template_version_id);

CREATE INDEX idx_shift_schedules_type
ON shift_type_schedules(shift_type_id);

COMMENT ON TABLE shift_type_schedules IS '버전별 근무 시간표 스냅샷(시작/종료/자정넘김/시간(분))';

### 근무 타입 색상 파싱 규칙

- 이 문서에 포함된 초기 DDL 예시는 `shift_types.color int`이지만, 현재 Express 서버의
  `migrations/final_schema.sql`과 Sequelize 모델은 `color text`를 사용한다.
  실행 코드와 migration 계획은 서버의 `#AARRGGBB` text 계약을 기준으로 하며,
  구현 완료 시 이 DDL 예시와 `schema.drawio`를 실제 적용 스키마로 동기화해야 한다.
- 실제 API 응답은 정수 또는 문자열(`#AARRGGBB`, `#RRGGBB`, `0xAARRGGBB`, 10진수 문자열)로 들어올 수 있다.
- 클라이언트는 `lib/core/utils/color_parser.dart`의 `parseApiColorValue()`로 응답 색상을 정규화한다.
- `ShiftTypeApiModel`은 `base_color`를 파싱하고 없으면 최종 `color`로 fallback하며,
  `color_intensity`가 없거나 계약 범위를 벗어나면 100으로 복원한다.
- 신규 생성/색상 변경 요청은 `base_color`와 정수 `color_intensity`를 항상 함께 보내며
  최종 `color`는 서버 계산에 맡겨 생략한다. 두 메타데이터 중 하나만 있거나 농도가
  `0..100` 밖이면 직렬화 전에 차단한다. 구버전 호출부가 `color`만 전달하는 직렬화 계약은 유지한다.
- 사용 예: `ShiftTypeApiModel.color`, `WorkShiftApiModel.shiftTypeColor` 파싱 시 `parseApiColorValue()`를,
  근무 타입 생성/수정 요청의 기준 색상 직렬화 시 `formatApiColorValue()`를 공통 사용한다.
- 최종 `color`만으로는 농도 적용 전 기준 색상과 농도를 유일하게 복원할 수 없으므로
  Flutter 설정 화면은 서버의 nullable `base_color`와 `0..100` 정수 `color_intensity`를
  별도 상태로 사용한다. 세부 API·migration·호환성 정책은
  `_docs/SHIFT_TYPE_COLOR_METADATA_API_GUIDE.md`를 따른다.

-- =========================================================
-- 7) EVENTS (개인 일정)
-- - owner_user_id가 곧 "내 캘린더"의 소유자
-- =========================================================
CREATE TABLE events (
event_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),

owner_user_id uuid NOT NULL, -- 캘린더 소유자(사용자 1명=캘린더 1개)
created_by_user_id uuid NOT NULL, -- 생성자(사실상 owner=created_by가 일반적)

title text NOT NULL,
memo text,
place text,

all_day boolean NOT NULL DEFAULT false,
start_at timestamptz NOT NULL,
end_at timestamptz NOT NULL,

visibility_level smallint NOT NULL DEFAULT 0, -- 0 이상
created_at timestamptz NOT NULL DEFAULT now(),
updated_at timestamptz NOT NULL DEFAULT now(),

deleted_at timestamptz,
deleted_by_user_id uuid,

CONSTRAINT fk_events_owner FOREIGN KEY (owner_user_id) REFERENCES users(user_id),
CONSTRAINT fk_events_created_by FOREIGN KEY (created_by_user_id) REFERENCES users(user_id),
CONSTRAINT fk_events_deleted_by FOREIGN KEY (deleted_by_user_id) REFERENCES users(user_id),
CONSTRAINT ck_events_time CHECK (start_at < end_at),
CONSTRAINT ck_events_visibility CHECK (visibility_level >= 0)
);

-- 월/주/일 뷰 핵심 인덱스: owner + 기간 + not deleted
CREATE INDEX idx_events_owner_start_not_deleted
ON events(owner_user_id, start_at)
WHERE deleted_at IS NULL;

-- visibility_level 조건까지 자주 타면(친구 조회)
CREATE INDEX idx_events_owner_visibility_not_deleted
ON events(owner_user_id, visibility_level, start_at)
WHERE deleted_at IS NULL;

COMMENT ON TABLE events IS '개인 일정. 노출 조건: (친구 설정 can_view=true) AND (friend_level >= visibility_level)';

-- =========================================================
-- 8) WORK SHIFTS (근무표: visibility_level=0 고정)
-- =========================================================
CREATE TABLE work_shifts (
work_shift_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),

owner_user_id uuid NOT NULL, -- 사용자 1명=캘린더 1개
work_date date NOT NULL, -- 사용자 timezone 기준 해석은 앱에서

schedule_id uuid NOT NULL, -- 버전 포함 스냅샷
note text,

visibility_level smallint NOT NULL DEFAULT 0, -- 항상 0
created_by_user_id uuid NOT NULL,
created_at timestamptz NOT NULL DEFAULT now(),
updated_at timestamptz NOT NULL DEFAULT now(),

deleted_at timestamptz,
deleted_by_user_id uuid,

CONSTRAINT fk_work_shifts_owner FOREIGN KEY (owner_user_id) REFERENCES users(user_id),
CONSTRAINT fk_work_shifts_schedule FOREIGN KEY (schedule_id) REFERENCES shift_type_schedules(schedule_id),
CONSTRAINT fk_work_shifts_created_by FOREIGN KEY (created_by_user_id) REFERENCES users(user_id),
CONSTRAINT fk_work_shifts_deleted_by FOREIGN KEY (deleted_by_user_id) REFERENCES users(user_id),

CONSTRAINT uq_work_shifts_one_per_day UNIQUE (owner_user_id, work_date),
CONSTRAINT ck_work_shifts_visibility_fixed CHECK (visibility_level = 0)
);

CREATE INDEX idx_work_shifts_owner_date_not_deleted
ON work_shifts(owner_user_id, work_date)
WHERE deleted_at IS NULL;

COMMENT ON TABLE work_shifts IS '근무표(날짜 기반). visibility_level=0 고정 → can_view=true인 친구는 모두 열람 가능';

-- =========================================================
-- 9) REFRESH TOKENS (JWT Refresh Token 관리)
-- - 로그아웃 및 토큰 무효화를 위한 테이블
-- =========================================================
CREATE TABLE refresh_tokens (
token_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
user_id uuid NOT NULL,
token_hash text NOT NULL, -- refresh_token의 SHA-256 해시
device_info text, -- 디바이스 정보 (선택)
expires_at timestamptz NOT NULL, -- 토큰 만료 시점
revoked_at timestamptz, -- 무효화 시점 (null이면 유효)
created_at timestamptz NOT NULL DEFAULT now(),

CONSTRAINT fk_refresh_tokens_user
FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE
);

-- 사용자별 유효한 토큰 조회 최적화
CREATE INDEX idx_refresh_tokens_user
ON refresh_tokens(user_id) WHERE revoked_at IS NULL;

-- 토큰 해시로 조회 (갱신/검증 시)
CREATE UNIQUE INDEX idx_refresh_tokens_hash
ON refresh_tokens(token_hash) WHERE revoked_at IS NULL;

-- 만료된 토큰 정리용 (배치 작업)
CREATE INDEX idx_refresh_tokens_expires
ON refresh_tokens(expires_at) WHERE revoked_at IS NULL;

COMMENT ON TABLE refresh_tokens IS 'JWT Refresh Token 저장. 로그아웃 시 revoked_at 설정으로 무효화';
COMMENT ON COLUMN refresh_tokens.token_hash IS 'refresh_token의 SHA-256 해시값';
COMMENT ON COLUMN refresh_tokens.device_info IS '토큰 발급 디바이스 정보 (User-Agent 등)';
COMMENT ON COLUMN refresh_tokens.revoked_at IS '토큰 무효화 시점. null이면 유효한 토큰';

-- =========================================================
-- 10) TRIGGER: friend_requests ACCEPTED → friendships + friend_level_settings(양방향)
-- =========================================================
CREATE OR REPLACE FUNCTION fn_on_friend_request_status_change()
RETURNS TRIGGER AS $$
DECLARE
v_user_a uuid;
v_user_b uuid;
BEGIN
-- 응답 시각 자동 기록(처음 1회)
IF NEW.status IS DISTINCT FROM OLD.status
AND OLD.status = 'PENDING'
AND NEW.status IN ('ACCEPTED', 'REJECTED', 'CANCELED')
AND NEW.responded_at IS NULL THEN
NEW.responded_at := now();
END IF;

-- 수락 처리 시 자동 생성
IF NEW.status = 'ACCEPTED' AND OLD.status = 'PENDING' THEN
v_user_a := LEAST(NEW.requester_user_id, NEW.addressee_user_id);
v_user_b := GREATEST(NEW.requester_user_id, NEW.addressee_user_id);

    INSERT INTO friendships (user_id_a, user_id_b)
    VALUES (v_user_a, v_user_b)
    ON CONFLICT DO NOTHING;

    -- 양방향 기본 설정: can_view=true, friend_level=0
    INSERT INTO friend_level_settings (owner_user_id, friend_user_id, can_view, friend_level)
    VALUES
      (NEW.requester_user_id, NEW.addressee_user_id, true, 0),
      (NEW.addressee_user_id, NEW.requester_user_id, true, 0)
    ON CONFLICT (owner_user_id, friend_user_id) DO NOTHING;

END IF;

RETURN NEW;
END;

$$
LANGUAGE plpgsql;

CREATE TRIGGER trg_friend_request_status_change
BEFORE UPDATE ON friend_requests
FOR EACH ROW
EXECUTE FUNCTION fn_on_friend_request_status_change();

-- =========================================================
-- 11) VIEWS: 친구 열람용 (can_view + 레벨 비교 + friendships 존재)
-- =========================================================

-- 11-1) 친구가 볼 수 있는 events
CREATE OR REPLACE VIEW v_visible_events_for_friend AS
SELECT
  e.*,
  fls.friend_user_id AS viewer_user_id
FROM events e
JOIN friend_level_settings fls
  ON fls.owner_user_id = e.owner_user_id
 AND fls.can_view = true
WHERE e.deleted_at IS NULL
  AND EXISTS (
    SELECT 1
    FROM friendships f
    WHERE f.user_id_a = LEAST(e.owner_user_id, fls.friend_user_id)
      AND f.user_id_b = GREATEST(e.owner_user_id, fls.friend_user_id)
  )
  AND fls.friend_level >= e.visibility_level;

-- 11-2) 친구가 볼 수 있는 work_shifts (visibility_level=0 고정)
CREATE OR REPLACE VIEW v_visible_work_shifts_for_friend AS
SELECT
  ws.*,
  fls.friend_user_id AS viewer_user_id
FROM work_shifts ws
JOIN friend_level_settings fls
  ON fls.owner_user_id = ws.owner_user_id
 AND fls.can_view = true
WHERE ws.deleted_at IS NULL
  AND EXISTS (
    SELECT 1
    FROM friendships f
    WHERE f.user_id_a = LEAST(ws.owner_user_id, fls.friend_user_id)
      AND f.user_id_b = GREATEST(ws.owner_user_id, fls.friend_user_id)
  )
  AND fls.friend_level >= ws.visibility_level; -- 항상 0

/* =========================================================
   (OPTIONAL) 운영 권장: DB timezone을 UTC로
   ALTER DATABASE your_db_name SET timezone TO 'UTC';
   ========================================================= */
$$

## 로컬 API 디버그 실행 (2026-11-08)

- VS Code/Cursor에서 `ShiftMate (debug local)`을 선택하면 `USE_LOCAL_API=true`가 전달되어
  `http://172.30.1.93:3000/api/v1`로 연결한다. 현재 주소는 `ApiConstants.base_url_local`과 일치한다(2026-11-16 갱신). 기존 `ShiftMate (debug)`는 Stage를 유지한다.
- CLI: `flutter run --debug --dart-define-from-file=.env --dart-define=USE_LOCAL_API=true`.
- `lib/core/constants/api_constants.dart`는 Debug에서만 로컬 옵션을 적용한다.
  Profile/Release는 운영 API, Kakao/Firebase는 기존 빌드 모드별 설정을 유지한다.
  로컬 서버의 OAuth 설정은 Stage 앱 키와 일치해야 한다.
- Android Debug manifest에서 HTTP를 허용한다. iOS는 기존 ATS HTTP 허용 설정을 사용한다.
- 기기에서 해당 LAN 주소로 접근할 수 있어야 한다. 실제 기기 연결·로그인 검증은 별도다.
- 롤백: 로컬 실행 구성, API 옵션, Android Debug HTTP 허용 변경을 되돌린다.

### 프로필 이미지 표시 (2026-11-08)

- `lib/core/widgets/profile_image.dart`: 설정·가입·친구 목록/상세·검색 및 실제 그룹 목록/캘린더/정보/생성/초대에서 공유하는 이미지 위젯과 autoDispose byte Provider. Dio/Riverpod에 의존한다. 사용 예: `ProfileImage(image_url: url, fallback: Icon(CupertinoIcons.person_fill))`.
- 현재 API와 origin이 같고 `/api/v1/profile-images/:user_id`인 URL(서버 상대 경로 포함)만 기존 Dio로 조회한다. Bearer 첨부와 토큰 갱신을 재사용하고 인증 요청의 redirect는 따르지 않는다. 외부 OAuth 이미지는 토큰 없이 Image.network로 표시한다.
- Behavior change: 보호 이미지 GET에도 인증을 적용한다. 로딩·실패·빈 URL은 호출부 기본 아이콘을 유지한다. 구독 해제 시 요청을 취소하며 계정 전환/로그아웃에서 이미지 Provider를 무효화한다.
- `test/core/widgets/profile_image_test.dart`: secure storage 모의 토큰과 Dio adapter로 상대 URL·Bearer·redirect 차단·이미지 표시 및 빈 URL을 검증한다. 실제 서버 연결을 수행하지 않는다.

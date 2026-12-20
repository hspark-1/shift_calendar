# 카카오톡 초대 Phase 4 Flutter 개발 계획

2026-12-14 · Phase 3 스텝 6 인계 및 앱 구현 계획

Android App Links, iOS Universal Links, 카카오톡 앱 실행 링크를 Flutter의 공통 초대 흐름에 연결한다. Phase 2 앱 API 배포 전에는 가상 데이터로 링크 수신, 로그인·가입 복원, 친구·그룹 확인과 공유 버튼을 개발한다. 실제 API와 카카오 템플릿을 연결한 뒤 Phase 5에 실기기 통합 검증을 인계한다.

## 1. Phase 3 스텝 6 인계

| 인계 항목 | 확인 결과와 적용 기준 |
| --- | --- |
| 공통 HTTPS 링크 | 운영 공유 주소는 `https://www.shiftmate.co.kr/invite/{token}`이다. 설치가 필요하면 iOS는 App Store, Android는 `/download`를 거쳐 기존 초대 메시지의 버튼을 다시 누른다. 공개 `/download`와 `/download/release`는 각각 HTTP 200을 확인했다. [스텝 5 결과](KAKAO_INVITE_WEB_STEP5.md) |
| Android | direct·store 공용 Manifest의 `MainActivity`에 `www`의 HTTPS `/invite/` 필터가 있다. 공개 `assetlinks.json`은 HTTP 200·JSON·리다이렉트 없음이며 로컬 원본과 일치했다. 초대 지원 APK의 실제 패키지 `com.hspark.shiftmate`와 서명 지문을 대조하고, 기기에서 도메인 인증과 링크 수신을 확인한다. [Manifest](../android/app/src/main/AndroidManifest.xml) · [서명 연결 파일](app_store_web/association/assetlinks.json) |
| iOS | Runner의 entitlements에 `applinks:www.shiftmate.co.kr`이 있다. 공개 AASA는 HTTP 200·JSON·리다이렉트 없음이며 `65S23F4TQL.com.hspark.shiftmate`와 `/invite/{token}` 범위의 로컬 원본과 일치했다. 초대 지원 빌드의 서명된 entitlement, provisioning 및 실제 탭을 확인한다. 별도 ‘앱 열기’ 호스트는 승인과 검증 후 연결한다. [Runner 권한](../ios/Runner/Runner.entitlements) · [AASA](app_store_web/association/apple-app-site-association) |
| 카카오 네이티브 | `kakao${NATIVE_APP_KEY}://kakaolink`에서 `action=invite`와 `invite_token`을 받는다. Android에서는 초대용 `kakaolink` 필터를 추가하고 iOS에서는 등록된 환경별 URL Scheme과 Scene 전달을 확인한다. 카카오 로그인 `oauth` 콜백은 기존 SDK 흐름으로 보낸다. Android 자체 APK 스토어 URL의 실제 동작은 Phase 1 결과를 확인해 템플릿을 확정하고, 확인 전 Stage 통합은 HTTPS 초대 링크를 기준으로 한다. [Phase 3 플랫폼 계약](KAKAO_INVITE_WEB_INFRA_PLAN.md#3-플랫폼-연결과-phase-4-인계) · [카카오 Flutter 설정](https://developers.kakao.com/docs/ko/flutter/getting-started) |
| 웹 상태와 앱 API | `POST /invitation-status`는 웹 안내 전용이다. 공개 www에서 토큰 없는 요청은 HTTP 404였고, 실제 웹 상태 검증은 Phase 2 공개 조회 연결 후 진행한다. Stage OpenAPI에서 확인한 초대 경로는 기존 계정 지정 그룹 초대다. Flutter는 Phase 2 인증 상세 조회·수락 계약을 연결한다. [웹 계약](KAKAO_INVITE_WEB_STEP1.md#공개-상태-조회-계약안) · [Stage OpenAPI](https://stage-api.shiftmate.co.kr/api-docs/openapi.json) |
| Stage와 메시지 이미지 | `stage-www.shiftmate.co.kr`과 `stage-open.shiftmate.co.kr`은 DNS에서 해석되지 않았고 운영 친구·그룹 공유 PNG는 HEAD 404였다. Stage에서 DNS·TLS·연결 파일과 카카오 메시지 템플릿 두 종을 준비하고, 실제 이미지 응답·미리보기를 확인한다. Debug는 기본 Stage API·키, Profile/Release는 운영 API·키를 쓰는 현재 매핑을 기준으로 조회·발급·공유 목적지를 대조한다. [웹 배포 가이드](app_store_web/DEPLOY_GUIDE.md#2026-12-14-앱-연결-파일과-nginx-설정) · [API 설정](../lib/core/constants/api_constants.dart) · [앱 설정](../lib/core/constants/app_constants.dart) |

공개 HTTPS와 저장소 설정은 2026-12-14에 확인했다. 스텝 6의 앱 착수 인계에는 이 규격과 미완료 항목을 넘긴다. Phase 3 Stage 인수에는 실제 공개 조회, Stage 도메인 및 토큰 로그 확인 결과를 추가한다.

## 2. Flutter 구현 순서

| 순서 | 작업 | 완료 기준 |
| --- | --- | --- |
| 1. 링크 수신 | 앱 시작 시 초기 링크를 읽고 실행 중·백그라운드 복귀 이벤트를 구독한다. HTTPS와 카카오 입력을 같은 검증·보류 상태로 전달한다. | 동일 토큰의 최초 전달과 스트림 재전달에서 화면 한 번, 조회 한 번. 기존 인증 콜백과 알림 진입 회귀 통과. |
| 2. 로그인과 가입 복원 | `AuthWrapper`의 인증·프로필 완료 상태, `AppUpdateGate`, 초대 오버레이가 준비되면 보류 초대를 연다. | 자동 로그인·로그인·전화번호 인증을 포함한 신규 가입 뒤에 원래 초대를 한 번 복원한다. 앱 사용 중인 화면과 폼 위에 즉시 표시하고, 필수 업데이트가 있으면 업데이트 안내를 표시한다. |
| 3. 친구·그룹 수신 화면 | Riverpod에서 모의 repository를 주입한다. 조회한 유형별 확인 화면과 명시적 요청·참여 버튼을 연결한다. 만료·폐기·재시도 상태도 구현한다. | 링크 열기나 조회만으로 관계·가입·사용 횟수가 변하지 않는다. 버튼 연타에는 처리 중 요청 한 건만 허용한다. |
| 4. 발급·카카오 공유 | 기존 친구·그룹 초대 진입점에 카카오톡 선택지를 추가하고 공통 공유 서비스에 연결한다. 모의 발급 DTO와 SDK 대역으로 버튼 동작을 확인한다. | 유형별 템플릿 및 인자 선택, 공유 취소, SDK 오류, 카카오톡 미설치 시 웹 공유를 검증한다. 실제 템플릿·발급은 환경별 설정과 Phase 2 배포 후 연결한다. |
| 5. Stage 연동 | 모의 repository와 동일한 경계에 실제 Dio 어댑터를 주입한다. 인증·필드·오류 계약과 로그를 대조한 뒤 테스트 빌드로 확인한다. | Stage 친구 요청·그룹 참여, 중복·재시도·환경 격리와 양 플랫폼 기본 진입을 확인하고 Phase 5에 전달한다. |

### 링크 처리와 화면 이동

```text
플랫폼 최초 링크 / 실행 중 이벤트
 → 허용된 환경·주소·토큰 확인 → 보류 초대 (Riverpod)
 → AuthWrapper 가입 완료 + AppUpdateGate 통과 + 초대 오버레이 준비
 → 공통 초대 확인 화면 → Notifier → Repository → Dio → Phase 2
 → 친구 요청 상태 / 그룹 참여 결과 → 기존 친구·그룹 화면
```

- HTTPS는 해당 빌드의 허용 호스트와 정확히 한 개의 `/invite/{token}` 경로 세그먼트를 검사한다. 빈 값, 중첩 경로, 디코딩 오류와 구분자·제어문자는 거부한다. HTTPS 토큰은 경로에서 읽는다. 카카오 입력은 현재 환경의 정확한 scheme·host와 단일 `action=invite`, 단일 `invite_token`을 확인한다. 토큰 문자·길이의 최종 검증 규칙은 Phase 2와 맞춘다. 초대 유형과 대상은 인증 상세 응답에서 가져온다. [웹 파서](app_store_web/invite-download.js)
- HTTPS 수신은 전체 URI를 주는 `app_links`를 후보로 검증한다. 플러그인 수신을 채택하면 Flutter 기본 딥링크 전달을 플랫폼별로 끄고 기존 로그인 콜백을 회귀 검증한다. 현재 카카오 SDK 1.10.0의 초기 `receiveKakaoScheme()`과 `kakaoSchemeStream`도 후보이며, iOS `FlutterSceneDelegate`의 콜드·웜 전달과 Android 플러그인 간 이벤트 소비를 확인해 실제 수신 경로를 고정한다. 어느 수신 경로를 쓰든 화면 이동은 한곳에서 처리한다. [Flutter 딥링크](https://docs.flutter.dev/ui/navigation/deep-linking) · [app_links](https://pub.dev/packages/app_links) · [iOS Scene 설정](../ios/Runner/Info.plist)
- 전용 `InvitationOverlay`의 `Navigator`에서 `CupertinoDialogRoute`를 한 번 열고 그 안에서 조회·재시도를 처리한다. 그룹 가입 확인 후 캘린더 이동은 `AppTabNavigation.openFriends(section: FriendTabSection.groups, …)`로 연결한다. 루트 화면이 남아 있으면 `rootNavigationObserver`가 메인 탭 복귀를 감지한 뒤 목적지를 연다. [앱 진입점](../lib/main.dart) · [탭 탐색](../lib/core/navigation/main_tab_page.dart) · [업데이트 게이트](../lib/features/app_update/presentation/app_update_gate.dart)
- 복원 제안은 환경별 보류 초대 한 건이다. 로그인·가입 이전에 받은 토큰은 인증 화면을 바꿔도 유지한다. 프로세스 재시작 복원이 필요하므로 기존 `FlutterSecureStorage`를 별도 키로 재사용하고 환경과 수신 시각만 함께 저장한다. 보류 중 동일 토큰은 하나로 합치고, 다른 토큰은 다음 이동 가능 시점의 마지막 입력으로 갱신한다. 열려 있는 확인 화면과 그 요청은 해당 토큰에 고정한다. 사용자가 닫거나 처리를 마치거나 서버가 만료·폐기를 확인하면 해당 보류값을 지운다. 인증·가입을 명시적으로 중단하거나 계정이 바뀌면 이전 계정의 진행 상태와 요청을 정리한다. 저장 보존 기간은 Phase 2 만료 정책과 함께 확정한다. [인증 상태](../lib/features/auth/presentation/providers/auth_provider.dart) · [보안 저장 사용 예](../lib/core/services/token_service.dart)
- 링크 중복 방지는 환경·토큰과 현재 보류·조회·표시 상태를 기준으로 한다. 조회 재시도는 같은 화면에서 제공하며, 사용자가 나중에 같은 메시지를 다시 열면 서버의 현재 상태를 표시한다. 화면 dispose·로그아웃·계정 전환에서는 `AccountRequestScope`를 취소하고 늦은 응답과 기존 화면 이동 예약을 폐기한다. [요청 범위](../lib/core/network/account_request_scope.dart)

## 3. 화면과 상태

| 흐름 | 연결할 화면과 동작 |
| --- | --- |
| 친구 발송 | `FriendListPage`의 친구 추가 메뉴에서 ‘전화번호로 친구 찾기’로 기존 `AddFriendModal`을 열고, ‘카카오톡으로 친구 초대’에서 링크를 발급한다. [친구 목록](../lib/features/friend/presentation/pages/friend_list_page.dart) · [친구 추가 시트](../lib/features/friend/presentation/widgets/add_friend_modal.dart) |
| 친구 수신 | 인증 후 이름·프로필 사진·관계 상태를 표시한다. 요청 가능하면 `친구 요청 보내기`, 이미 보냈으면 대기, 받은 요청이 있으면 기존 알림 화면, 기존 친구면 기존 친구 화면으로 연결한다. 본인·탈퇴·차단은 처리 불가 안내를 보여준다. 요청 성공 후 보낸 요청 목록을 갱신하고, 상대가 수락하면 기존 친구 관계 생성 흐름이 동작한다. [친구 요청 상태](../lib/features/friend/presentation/providers/friend_provider.dart) · [DB 관계](../schema.drawio) |
| 그룹 발송 | `GroupManagementPage`의 기존 `OWNER`·`ADMIN` 초대 메뉴에 카카오톡 방식을 추가한다. 친구 목록에서 고르는 방식은 `GroupInvitePage`로 연결하며, 링크 생성 권한은 서버가 검증한다. 실제 그룹 단계 플래그를 따르는 화면에만 연결한다. [그룹 관리](../lib/features/group/presentation/pages/group_management_page.dart) · [서버 권한 규칙](../../shift_calendar_server/src/services/groupService.ts) |
| 그룹 수신 | 상세 응답이 제공한 그룹명·초대자·인원과 허용된 요약을 보여준다. `그룹 참여하기` 후 가입이 확인되면 그룹 목록·상세를 갱신하고 해당 캘린더를 연다. 이미 가입했다면 기존 캘린더로 안내한다. 승인 대기는 Phase 2 정책·응답이 지원할 경우 표시한다. 기존 계정 지정 초대는 수신자가 수락하면 가입하는 별도 계약이다. 최대 인원·사용 횟수·그룹 삭제·권한 상실은 서버 판정을 표시한다. 가입 전에는 그룹 일정과 구성원 개인정보의 조회를 건너뛴다. [기존 그룹 라우트](../../shift_calendar_server/src/routes/groupRoutes.ts) · [그룹 상태](../lib/features/group/application/group_providers.dart) |
| 공통 오류 | 조회 및 제출 중 `CupertinoActivityIndicator`를 사용하고 처리 버튼을 잠근다. 만료는 새 링크 요청, 폐기·미등록·소진은 사용 불가, 일시 장애는 같은 화면의 다시 시도, `429`는 `Retry-After`가 제공되면 해당 대기 후 재시도를 제공한다. 제출 결과를 받지 못했다면 현재 상태를 재조회한 뒤 다시 제출할 수 있게 한다. 서버 원문 대신 오류 코드에 대응하는 화면 문구를 쓴다. [공용 오류 변환](../lib/core/network/api_error_handler.dart) |

화면은 `AppTheme.of(context)`, 공용 여백과 최소 버튼 크기를 사용한다. 탭 선택·포커스 등은 화면에서, 초대 유형·자격·조회·발급·제출 결과는 Notifier에서 관리한다. 친구 일정의 공개 범위는 기존 친구 관계와 `can_view`·레벨 조건을 따른다. [앱 테마](../lib/core/theme/app_theme.dart) · [공개 범위 흐름](../visibility_flow.drawio) · [DB 기준](../AGENTS.md)

## 4. Phase 2 계약과 공유 서비스

- **계약 인수** — Phase 2에서 인증이 필요한 생성·상세 조회·그룹 수락, 초대 기반 친구 요청의 메서드·경로·DTO, 토큰 생성 형식, 응답 오류·`Retry-After`, 그룹 참여 결과, 중복 수락과 결과 미확인 재시도의 계약을 받는다. 기획서의 `/invitations/:token`과 `/:token/accept`는 제안이다. 인증 요청에서 토큰을 본문으로 보낼 수 있는 고정 경로를 서버와 검토한다. 경로 토큰 계약을 채택하면 Flutter·Nginx·Express에서 경로 마스킹을 데이터 연결 전에 검증한다. [Dio 요청 로그](../lib/core/network/api_client.dart) · [Express 요청 로그](../../shift_calendar_server/src/index.ts)
- **친구 요청 호환성** — 현재 Flutter DTO와 서버의 `POST /friend-requests`는 기획서의 `target_user_id` 대신 `addressee_user_id`를 사용한다. Phase 2 인수에서 기존 요청에 `invite_token`을 선택적으로 추가하는 계약과 대상 일치 검증 방식을 확정한다. 일반 검색 요청은 현재 DTO를 유지한다. 초대 링크의 유효성 검사·사용 이력·요청 생성의 원자성 및 그룹 정원·가입의 중복 방지는 서버 인수 항목이다. [친구 요청 서비스](../lib/features/friend/data/services/friend_service.dart) · [Express 요청 검증](../../shift_calendar_server/src/routes/friendRoutes.ts)
- **카카오 공유** — 현재 로그인 SDK의 초기화와 환경별 키를 재사용한다. 잠긴 SDK 1.10.0과 호환되는 `kakao_flutter_sdk_share`를 의존성 해석 및 양 플랫폼 빌드로 확인한다. 유형과 환경에 맞는 콘솔 템플릿 ID에 서버가 반환한 초대자 이름·토큰, 그룹이면 그룹 이름을 전달한다. `shareCustom()` 또는 웹 공유 `makeCustomUrl()`을 사용하고, 취소는 조용히 닫고 실행 실패는 재시도를 안내한다. 공유 화면이 열린 시점은 `kakao_share_requested`로 기록한다. 실제 전송 완료 집계는 웹훅을 채택할 때 검증한다. [카카오 Flutter 공유](https://developers.kakao.com/docs/ko/kakaotalk-share/flutter-link) · [패키지 1.10.0](https://pub.dev/packages/kakao_flutter_sdk_share/versions/1.10.0) · [잠금 파일](../pubspec.lock)
- **운영 로그 보호** — 빌드·분석·크래시·Dio·네이티브 및 SDK 오류에 링크·토큰·요청/응답 본문을 남기지 않는다. 이벤트·플랫폼·환경·오류 코드·서버 요청 ID와 발급 후 확인된 초대 ID로 추적한다. Phase 3에서 HTTP 리다이렉트와 경로 정규화 요청의 Nginx 토큰 기록을 재현했다. 운영 초대 발송 전 고정 경로 로그를 실제 vhost에 적용하고, 합성 값으로 Nginx access/error 파일·Express·Alloy/Loki·앱 로그를 확인한다. [스텝 5 로그 결과](KAKAO_INVITE_WEB_STEP5.md) · [로그 보호 결정](DECISIONS.md#adr-0160--웹-vhost에서-초대-경로를-고정-경로명으로-기록한다)

## 5. 파일 배치, 검증, 롤백

| 구현 예정 위치 | 역할·의존성·사용 예 |
| --- | --- |
| `lib/core/navigation/` 및 `lib/main.dart` | 플랫폼 링크 수신 어댑터와 앱 수명 구독을 두고, 앱 상태가 준비되면 초대 확인 화면을 연다. 기존 인증·업데이트·알림 탐색을 사용한다. |
| `lib/features/invitation/domain/`, `application/` | 친구·그룹 요약과 처리 결과, repository 인터페이스, 보류·조회·발급·제출 Notifier를 둔다. 모의 repository를 주입해 가입 전후 같은 초대를 이어가는 데 사용한다. |
| `lib/features/invitation/data/`, `presentation/` | data는 DTO·Dio·보안 저장·카카오 SDK를, presentation은 기존 Cupertino 테마를 사용한다. 링크 상세 응답을 도메인 상태로 변환해 프로필이나 그룹 확인 화면에 표시한다. |
| `lib/features/{friend,group}/presentation/` | 초대 방법 선택을 기존 진입점에 연결한다. 기존 친구 요청·그룹 초대·탭과 목록 갱신을 재사용한다. |
| `test/features/invitation/` 및 기존 탐색·인증 테스트 | 합성 URI, 모의 repository, 모의 SDK로 중복 이벤트·가입 복원·권한·재시도를 검증한다. 실제 파일을 만들 때 역할·의존성·사용 예를 컨텍스트에 기록한다. |

- **모의 인수** — 허용 URI와 경계 입력, 초기+스트림 중복, 다른 환경, 로그인 실패 후 재시도·신규 가입·가입 취소·앱 재시작, 업데이트 게이트와 모달, 계정 전환 중 지연 응답을 다룬다. 친구·그룹 전체 상태, 빠른 중복 탭, 라이트·다크 및 작은 화면, 기존 카카오 로그인·친구 요청·그룹 지정 초대·알림을 테스트한다. 변경 Dart 포맷, `flutter analyze`, 관련 테스트와 전체 테스트를 실행한다. 테스트용 Flutter 빌드는 기존 Stage 키 설정을 사용한다.
- **Stage 실기기 인수** — iPhone과 실제 배포 서명으로 설치 경로를 확인할 수 있는 갤럭시에서 콜드·웜·백그라운드, 카카오·Safari/Chrome, 설치·미설치·설치 뒤 메시지 재클릭을 검증한다. Android는 `adb shell pm get-app-links com.hspark.shiftmate`, iOS는 서명된 entitlement와 AASA 반영을 확인한다. Stage 발급·조회·요청·가입, 단체방 다중 사용, 환경 교차·정원·폐기·요청 제한, 토큰 로그 미검출 결과를 Phase 5 기록에 넘긴다. 운영 서명 QA 빌드도 실제 API 환경을 먼저 확인한다.
- **활성화와 롤백 제안** — 앱 초대 진입·공유를 묶는 기본 비활성 옵션으로 기존 앱 경로를 보호한다. 모의 응답은 테스트와 명시적 로컬 개발 설정에서만 주입한다. Stage API와 기능 검증을 마친 빌드에서 켜고, 운영 발송은 웹·API·템플릿·로그 인수 후 시작한다. 출시 뒤 장애가 발생하면 신규 발급과 운영 템플릿 전환을 중지하고, 검증된 안내 페이지를 유지한 뒤 비활성 빌드 또는 이전 동작으로 복원한다. 빌드 옵션 전환에는 새 바이너리가 필요하다. [웹 롤백](KAKAO_INVITE_WEB_INFRA_PLAN.md#운영-배포와-롤백)

## 6. 모의 구현과 실행

2026-12-15 기준 구현 순서 1~4를 Debug에서 검증할 수 있다. `app_links` 7.0.0의 Android URI 원문 로그를 확인해 외부 링크 플러그인 대신 초대 전용 네이티브 채널을 선택했다. `kakao_flutter_sdk_share`는 기존 인증 SDK와 같은 1.10.0을 사용한다. [ADR-0162](DECISIONS.md#adr-0162--초대-링크를-플랫폼-진입점에서-공통-flutter-흐름으로-전달한다)

| 코드 | 역할·의존성·사용 예 |
| --- | --- |
| [Android Activity](../android/app/src/main/kotlin/com/hspark/shiftmate/ShiftMateFlutterActivity.kt), [iOS AppDelegate](../ios/Runner/AppDelegate.swift), [invitation_links.dart](../lib/features/invitation/data/invitation_links.dart) | Android `ACTION_VIEW`, iOS Scene의 최초·추가 링크를 각각 한 건 보류한다. Flutter는 `shiftmate/invitation_links`로 링크를 꺼내고 HTTPS 경로 또는 환경별 카카오 scheme을 검증한다. 원문을 로그에 출력하는 코드 없이 채널을 연결한다. |
| [invitation.dart](../lib/features/invitation/domain/invitation.dart), [mock_invitation_repository.dart](../lib/features/invitation/data/mock_invitation_repository.dart) | 공통 상세 모델·오류·발급·수락 인터페이스를 정의한다. `sm-mock-group-approval`로 가입 승인 대기 상태를 확인한다. 모의 요청·가입 상태는 프로세스 메모리에서 재현한다. |
| [invitation_inbox.dart](../lib/features/invitation/application/invitation_inbox.dart), [invitation_store.dart](../lib/features/invitation/data/invitation_store.dart) | 인증 상태와 계정 경계를 판단해 `FlutterSecureStorage`의 `stage_mock_pending_invite_v1`에 토큰·수신 시각·귀속 계정을 보류한다. 로그인 전 받은 `sm-mock-friend`를 같은 기기에서 24시간 안에 복원한다. 완료·폐기·만료 확인 및 계정 변경 뒤 보류값을 정리한다. |
| [invitation_review_controller.dart](../lib/features/invitation/application/invitation_review_controller.dart), [invitation_review_page.dart](../lib/features/invitation/presentation/invitation_review_page.dart) | 화면 수명의 `AccountRequestScope`와 repository로 조회·제출·재시도 상태를 관리한다. 친구 요청·그룹 참여 버튼과 일시 오류·만료 등 상태를 공용 Cupertino 컴포넌트로 표시한다. |
| [kakao_invitation_share.dart](../lib/features/invitation/data/kakao_invitation_share.dart), [invitation_share_sheet.dart](../lib/features/invitation/presentation/invitation_share_sheet.dart) | 친구·그룹 메뉴에서 발급을 시작하고 템플릿 ID와 인자를 SDK 어댑터에 전달한다. 모의 빌드에서는 SDK 대역으로 결과를 표시한다. 실제 어댑터는 환경별 `KAKAO_FRIEND_INVITE_TEMPLATE_ID[_STAGE]`, `KAKAO_GROUP_INVITE_TEMPLATE_ID[_STAGE]`가 주어졌을 때 카카오톡 실행 또는 웹 공유를 선택한다. |
| [초대 단위 테스트](../test/features/invitation/invitation_test.dart), [실제 앱 진입 위젯 테스트](../test/core/navigation/main_tab_page_test.dart) | 링크 형식, 보안 저장 복원과 계정 경계, 요청 중복과 카카오 웹 공유를 모의한다. `ShiftMateApp`으로 가입 완료·열린 화면 보존·친구 요청·그룹 승인 대기·공유 메뉴를 확인한다. |

```sh
flutter run --debug --flavor direct --dart-define-from-file=.env --dart-define=INVITATION_MOCK_ENABLED=true
adb shell am start -a android.intent.action.VIEW -d 'https://www.shiftmate.co.kr/invite/sm-mock-friend' com.hspark.shiftmate
```

iOS Debug 빌드의 Flutter 실행 명령에서는 `--flavor direct`를 뺀다. 가상 예시는 `sm-mock-friend`, `sm-mock-group`, `sm-mock-group-approval`, `sm-mock-expired`, `sm-mock-revoked`, `sm-mock-temporary`, `sm-mock-rate-limit`을 사용한다. Android 명령은 앱 진입을 직접 확인하는 데 사용한다. 운영 연결 검증은 브라우저 또는 카카오톡에서 메시지를 탭해 수행한다.

VS Code에서는 iPhone을 선택하고 `ShiftMate (iOS debug invitation mock)`으로 새로 시작한다. 이 구성은 iOS Debug의 `.env`와 Xcode 산출 경로를 사용하고 `INVITATION_MOCK_ENABLED=true`를 추가한다. 실행 중 컴파일 옵션을 바꾸려면 디버그 세션을 종료하고 이 구성으로 다시 빌드한다. 친구 탭 오른쪽 상단의 친구 추가 아이콘에서 `카카오톡으로 친구 초대`를 선택하면 `모의 공유를 확인했어요.`가 표시된다. 그룹 소유자·관리자는 참가 인원이 20명 미만인 그룹의 정보 화면에서 `친구 초대 → 카카오톡으로 그룹 초대`를 연다. [VS Code 실행 구성](../.vscode/launch.json)

## 7. Stage 초대 API 연결

Stage OpenAPI가 `/invitations`, `/invitations/resolve`, `/invitations/accept`를 제공한다. Flutter는 기존 인증 Dio를 사용한다. 가입 완료 계정에 서버의 초대 기능이 활성화돼 있어야 한다. [Stage OpenAPI](https://stage-api.shiftmate.co.kr/api-docs/openapi.json) · [Express 계약](../../shift_calendar_server/_docs/INVITATION_LINKS_GUIDE.md)

| 앱 동작 | HTTP 요청과 응답 |
| --- | --- |
| 카카오톡으로 친구 초대 | `POST /invitations`에 `{"invite_type":"FRIEND_INVITE"}`를 보내고 응답의 `invite_token`과 `inviter_name`을 Stage 친구 공유 템플릿에 전달한다. |
| 카카오톡으로 그룹 초대 | 같은 경로에 `GROUP_INVITE`와 `group_id`를 보내고 템플릿에 `group_name`도 전달한다. |
| 받은 메시지의 앱 열기 | `POST /invitations/resolve`에 본문으로 `invite_token`을 보내고 사용자 확인 화면을 표시한다. |
| 친구 요청 또는 그룹 참여 | 친구는 기존 `POST /friend-requests`에 `addressee_user_id`와 `invite_token`을 보낸다. 그룹은 `POST /invitations/accept`를 사용하고, 이미 받은 지정 초대가 있으면 기존 받은 그룹 초대 화면을 연다. |

- [기본 iOS Debug 구성](../.vscode/launch.json)인 `ShiftMate (iOS debug)`로 실행하면 Stage 초대를 사용할 수 있다. CLI에서는 `flutter run --debug --dart-define-from-file=.env`를 실행한다. Android direct는 `--flavor direct`를 추가한다.
- `.env`에서 `KAKAO_FRIEND_INVITE_TEMPLATE_ID_STAGE`에 Stage 카카오 앱의 사용자 정의 친구 템플릿 ID를 설정한다. 그룹 공유에도 `KAKAO_GROUP_INVITE_TEMPLATE_ID_STAGE`를 설정한다. 친구 템플릿 인자는 `inviter_name`, `invite_token`이며 그룹에는 `group_name`을 더한다. 앱 실행 링크 인자는 `action=invite`와 템플릿의 `invite_token`을 사용한다. 환경과 대상 지정은 [카카오 Flutter 공유 문서](https://developers.kakao.com/docs/ko/kakaotalk-share/flutter-link)를 확인한다.
- 2026-12-15 콘솔 기준 친구 초대 Stage 템플릿은 앱 `1547615`의 `139989`다. 앱 `1362721`의 `139949`를 Stage에서 사용하면 초대 발급은 성공하지만 카카오의 템플릿 검증이 HTTP 400을 반환한다. 템플릿 ID는 컴파일 시 읽으므로 값을 바꾼 뒤 디버그 실행을 종료하고 다시 빌드한다. [Stage 메시지 템플릿](https://developers.kakao.com/tool/template-builder/app/1547615/template)
- [API repository](../lib/features/invitation/data/api_invitation_repository.dart)는 `Dio`, `AccountRequestScope`, [초대 도메인](../lib/features/invitation/domain/invitation.dart)에 의존한다. 호출 예는 `create(const InvitationShareTarget.friend(), scope)`다. [수신 상태](../lib/features/invitation/application/invitation_inbox.dart)가 Stage 토큰 형식과 별도 보안 저장 키를 적용한다.
- [API repository 테스트](../test/features/invitation/api_invitation_repository_test.dart)는 Flutter test·Dio 모의 전송 계층으로 요청 본문, 계정 범위, 응답 변환을 검사한다. 루트에서 `flutter test --no-pub test/features/invitation/api_invitation_repository_test.dart`로 기본 Stage를 검증한다. `--dart-define=USE_LOCAL_API=true`를 추가하면 로컬 API 선택을 검증한다.
- 로컬 API 주소를 선택한 Debug에서는 실제 공유가 비활성화된다. `INVITATION_MOCK_ENABLED=true`는 모의 공유를 선택한다. 카카오톡 실기기 발송과 공유 링크의 HTTPS 설치·재진입 인수는 Stage 템플릿 및 플랫폼 연결이 준비된 뒤 확인한다.

## 8. 친구 초대 중앙 모달

- [친구 추가 모달](../lib/features/friend/presentation/widgets/add_friend_modal.dart)의 `FriendModalHeader`, `FriendModalProfile`, `FriendModalPrimaryButton`이 Cupertino, `AppTheme`, `ProfileImage`를 사용해 제목과 닫기, 프로필과 관계 상태, 주요 버튼을 공용으로 그린다. `AddFriendModal`은 검색 결과의 이메일까지 전달한다. 초대 확인은 `FriendModalProfile(name: details.name, image_url: details.image_url, phone_last4: details.phone_last4, status: ...)`를 사용한다. 전화번호 끝 4자리는 인증된 서버 응답의 `friend.phone_last4`에서 읽고 작은 보조 글씨로 표시한다. 이전 서버처럼 이 필드가 없는 응답도 처리한다.
- [초대 확인](../lib/features/invitation/presentation/invitation_review_page.dart)은 중앙 카드에 공용 위젯을 넣고, 캘린더나 받은 요청으로 이동할 때 `InvitationDetails`를 초대 route의 결과로 반환한다. Debug 모의 링크 `https://www.shiftmate.co.kr/invite/sm-mock-friend-existing`로 이미 친구인 상태를 재현할 수 있다. 실제 연결 모드의 `친구 캘린더 열기`는 친구 탭에서 해당 친구의 캘린더를 연다. 친구 목록에 상대가 없으면 친구 목록으로 이동한다.
- [탭 위젯 테스트](../test/core/navigation/main_tab_page_test.dart)는 Dio에 `ALREADY_FRIENDS` 응답을 주입해 320×568dp 라이트와 667×375dp 다크의 중앙 좌표, 배경 화면 유지, 친구 캘린더 이동과 별도 친구 요청이 발생하지 않는지를 검증한다. `NAV_RENDER_OUTPUT`을 지정하면 두 화면의 PNG를 생성한다. [검증 및 롤백](WORKLOG.md#2026-12-15-카카오톡-친구-초대-중앙-모달)

## 9. 그룹 초대 중앙 모달

- [초대 확인](../lib/features/invitation/presentation/invitation_review_page.dart)은 기존 `CupertinoDialogRoute`의 중앙 카드와 `FriendModalHeader`, `FriendModalPrimaryButton`을 그룹 초대에도 사용한다. `_GroupInvitationSummary`는 `InvitationDetails`의 그룹 이름, 초대한 사람, 인원과 설명을 중앙에 배치한다. 참여 또는 기존 가입을 확인하면 [탭 탐색](../lib/core/navigation/main_tab_page.dart)의 그룹 캘린더 경로를 사용한다.
- Debug 모의 링크 `https://www.shiftmate.co.kr/invite/sm-mock-group-approval`에서 `그룹 참여하기`를 누르면 카드 안에서 승인 대기를 확인할 수 있다. [탭 위젯 테스트](../test/core/navigation/main_tab_page_test.dart)는 375×667dp와 667×375dp의 팝업 위치와 승인 대기 및 닫기를 확인한다. `NAV_RENDER_OUTPUT`을 지정하면 그룹 카드의 세로·가로 미리보기를 생성한다. [검증과 롤백](WORKLOG.md#2026-12-15-카카오톡-그룹-초대-중앙-모달)

## 10. 초대 오버레이

- [invitation_overlay.dart](../lib/features/invitation/presentation/invitation_overlay.dart)의 `InvitationOverlay`는 앱 Navigator 위에 초대 전용 Navigator를 올리고, 열려 있는 동안 아래 화면의 입력 포커스와 접근성 탐색을 제한한다. Flutter Cupertino 위젯과 `InvitationDetails`에 의존한다. `ShiftMateApp`은 초대 기능이 활성화된 빌드에서 `AppUpdateGate(child: InvitationOverlay(key: ..., child: child))`로 연결하고, 시스템 뒤로가기를 호스트에 전달한다.
- [탭 탐색](../lib/core/navigation/main_tab_page.dart)은 `InvitationOverlay.maybeOf(context)`로 호스트의 준비 상태를 확인한다. 계정 범위의 초대를 확보한 뒤 `overlay.show(route)`를 호출하며, 후속 목적지는 메인 탭이 보일 때 처리한다.
- [탭 위젯 테스트](../test/core/navigation/main_tab_page_test.dart)는 그룹 정보 위 친구·그룹 초대, X와 시스템 뒤로가기, 작성 내용 보존, 아래 저장 중 대화상자와 폼의 종료, 기존 루트 화면 종료 후 초대 목적지 이동을 검증한다. `flutter test --no-pub --dart-define=GROUP_API_ENABLED=true --dart-define=KAKAO_NATIVE_APP_KEY_STAGE=test-stage-key test/core/navigation/main_tab_page_test.dart`로 실행한다. [작업 로그](WORKLOG.md#2026-12-15-친구그룹-초대를-별도-오버레이에서-표시)

## 11. 운영 활성화

Profile·Release는 센터 API와 `KAKAO_NATIVE_APP_KEY`, `KAKAO_FRIEND_INVITE_TEMPLATE_ID`, `KAKAO_GROUP_INVITE_TEMPLATE_ID`를 사용한다. 친구 초대 버튼은 친구 추가 메뉴에, 그룹 초대 버튼은 그룹 기능을 사용하는 그룹 소유자·관리자의 기존 초대 메뉴에 표시된다. 유형별 양의 정수 템플릿 ID가 필요하다. 링크 수신은 `production_pending_invite_v1`에 저장하고 로그인·가입 완료와 업데이트 검사 후 재개한다. [앱 아키텍처 결정](DECISIONS.md#adr-0167--운영-앱의-초대-요청을-센터-플래그로-제어한다)

1. 센터 DB에서 `migrations/add_invitation_links.sql` 적용 여부를 확인하고 `INVITATION_PUBLIC_ORIGIN=https://www.shiftmate.co.kr`과 운영 카카오 링크 스킴을 확인한다. `INVITATION_LINKS_ENABLED=true`로 배포한 뒤 readiness와 가입 완료 계정의 발급 HTTP 201을 확인한다. [서버 설정과 마이그레이션](../../shift_calendar_server/_docs/INVITATION_LINKS_GUIDE.md#db와-운영)
2. 이미 공개된 1.4.0 바이너리 이후의 초대 구현을 포함해 양쪽 앱을 새로 배포한다. 빌드 환경에서 운영 카카오 키·템플릿, 그룹 기능 옵션을 확인하고, 실제 배포 서명은 두 공개 앱 연결 파일과 대조한다. [기존 출시 기록](releases/1.4.0.md) · [릴리스 검증 기록](WORKLOG.md#2026-12-20-카카오톡-초대-운영-활성화-점검)
3. Android와 iOS에서 각각 친구와 그룹 메시지를 보내고 상대 계정이 받았는지 확인한다. 앱 종료 상태의 메시지 클릭, 실행 중의 재진입, 로그인 전 수신과 가입 완료 후 복원, 친구 요청과 그룹 참여, 미설치 사용자의 설치 안내를 확인한다. 현재 운영 템플릿을 검증한 결과 iOS 앱 실행 스킴은 포함됐고 Android는 HTTPS 경로를 사용한다. 따라서 Android는 실제 카카오톡에서 HTTPS 버튼의 앱 진입까지 확인해야 한다. [운영 웹 연결](app_store_web/DEPLOY_GUIDE.md#2026-12-20-운영-초대-안내-연결)

센터 플래그를 `false`로 되돌리면 발급·조회·처리가 중단된다. 앱에서는 사용 불가 안내를 표시하며, 기존 전화번호 검색과 계정 지정 그룹 초대를 사용할 수 있다.

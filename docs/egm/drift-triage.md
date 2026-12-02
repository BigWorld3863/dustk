# DUSTK 드리프트 검토 및 후속 작업

2026년 12월 1일 작업트리에서 11월 29일 보고서의 30개 제목과 지적 35개를 현재 README와 소스에 대조했다. 이전 지적은 모두 문서에 반영돼 있었다. 우선 검토한 README 5개에서 추가로 찾은 설명 차이는 이번 단계에서 정정했다. [11월 29일 보고서](../../2026-11-29_DRIFT_REPORT.md) · [12월 1일 재검토 보고서](../../2026-12-01_DRIFT_REPORT.md)

## 이번 단계에서 갱신한 README

| 문서 | 정정 내용과 코드 근거 |
| --- | --- |
| [루트 README](../../README.md#firebase-로컬-개발) | 내보내기 메타데이터가 있을 때만 기존 에뮬레이터 데이터를 가져오는 조건을 추가했다. [시작 스크립트](../../tool/start-firebase.ps1#L9-L16) |
| [데이터 README](../../lib/data/README.md#invariants) | 저장된 문서의 빈 PM 필드와 문서 누락을 구분했다. 명시적으로 `ok`인 필드도 농도가 빠져 있으면 현재 구현에서 유효한 `0`으로 처리됨을 추가했다. [문서와 PM 변환](../../lib/data/air_quality_repository.dart#L93-L137) |
| [화면 README](../../lib/screens/README.md#invariants) | 구독 오류에서는 현재 `_liveReading`을 사용하고 이 값이 `null`이면 `NO SIGNAL`을 선택한다는 조건을 명시했다. [구독 오류 분기](../../lib/screens/dust_dashboard_screen.dart#L356-L382) |
| [수집 함수 README](../../functions/src/README.md#side-effects) | 예약 건너뛰기 판정에 현재 수집 상태를 사용한다는 점, 오류 처리에 포함되는 작업과 이미 커밋한 배치의 효과를 명시했다. [완료 확인](../../functions/src/index.ts#L724-L765) · [처리 범위](../../functions/src/index.ts#L177-L193) · [오류 처리](../../functions/src/index.ts#L255-L296) · [배치 커밋](../../functions/src/index.ts#L797-L815) |

## 11월 29일 보고서 제목별 결과

`반영 확인`은 기존 지적을 문서에서 닫았다는 뜻이다. 이어서 검증할 동작과 배포 조건은 마지막 열에 연결했다.

| 기존 보고서 제목 | 반영 상태와 코드 근거 | 남은 작업 |
| --- | --- | --- |
| [README.md](../../README.md) | 반영 확인. 읽은 첫 문서의 PM 상태가 무효일 때만 두 번째 측정소를 조회한다. Firebase 초기화 후 오프라인 부팅은 캐시 접근 전에 실패한다. 위젯은 Android에서 등록하고 Linux 네이티브는 Firebase 옵션 선택에 실패한다. [측정소 대체](../../lib/data/air_quality_repository.dart#L44-L67) · [부팅](../../lib/screens/boot_sequence_screen.dart#L127-L155) · [Android 등록](../../lib/data/home_widget_background_refresh.dart#L30-L43) · [플랫폼 분기](../../lib/firebase_options.dart#L19-L40) | PR 4·5에서 대체·오프라인 정책을 검증한다. Linux는 지원 대상으로 정해질 때 검증한다. |
| [android/README.md](../../android/README.md) | 반영 확인. Gradle의 루트 `clean`은 저장소의 공용 `build/` 경로를 지운다. [빌드와 정리](../../android/build.gradle.kts#L8-L24) | — |
| [android/app/README.md](../../android/app/README.md) | 반영 확인. `release` 빌드에서 디버그 서명 구성을 선택한다. [릴리스 서명](../../android/app/build.gradle.kts#L36-L41) | Android 배포 준비에서 릴리스 서명을 확인한다. |
| [android/app/src/README.md](../../android/app/src/README.md) | 반영 확인. 공용 매니페스트가 인터넷 권한을 선언한다. [공용 권한](../../android/app/src/main/AndroidManifest.xml#L1-L5) | — |
| [android/app/src/main/README.md](../../android/app/src/main/README.md) | 반영 확인. Android의 1시간 위젯 갱신 요청과 Dart의 30분 서버 조회 요청을 구분한다. [Android 설정](../../android/app/src/main/res/xml/dustk_home_widget.xml#L1-L13) · [Workmanager 등록](../../lib/data/home_widget_background_refresh.dart#L30-L43) | PR 7 위젯 갱신 검증. |
| [android/app/src/main/kotlin/README.md](../../android/app/src/main/kotlin/README.md) | 차이 없음. 매니페스트가 Kotlin 진입점과 제공자를 등록한다. [매니페스트](../../android/app/src/main/AndroidManifest.xml) | — |
| [android/app/src/main/kotlin/com/README.md](../../android/app/src/main/kotlin/com/README.md) | 차이 없음. `com` 아래에 앱 패키지가 있다. [Kotlin 패키지](../../android/app/src/main/kotlin/com/example/dustk/MainActivity.kt#L1) | — |
| [android/app/src/main/kotlin/com/example/README.md](../../android/app/src/main/kotlin/com/example/README.md) | 차이 없음. `com.example.dustk`가 모듈 네임스페이스다. [Android 모듈 설정](../../android/app/build.gradle.kts#L8-L20) | — |
| [android/app/src/main/kotlin/com/example/dustk/README.md](../../android/app/src/main/kotlin/com/example/dustk/README.md) | 반영 확인. 일반 레이아웃은 시각을 줄여 표시한다. `syncStatus`만 갱신되면 이전 수치와 시각이 계속 표시된다. [Kotlin 렌더러](../../android/app/src/main/kotlin/com/example/dustk/DustkHomeWidgetProvider.kt#L67-L115) · [Dart 상태 저장](../../lib/data/home_widget_sync.dart#L86-L98) | PR 7에서 오래된 관측값과 갱신 실패를 어떻게 표시할지 결정한다. |
| [functions/README.md](../../functions/README.md) | 반영 확인. `lib/index.js`가 런타임 진입점이고 `serve`는 Functions·Firestore·Pub/Sub를 `demo-dustk`에서 시작한다. [패키지 스크립트](../../functions/package.json#L3-L16) · [컴파일 경로](../../functions/tsconfig.json#L7-L16) | PR 1에서 빌드·린트를, PR 2에서 로컬 통합 검증을 연결한다. |
| [functions/src/README.md](../../functions/src/README.md) | 반영 확인. 첫 페이지 1,000건과 기존 측정소 유지, 80%·수동·마지막 예약 확정, 중복 집계와 기록 생략, 오염물질 상태 변환, 성공·오류 응답을 설명한다. [조회와 확정](../../functions/src/index.ts#L177-L346) · [중복 제거](../../functions/src/index.ts#L425-L438) · [기록 조건](../../functions/src/index.ts#L618-L678) · [오염물질 문서](../../functions/src/index.ts#L502-L576) · [요청과 상태 변환](../../functions/src/index.ts#L768-L878) · [함수 응답](../../functions/src/index.ts#L125-L175) | PR 6에서 합성 응답으로 확정·재호출·실패 경계를 고정한다. |
| [ios/README.md](../../ios/README.md) | 반영 확인. 최소 iOS `13.0`과 Runner 번들 ID `com.example.dustk`가 Xcode 설정과 일치한다. [Runner 빌드 설정](../../ios/Runner.xcodeproj/project.pbxproj#L345-L379) | iOS 배포 준비에서 서명과 대상 기기를 확인한다. |
| [ios/Runner/README.md](../../ios/Runner/README.md) | 반영 확인. iPad에는 iPhone보다 거꾸로 세로 방향이 추가로 허용된다. [화면 방향](../../ios/Runner/Info.plist#L58-L70) | iOS가 검증 대상일 때 두 기기 유형에서 확인한다. |
| [lib/README.md](../../lib/README.md) | 차이 없음. 초기화 순서와 플랫폼 설정이 일치한다. [앱 진입점](../../lib/main.dart#L7-L12) · [Firebase 옵션](../../lib/firebase_options.dart#L19-L40) | — |
| [lib/app/README.md](../../lib/app/README.md) | 차이 없음. 기본 앱과 이름 있는 에뮬레이터 앱의 초기화 방식이 일치한다. [Firebase 초기화](../../lib/app/firebase_bootstrap.dart#L7-L42) | PR 2에서 로컬 앱의 연결을 확인한다. |
| [lib/data/README.md](../../lib/data/README.md) | 반영 확인. 두 측정소의 예외 전파, PM과 측정소 필드 기본값, 현지 시각 기준 캐시 인터페이스, 위치·빈 목록 실패, 위젯 작업의 `true` 반환과 플랫폼 오류 처리를 설명한다. [대체 조회](../../lib/data/air_quality_repository.dart#L44-L67) · [관측 변환](../../lib/data/air_quality_repository.dart#L93-L137) · [시각 계산](../../lib/data/air_quality_cache_store.dart#L11-L133) · [목록 검사](../../lib/data/station_locator.dart#L40-L51) · [권한 검사](../../lib/data/station_locator.dart#L101-L116) · [위젯 작업](../../lib/data/home_widget_background_refresh.dart#L50-L79) · [위젯 플랫폼 호출](../../lib/data/home_widget_sync.dart#L77-L98) | PR 3 PM 누락값, PR 4·5 대체·캐시 사용, PR 7 위젯 상태 검증. |
| [lib/models/README.md](../../lib/models/README.md) | 반영 확인. `DustReading`의 상태 기본값과 우선순위에 없는 상태의 라벨 처리까지 설명한다. [생성 기본값](../../lib/models/dust_reading.dart#L3-L32) · [상태와 표시](../../lib/models/dust_reading.dart#L82-L119) | PR 3에서 기존 오류 라벨을 회귀 검증한다. |
| [lib/screens/README.md](../../lib/screens/README.md) | 반영 확인. 구독과 수동 보정 오류를 구분한다. 스크롤 상단의 아래 방향 입력, 기준값 `64`, 포인터 취소 경로가 설명돼 있다. [보정 오류](../../lib/screens/dust_dashboard_screen.dart#L188-L205) · [구독 오류](../../lib/screens/dust_dashboard_screen.dart#L356-L382) · [당김 입력](../../lib/screens/dust_dashboard_screen.dart#L867-L935) | PR 4·5에서 실패 입력별 부팅과 수동 갱신 결과를 확인한다. |
| [lib/theme/README.md](../../lib/theme/README.md) | 차이 없음. 등급별 색상과 명도 변형이 일치한다. [테마 구현](../../lib/theme/terminal_theme.dart#L15-L31) | — |
| [lib/widgets/README.md](../../lib/widgets/README.md) | 반영 확인. 사용자 지정 모드에서만 편집기를 열고, 숫자 입력을 네 자리로 제한하며, 슬라이더는 인접 기준값의 제한을 받는다. [편집기 표시](../../lib/widgets/dashboard_sections.dart#L850-L875) · [슬라이더 범위](../../lib/widgets/dashboard_sections.dart#L1139-L1160) · [텍스트 입력](../../lib/widgets/dashboard_sections.dart#L1200-L1217) | — |
| [linux/README.md](../../linux/README.md) | 반영 확인. 중간 실행 파일과 번들 교체 동작, 네이티브 Firebase 초기화 제한을 명시한다. [번들 배치](../../linux/CMakeLists.txt#L64-L101) · [Linux 옵션](../../lib/firebase_options.dart#L19-L40) | Linux 지원을 결정하면 두 Firebase 실행 모드의 부팅부터 검증한다. |
| [linux/flutter/README.md](../../linux/flutter/README.md) | 차이 없음. GTK 러너의 플러그인 등록은 비어 있으며 JNI는 FFI 목록에 있다. [등록 소스](../../linux/flutter/generated_plugin_registrant.cc) · [플러그인 구성](../../linux/flutter/generated_plugins.cmake) | — |
| [linux/runner/README.md](../../linux/runner/README.md) | 반영 확인. `APPLICATION_ID`를 GTK 생성 및 프로세스 이름 설정에 쓴다. [GTK 앱 생성](../../linux/runner/my_application.cc#L138-L148) | — |
| [macos/README.md](../../macos/README.md) | 반영 확인. 최소 macOS `10.15`와 `com.example.dustk`가 설정과 일치한다. [Xcode 설정](../../macos/Runner.xcodeproj/project.pbxproj#L451-L468) · [앱 식별자](../../macos/Runner/Configs/AppInfo.xcconfig#L7-L13) | macOS 지원 확인 시 Runner 실행 검증. |
| [macos/Flutter/README.md](../../macos/Flutter/README.md) | 차이 없음. Flutter 등록 파일의 플러그인과 호출 위치가 일치한다. [생성된 등록 코드](../../macos/Flutter/GeneratedPluginRegistrant.swift) · [호출부](../../macos/Runner/MainFlutterWindow.swift) | — |
| [macos/Runner/README.md](../../macos/Runner/README.md) | 반영 확인. Debug/Profile·Release의 네트워크 클라이언트 및 위치 entitlement, `Info.plist`의 위치 사용 설명이 미선언 상태임을 명시한다. [Debug/Profile](../../macos/Runner/DebugProfile.entitlements) · [Release](../../macos/Runner/Release.entitlements) · [Info.plist](../../macos/Runner/Info.plist) | macOS 지원 시 Firestore 연결과 위치 권한 요청을 각각 확인한다. |
| [tool/README.md](../../tool/README.md) | 반영 확인. 가져오기 메타데이터, Pub/Sub 패키지와 실제 API용 로컬 토큰, CanvasKit 패치의 백업·스탬프 조건을 설명한다. [복원](../../tool/start-firebase.ps1#L9-L16) · [검증 옵션](../../tool/verify-firebase-local.mjs#L30-L59) · [패치 분기](../../tool/patch-flutter-web-tests.ps1#L6-L19) | PR 2에서 합성 데이터로 기본 검증을 자동화한다. |
| [windows/README.md](../../windows/README.md) | 반영 확인. 설치 시 `flutter_assets`를 교체하며 네이티브 자산·플러그인과 Profile·Release AOT 산출물을 배치한다. [설치 설정](../../windows/CMakeLists.txt#L84-L107) | Windows 배포 대상이 정해지면 설치 번들에서 실행을 확인한다. |
| [windows/flutter/README.md](../../windows/flutter/README.md) | 차이 없음. 플러그인 목록과 엔진 빌드 연결이 일치한다. [플러그인 목록](../../windows/flutter/generated_plugins.cmake) · [Flutter 타깃](../../windows/flutter/CMakeLists.txt) | — |
| [windows/runner/README.md](../../windows/runner/README.md) | 반영 확인. Flutter와 플러그인이 먼저 메시지를 처리한다. 그 뒤 `WM_FONTCHANGE`가 처리되면 시스템 글꼴을 다시 불러온다. [창 메시지](../../windows/runner/flutter_window.cpp#L50-L71) | — |

## 후속 작업의 재현 입력과 검증

### PR 1·2 · 기본 검사와 로컬 통합 검증

README의 Flutter와 Node 버전, Functions 패키지 스크립트, 테스트의 에뮬레이터 실행 조건을 기준으로 검증 하네스를 구현한다. PR 1에서는 새 체크아웃에서 의존성을 잠금 파일로 설치하고 기본 검사의 실패 종료 코드를 확인한다. PR 2의 통합 검증은 `demo-dustk`에 합성 데이터를 넣어 기존 Node 검증과 Chrome 테스트에서 실제로 실행된 테스트 수를 확인한다. [개발 환경](../../README.md#windows-개발-환경) · [Functions 명령](../../functions/package.json#L3-L16) · [Node 검증](../../tool/verify-firebase-local.mjs#L6-L28) · [Chrome 테스트 조건](../../test/firebase_emulator_test.dart#L10-L41)

### PR 3 · PM 누락값과 실측 0 구분

고정 측정소 문서에서 PM2.5를 `{value: 12, status: 'ok'}`로 두고 PM10을 바꾼다. 첫 조회에서 누락·`null`·`'invalid-value'`가 들어가면 `_intValue`가 `0`을 만들고 상태가 생략됐거나 `ok`이면 유효 플래그가 켜진다. 현재 화면은 이 값을 `000`으로 표시할 수 있고 측정소 대체 분기에서도 완전한 관측값으로 통과할 수 있다. [농도와 상태 변환](../../lib/data/air_quality_repository.dart#L104-L137) · [수치 파서](../../lib/data/air_quality_repository.dart#L177-L192) · [대체 분기](../../lib/data/air_quality_repository.dart#L59-L67) · [수치 표시](../../lib/widgets/dashboard_sections.dart#L410-L430)

공개 조회 경로로 실측 `0`과 명시적 `ok`, 객체나 `value` 누락, `null`, 파싱 불가 문자열, 값은 유효하지만 `status`가 없는 이전 문서, 명시적 `maintenance` 상태를 검증한다. PM10과 PM2.5 역할을 바꾼 입력도 넣고, 무효인 항목만 `???`를 표시하며 다른 항목은 정상 수치를 유지하는지 확인한다. [PR 3 기대 동작](../egm-quality-plan.md#pr-3-pm-누락값-수정) · [기존 오류 표시](../../lib/models/dust_reading.dart#L82-L119)

### PR 4·5 · 측정소 대체와 오프라인 부팅 정책

- **측정소 대체.** 대체를 켜고 가까운 측정소 A, B를 준비한다. B에 유효한 두 수치를 두고 A가 무효 관측값을 반환하면 B가 표시된다. A의 문서를 삭제하거나 A의 조회만 실패하게 하면 B를 읽기 전에 오류가 전파된다. A가 불완전한 값이고 B의 관측값도 불완전하면 A를 반환하지만, B가 예외를 던지면 A 대신 오류가 전파된다. 첫 문서 누락·서버 오류를 대체할지, 두 번째 실패 시 A를 유지할지 정한 뒤 대체 끔과 후보 한 곳도 포함해 조회 순서와 최종 표시를 검증한다. [위치 후보 처리](../../lib/data/air_quality_repository.dart#L44-L67) · [누락 문서](../../lib/data/air_quality_repository.dart#L93-L103) · [부팅 오류](../../lib/screens/boot_sequence_screen.dart#L97-L107)
- **오프라인 부팅.** 테스트 앱을 초기화한 뒤 현 시각 슬롯에 해당하는 유효 캐시를 저장하고 연결 없음 상태에서 다시 시작한다. 캐시를 읽기 전에 `RETRY`로 멈춰 최근 관측값을 볼 수 없다. 최신 캐시, 오래된 캐시, 캐시 없음 각각에 대해 처음 표시할 화면과 관측 시각, 다시 연결됐을 때의 재시도 동작을 정한다. 연결된 부팅과 대체 설정에 따른 캐시 적합성도 함께 검증한다. [캐시 이전의 연결 검사](../../lib/screens/boot_sequence_screen.dart#L127-L155) · [재시도 UI](../../lib/screens/boot_sequence_screen.dart#L264-L273) · [캐시 유효 시간](../../lib/data/air_quality_cache_store.dart#L11-L39)

### PR 6·7 · 수집 함수와 Android 위젯

- **수집 상태와 재시도.** 같은 기대 시각에 79%와 80%의 합성 응답을 만들고 수동 호출 및 16·18·20분 예약 경로에 각각 넣는다. 한 코드를 두 번 넣어 비율은 중복을 세고 기록은 마지막 항목을 쓰는지 확인한다. 예약 수집이 완료된 같은 시각에 80% 미만 수동 수집을 한 뒤 예약으로 다시 호출하면, 현재 코드는 수동 호출에서 완료 표시를 지우므로 다음 예약이 skip되지 않는 경로가 있다. 이 상태 전이의 기대값을 결정한다. 기존 문서 조회 오류, AirKorea 요청 오류, 후속 배치 또는 상태 기록 오류를 주입해 전파·`stale` 표시·이전 커밋 보존을 검증한다. [수집 집계와 오류 경로](../../functions/src/index.ts#L177-L296) · [중복 처리](../../functions/src/index.ts#L425-L438) · [완료 표시](../../functions/src/index.ts#L724-L765) · [배치 커밋](../../functions/src/index.ts#L797-L815)
- **Android 위젯 표시.** 일반 및 compact 위젯에서 합성 관측값으로 한 번 갱신한 뒤 연결을 끄거나 서버 조회를 실패시킨다. 현재 코드에서는 `syncStatus`가 실패로 바뀌어도 수치와 일반 레이아웃의 시각이 유지된다. 실패와 오래된 관측값을 사용자에게 어떻게 보여줄지 결정한 뒤 정상·네트워크 실패·서버 실패의 수치, 시각, 상태를 Android 에뮬레이터나 기기에서 확인한다. [백그라운드 갱신](../../lib/data/home_widget_background_refresh.dart#L50-L79) · [위젯 상태 저장](../../lib/data/home_widget_sync.dart#L29-L98) · [위젯 렌더러](../../android/app/src/main/kotlin/com/example/dustk/DustkHomeWidgetProvider.kt#L67-L115)

## 플랫폼 검증 우선순위

| 대상 | 검증 시점 |
| --- | --- |
| Android, Functions, 로컬 Chrome | 저장소가 안내하는 Android와 로컬 백엔드 경로를 우선 검증한다. Chrome은 에뮬레이터 SDK 연결 검사에 쓴다. Android 배포를 준비할 때는 디버그 서명을 쓰는 `release` 구성을 검토하고 배포용 서명을 확인한다. [로컬 개발 환경](../../README.md#firebase-로컬-개발) · [Android 릴리스 설정](../../android/app/build.gradle.kts#L36-L41) |
| iOS, macOS, Windows | 호스트와 Firebase 설정이 있다. 대상 플랫폼으로 정하면 위치 요청과 관측값 읽기를 기기에서 확인한다. iOS는 번들 ID와 서명, macOS는 Debug/Profile과 Release 각각의 네트워크 및 위치 entitlement와 위치 사용 설명, Windows는 설치 번들 검증을 포함한다. [플랫폼별 옵션](../../lib/firebase_options.dart#L19-L40) · [iOS Runner](../../ios/Runner/README.md) · [macOS Runner](../../macos/Runner/README.md) · [Windows 설치](../../windows/README.md) |
| Linux 네이티브 | 지원 대상으로 정할 때 진행한다. 현재 Firebase 플랫폼 옵션에서 `UnsupportedError`가 발생한다. [Linux 옵션](../../lib/firebase_options.dart#L19-L40) |

## 드리프트 점검 때 실행한 검사

| 명령 | 결과 |
| --- | --- |
| 저장소 루트에서 `flutter --no-version-check analyze --no-pub` | 통과. 분석 문제 없음. |
| 저장소 루트에서 `flutter --no-version-check test --no-pub --reporter expanded` | 15개 통과, 에뮬레이터 테스트 1개 건너뜀. 첫 실행은 샌드박스의 `127.0.0.1` 연결에서 실패해 로컬 소켓을 사용할 수 있는 환경에서 재실행했다. [건너뛰기 조건](../../test/firebase_emulator_test.dart#L39-L41) |
| `functions/`에서 `npm.cmd run build`와 `npm.cmd run lint` | Node.js `v24.22.3`에서 두 검사 모두 통과. |

이번 실행은 설치된 SDK와 의존성을 사용했다. PR 1에서 새 체크아웃의 의존성 설치와 PR 워크플로를 확인한다. PR 2에서 demo-dustk 통합 검증을 확인한다. PR 3~7의 재현 입력은 정적 검토를 바탕으로 작성했다.

## PR 1 기본 검증 결과

Windows에서 Flutter `3.41.8` stable과 Node.js `24.22.3`으로 [검증 스크립트](../../tool/check.ps1)를 실행했다. 기존 작업트리의 Windows PowerShell과 새 체크아웃의 PowerShell 7에서 아래 여섯 검사를 통과했다. 새 체크아웃에서 계획서와 검토 기록, 두 드리프트 보고서가 Git에 포함되어 있음을 확인했다. [버전 설정](../../tool/check-versions.json)

| 검사 | 로컬 결과 |
| --- | --- |
| `flutter pub get --enforce-lockfile` | 통과 |
| `flutter analyze --no-pub` | 통과. 지적 0건. |
| `flutter test --no-pub` | 15개 통과. 에뮬레이터 테스트 1개 건너뜀. |
| `npm ci` | 통과 |
| `npm run build` | 통과 |
| `npm run lint` | 통과 |

실패를 주입한 검사에서 Flutter 분석 실패 코드 `37`과 Functions 빌드 실패 코드 `49`가 각각 반환됐고 후속 명령은 실행되지 않았다. 새 Windows 체크아웃에서 Flutter가 LF로 쓰는 생성 파일 7개가 수정으로 표시되는 문제는 해당 파일의 체크아웃 줄바꿈을 LF로 지정해 정리했다. [Git 줄바꿈 설정](../../.gitattributes)

GitHub Actions Windows 러너에서 기본 검사 6개가 통과했고, 계획 PR 1을 `master`에 병합했다. [GitHub PR #2](https://github.com/BigWorld3863/dustk/pull/2) · [기본 검사 실행](https://github.com/BigWorld3863/dustk/actions/runs/46585991683)

## PR 2 에뮬레이터 통합 검증 결과

Windows에서 Flutter `3.41.8`, Node.js `24.22.3`, Firebase CLI `15.37.0`, JDK 21과 Chrome으로 `./tool/check-firebase.ps1`을 실행했다. `demo-dustk`에 측정소 목록과 합성 관측값 674건을 넣었다. Node의 공개 읽기, 클라이언트 쓰기 거부, 토큰 없는 함수 요청의 `403` 검사가 통과했다. Flutter Chrome 테스트는 1개 실행해 통과했다. [로컬 실행 조건](../../README.md#firebase-에뮬레이터-통합-검증) · [PR 워크플로](../../.github/workflows/check.yml)

## PR 3 PM 누락값 검증 결과

2026년 12월 2일 GitHub `master`의 `1fb5c74`를 기준으로 `codex/quality-pr3`에서 확인했다. `fetchFixedStation()`과 `watchFixedStation()`에 합성 스냅샷을 전달하고 실제 대시보드 농도 위젯을 렌더링했다. Firestore SDK의 sealed 타입 관련 분석 예외는 테스트 대역 선언 세 곳에 적용했다. [PM 회귀 테스트](../../test/air_quality_repository_test.dart)

- 수정 전에는 18개 중 12개가 실패했다. 두 PM 항목 모두 객체·값 누락, `null`, 파싱 불가 문자열을 유효한 `0`으로 처리했고 `NaN`과 무한대는 정수 변환 중 예외가 발생했다.
- 수정 후 `flutter test --no-pub test/air_quality_repository_test.dart`에서 18개가 통과했다. 실측 `0`, 상태 필드가 없는 기존 문서, 명시적 점검 상태, 한 항목만 무효일 때의 `???`와 다른 항목의 정상 수치를 확인했다. [농도와 상태 변환](../../lib/data/air_quality_repository.dart#L104-L140)
- 갱신한 데이터 README 전체를 소스와 `egm-drift-report`로 대조했다. 수정한 PM 변환 계약에서 차이를 발견하지 않았고, 시각 파싱·측정소 목록·캐시·설정·위젯 동작에 빠진 설명 7건을 기록했다. [데이터 README](../../lib/data/README.md) · [드리프트 보고서](../../2026-12-02_DRIFT_REPORT.md)

Flutter `3.41.8` stable과 Node.js `24.22.3`으로 `./tool/check.ps1`을 실행해 종료 코드 `0`을 확인했다. [검증 스크립트](../../tool/check.ps1)

| 검사 | 로컬 결과 |
| --- | --- |
| `flutter pub get --enforce-lockfile` | 통과 |
| `flutter analyze --no-pub` | 통과. 지적 0건. |
| `flutter test --no-pub` | 33개 통과. 기본 실행에서 에뮬레이터 테스트 1개 건너뜀. |
| `npm ci` | 통과. 잠금 파일의 일부 패키지에 사용 중단 경고가 표시됐다. |
| `npm run build` | 통과 |
| `npm run lint` | 통과 |

## PR 4 측정소 대체 정책 구현 기록

PR 3이 병합된 `master`의 `01bf3f5`에서 `codex/quality-pr4`를 시작했다. 첫 문서 누락이나 부분 관측에서 두 번째 측정소를 조회하고, 첫 서버 조회 오류는 전달한다. 두 번째 측정소에서 완전한 관측값을 확보하면 해당 관측값을 통째로 선택한다. [설계](../designs/station-fallback.md) · [독립 리뷰](./station-fallback-review.md) · [저장소 구현](../../lib/data/air_quality_repository.dart#L44-L117)

대시보드는 현재 측정소 조회가 실패해도 대체 설정이 켜져 있으면 최근접 결과를 반영한다. 관측값 없이 `NO SIGNAL`을 표시한 뒤 다음 새로고침에서 최근접 조회를 다시 시도할 수 있다. 갱신을 다시 시작하면 이전 위치 조회에서 늦게 도착한 결과를 건너뛰고, 새 구독이 연결될 때는 기존 구독의 스냅샷으로 선택된 관측값을 덮어쓰지 않는다. [대시보드 갱신](../../lib/screens/dust_dashboard_screen.dart#L128-L265) · [구독 전환](../../lib/screens/dust_dashboard_screen.dart#L378-L419)

- 구현 전 저장소 회귀 검사는 41개 중 9개가 실패했다. 첫 문서 누락에서 두 번째 조회가 시작되지 않았고, 두 번째 읽기에 실패하면 첫 부분 관측이 반환되지 않았다. [저장소 회귀 테스트](../../test/air_quality_repository_test.dart)
- 구현 후 `flutter test --no-pub test/air_quality_repository_test.dart test/dust_dashboard_refresh_test.dart`에서 50개가 통과했다. 대시보드 테스트는 조회 완료 순서, 설정 변경, 새 구독 연결과 실패 시 마지막 관측 캐시 보존을 확인했다. [대시보드 회귀 테스트](../../test/dust_dashboard_refresh_test.dart)
- 루트·데이터·화면 README의 변경 계약과 설계를 코드에 대조했다. [드리프트 보고서](../../2026-12-02_DRIFT_REPORT.md#readmemd--pr-4-변경분)
- Flutter `3.41.8` stable과 Node.js `24.22.3`에서 `./tool/check.ps1`이 종료 코드 `0`을 반환했다. Flutter 잠금 파일 검사, 분석과 테스트 65개, Functions의 `npm ci`, 빌드와 린트가 통과했다. 기본 실행에서는 에뮬레이터 통합 테스트 1개를 건너뛰었다. [검증 스크립트](../../tool/check.ps1)

## PR 6 수집 함수 회귀 테스트

`functions/`에서 `npm.cmd run build` 뒤 `npm.cmd test`로 합성 응답을 쓰는 회귀 테스트를 실행한다. 테스트는 빌드된 예약·HTTP 함수에 응답, 시각, 메모리 Firestore 대역을 제공한다. 79%와 80% 경계, 명시적 PM 플래그, 중복 행 집계와 마지막 행 기록, 동일 시간대 재시도, 수동 확정, 측정소 목록 갱신, 조회·요청·쓰기 실패를 확인한다. [테스트와 합성 입력](../../functions/test/air_quality_ingest.test.mjs) · [수집 함수 계약](../../functions/src/README.md#verification)

- 같은 시간대의 80% 미만 수동 수집은 `finalized: true`를 반환하고 `retry_pending`을 기록한다. 앞선 예약 수집의 완료 표시가 지워져 다음 예약 호출이 다시 수집한다. [수동·예약 확정](../../functions/src/index.ts#L215-L254) · [완료 표시 저장](../../functions/src/index.ts#L724-L765)
- 마지막 예약 시도의 상태 저장에 실패하면 처음 읽은 문서로 `stale` 대상을 고른다. 그사이 커밋된 측정소의 PM과 관측 시각을 덮어쓸 수 있다. 이 동작과 수동 수집의 완료 표시 초기화는 현행 정책으로 테스트에 기록했다. [오류 처리](../../functions/src/index.ts#L255-L296) · [기존 관측 선별](../../functions/src/index.ts#L470-L492)
- 수집 함수 README를 소스와 대조해 응답 처리와 상태 우선순위의 설명 차이를 기록했다. [드리프트 보고서](../../2026-12-02_DRIFT_REPORT.md#functionssrcreadmemd--pr-6)
- Flutter `3.41.8` stable과 Node.js `24.22.3`에서 `./tool/check.ps1`이 종료 코드 `0`을 반환했다. Flutter 잠금 파일 검사, 분석과 테스트 86개, Functions의 `npm ci`, 빌드, 린트와 회귀 테스트 15개가 통과했다. 기본 실행에서는 에뮬레이터 전용 테스트 1개를 건너뛰었다. [검증 스크립트](../../tool/check.ps1)

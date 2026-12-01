# DUSTK EGM Drift Report · 2026-11-29

`egm-bootstrap`으로 작성하거나 갱신한 README 30개를 현재 소스와 빌드 설정에 대조했습니다. 아래 결과는 정적 검토를 기준으로 합니다.

## README.md

- **주변 측정소 대체 범위.** 특징의 “측정값이 없을 때”는 측정소 문서 자체가 없는 경우도 포함하는 것으로 읽힙니다. 실제로 `fetchNearestStation`은 첫 문서를 성공적으로 읽은 뒤 PM 상태가 유효하지 않은 경우에 두 번째 문서를 읽습니다. 첫 문서가 없거나 조회가 실패하면 예외가 먼저 발생합니다. [대체 분기](./lib/data/air_quality_repository.dart#L44-L65) · [누락 문서 처리](./lib/data/air_quality_repository.dart#L93-L103)
- **연결 실패 시 부팅 흐름.** 흐름도에 연결 실패 분기가 없습니다. Firebase가 초기화된 실행에서는 네트워크 확인이 캐시 조회보다 먼저이며, 미연결 상태에서는 쓸 수 있는 캐시가 있어도 대시보드 대신 재시도 화면을 표시합니다. [연결 및 캐시 확인](./lib/screens/boot_sequence_screen.dart#L127-L155) · [부팅 실패 처리](./lib/screens/boot_sequence_screen.dart#L95-L106)
- **플랫폼 실행 범위.** 홈 화면 위젯 기능 소개에 Android 전용이라는 조건이 빠져 있습니다. 또 Linux 호스트 링크만으로는 앱의 Firebase 초기화가 Linux에서 `UnsupportedError`로 종료된다는 제한을 알 수 없습니다. [Android 위젯 조건](./lib/data/home_widget_background_refresh.dart#L30-L43) · [Linux Firebase 설정 분기](./lib/firebase_options.dart#L19-L36)

## android/README.md

- **정리 작업의 삭제 범위.** Gradle 산출물이 저장소의 `build/` 아래로 이동한다는 설명에 루트 `clean` 작업이 그 공용 빌드 디렉터리를 삭제한다는 내용이 빠져 있습니다. [빌드 경로와 `clean`](./android/build.gradle.kts#L8-L24)

## android/app/README.md

- **릴리스 서명.** `release` 빌드가 디버그 서명 설정을 사용하는 현재 구성이 문서에 빠져 있습니다. [릴리스 빌드 설정](./android/app/build.gradle.kts#L36-L41)

## android/app/src/README.md

- **인터넷 권한 선언 범위.** `debug`와 `profile`의 인터넷 권한 선언을 나열한 문서에 모든 변형에 공통으로 적용되는 `main` 매니페스트의 인터넷 권한 선언이 빠져 있습니다. [공용 매니페스트 권한](./android/app/src/main/AndroidManifest.xml#L1-L5)

## android/app/src/main/README.md

- **위젯 갱신 요청 주기.** `dustk_home_widget.xml`은 `updatePeriodMillis=3600000`을 지정합니다. 이 Android 위젯 업데이트 요청 주기와 Dart Workmanager의 30분 데이터 조회 요청이 별개라는 설명이 빠져 있습니다. [위젯 제공자 설정](./android/app/src/main/res/xml/dustk_home_widget.xml#L1-L13) · [Workmanager 주기](./lib/data/home_widget_background_refresh.dart#L36-L42)

## android/app/src/main/kotlin/README.md

No drift detected.

## android/app/src/main/kotlin/com/README.md

No drift detected.

## android/app/src/main/kotlin/com/example/README.md

No drift detected.

## android/app/src/main/kotlin/com/example/dustk/README.md

- **위젯 시각 표시와 동기화 상태.** `compactUpdatedAt`은 날짜 형식이 맞으면 연도를 잘라 `MM-DD HH:mm`에 해당하는 부분만 표시합니다. Dart가 저장한 `syncStatus`는 Android 렌더러가 읽지 않으므로, 실패 상태를 기록하는 갱신 요청만으로 기존 수치나 시각이 오류 표시로 바뀌지는 않습니다. 이 표시 규칙이 빠져 있습니다. [렌더러의 입력과 표시](./android/app/src/main/kotlin/com/example/dustk/DustkHomeWidgetProvider.kt#L67-L93) · [시각 가공](./android/app/src/main/kotlin/com/example/dustk/DustkHomeWidgetProvider.kt#L109-L115) · [상태 저장](./lib/data/home_widget_sync.dart#L86-L97)

## functions/README.md

- **런타임 진입점과 로컬 실행 스크립트.** 빌드 입력인 `src/`만 설명합니다. Firebase 런타임 진입점은 컴파일 결과인 `lib/index.js`이며, `serve` 스크립트는 `demo-dustk` 프로젝트로 Functions·Firestore·Pub/Sub 에뮬레이터를 시작합니다. [Functions 스크립트 및 진입점](./functions/package.json#L3-L16) · [출력 경로](./functions/tsconfig.json#L7-L16)

## functions/src/README.md

- **조회 범위와 기존 측정소 유지.** 두 AirKorea 요청은 첫 페이지만 최대 1,000건 조회합니다. 측정소 갱신은 받은 코드에 해당하는 문서만 병합하며, 응답에서 사라진 기존 `stations` 문서는 삭제하지 않습니다. 이 범위가 문서에 빠져 있습니다. [측정값 조회](./functions/src/index.ts#L193-L199) · [측정소 조회와 기록](./functions/src/index.ts#L299-L346) · [병합 기록](./functions/src/index.ts#L797-L815)
- **수동 및 예약 확정 조건.** README는 수집 상태 목록을 제공하지만 `partial_finalized`와 `retry_pending`을 가르는 조건을 설명하지 않습니다. 수동 측정값 갱신은 첫 호출에서 확정 경로를 사용하며, 80%에 못 미치면 `finalized: true`를 반환하면서 수집 상태는 `retry_pending`으로 남깁니다. 예약 호출은 한국 시간 20분부터 마지막 시도로 간주하며, 80% 미만이면 `partial_finalized`를 기록합니다. [확정 조건](./functions/src/index.ts#L177-L186) · [상태 선택과 응답](./functions/src/index.ts#L215-L254) · [마지막 시도 판정](./functions/src/index.ts#L938-L940)
- **중복 계산과 기록 생략.** 비율 계산은 측정소 코드가 있는 원본 항목을 세고, 코드 중복 제거는 기록 목록을 만들 때 적용되므로 마지막 항목이 해당 코드의 기록 후보가 됩니다. `shouldWriteAirQuality`는 비교 대상 값이 같은 문서를 건너뛰되 해당 시각에 오류 확인이 필요하면 다시 기록합니다. 이 두 단계가 문서에 구분되어 있지 않습니다. [비율 계산](./functions/src/index.ts#L201-L225) · [중복 처리](./functions/src/index.ts#L425-L438) · [기록 조건](./functions/src/index.ts#L618-L660)
- **오염물질 상태 규약.** 플래그가 우선한다는 설명에는 구체적인 변환이 빠져 있습니다. `점검및교정`, `장비점검`, `자료이상`, `통신장애`는 각각 `maintenance`, `device_check`, `invalid`, `network_error`이며, 나머지 비어 있지 않은 플래그는 `unknown`입니다. `pm10`·`pm25`와 함께 `so2`, `co`, `o3`, `no2` 및 `khai`도 기록합니다. [상태 변환](./functions/src/index.ts#L845-L878) · [문서 필드](./functions/src/index.ts#L516-L576)
- **함수 성공과 오류 응답.** 문서는 예약 함수가 실행 결과를 로깅하고 인증 성공 시 HTTP 함수가 JSON을 반환한다고 설명합니다. 두 동작 모두 하위 수집 작업이 반환된 뒤 발생합니다. `refreshAirQuality`에서 마지막 예약 시도 전에 요청이나 기록 중 잡힌 예외는 `retry_pending` 기록 후 다시 던집니다. `fetchAirKorea`는 HTTP 오류 및 명시적인 비정상 API 결과 코드를 예외로 처리합니다. [함수 래퍼](./functions/src/index.ts#L125-L175) · [오류 경로](./functions/src/index.ts#L255-L296) · [AirKorea 응답 처리](./functions/src/index.ts#L768-L795)

## ios/README.md

- **배포 대상과 번들 ID.** Xcode Runner의 최소 배포 대상(`13.0`)과 번들 ID(`com.example.dustk`)가 플랫폼 빌드 설명에 빠져 있습니다. [Runner Xcode 빌드 설정](./ios/Runner.xcodeproj/project.pbxproj#L345-L379)

## ios/Runner/README.md

- **화면 방향 차이.** iPhone 매니페스트는 세로 및 양쪽 가로 방향을 허용합니다. iPad 구성에는 거꾸로 세로 방향도 포함됩니다. Runner 문서의 화면 구성 설명에 이 차이가 빠져 있습니다. [화면 방향 설정](./ios/Runner/Info.plist#L58-L70)

## lib/README.md

No drift detected.

## lib/app/README.md

No drift detected.

## lib/data/README.md

- **측정소 대체 실패 처리.** 문서는 첫 관측값이 유효하지 않으면 다음 측정소도 조회한다고 설명합니다. 첫 문서를 읽지 못하거나 두 번째 문서 조회가 예외를 던지면 해당 실패가 호출자에게 전파됩니다. 두 번째 조회가 완료되어 불완전한 `DustReading`을 반환한 경우에만 첫 결과를 유지합니다. [대체 분기](./lib/data/air_quality_repository.dart#L44-L65) · [문서 누락 처리](./lib/data/air_quality_repository.dart#L93-L103)
- **누락된 농도와 표시 기본값.** 상태가 비면 `ok`로 처리한다는 설명은 있으나, 파싱할 수 없는 농도는 `0`으로 변환되기 때문에 `status`와 `value`가 모두 빠진 PM 필드도 유효한 `0`으로 해석될 수 있다는 설명이 없습니다. 측정소 코드가 없으면 문서 ID를, 이름과 지역 값이 없으면 `UNKNOWN STATION`과 `UNKNOWN AREA`를 사용합니다. [측정값 변환](./lib/data/air_quality_repository.dart#L105-L136) · [수치 변환](./lib/data/air_quality_repository.dart#L170-L185)
- **캐시의 시간대와 공개 메서드.** 문서는 매시 16분과 `dataTime` 비교를 설명하지만 `currentMeasurementSlot`, `currentRefreshSlot`, `parseAirKoreaDataTime`, `currentStationRefreshSlot` 인터페이스를 나열하지 않습니다. 관측 시각 문자열은 기기 현지 시각으로 해석하며, `CachedDustReading.isFreshAt`은 캐시 저장 시각을 최신 여부 판단에 쓰지 않습니다. [최신 여부 판정](./lib/data/air_quality_cache_store.dart#L11-L39) · [시각 계산 및 파싱](./lib/data/air_quality_cache_store.dart#L58-L133)
- **측정소 검색 실패 조건.** 가장 가까운 측정소부터 반환한다는 설명에 실패 조건이 빠져 있습니다. 위치 서비스가 꺼져 있거나 권한이 거부되면 조회가 실패하며, 사용할 수 있는 측정소 목록이 비어 있어도 `StateError`가 발생합니다. [목록 검사](./lib/data/station_locator.dart#L40-L51) · [위치 서비스와 권한](./lib/data/station_locator.dart#L101-L116)
- **홈 화면 위젯 작업의 실패 반환값.** 네트워크·측정소·서버 실패 상태를 기록한다는 설명은 있으나 세 분기 모두 작업 결과로 `true`를 반환한다는 계약이 빠져 있습니다. `HomeWidgetSync`의 플랫폼 오류도 호출자에게 전파되지 않습니다. [작업 반환값](./lib/data/home_widget_background_refresh.dart#L50-L79) · [위젯 갱신 오류 처리](./lib/data/home_widget_sync.dart#L77-L98)

## lib/models/README.md

- **`DustReading` 생성 기본값.** 필드 목록은 있지만 신규 관측값의 기본 상태가 빠져 있습니다. 생성자에서 `stationCode`는 빈 문자열, `pm10Valid`·`pm25Valid`는 `true`, 두 상태값은 `ok`이며 `dataTime`과 `backendConfirmedAt`은 생략할 수 있습니다. [생성자와 필드](./lib/models/dust_reading.dart#L3-L32)
- **등록되지 않은 센서 상태.** 우선순위에 해당하는 값이 하나도 없으면 첫 비정상 상태를 선택합니다. 알려진 상태명이 없거나 두 상태가 모두 `ok`인 `sensorError` 관측값은 `상태불명`으로 표시됩니다. 우선순위 이후의 이 처리 경로가 빠져 있습니다. [상태 선택 및 라벨](./lib/models/dust_reading.dart#L82-L119)

## lib/screens/README.md

- **실시간 구독 오류와 수동 갱신 오류.** Firestore 구독이 실패하면 `build`는 최근 실측값이 있는 경우 그 값을 유지하고 없으면 `NO SIGNAL`을 선택합니다. 문서는 수동 갱신 오류만 설명합니다. 수동 갱신에서도 기존 측정소 표시가 성공한 뒤 별도로 실행한 최근접 보정이 실패하면 이미 표시한 결과를 유지합니다. [구독 오류 분기](./lib/screens/dust_dashboard_screen.dart#L356-L382) · [보정 오류 분기](./lib/screens/dust_dashboard_screen.dart#L188-L205)
- **당겨서 새로고침 입력.** 문서의 거리 및 중복 실행 조건에 스크롤이 맨 위일 때만 아래 방향 입력을 누적하는 규칙, 내부 거리 기준값 `64`, 포인터 취소도 종료 이벤트와 같은 처리 경로로 들어간다는 동작이 빠져 있습니다. [당김 거리와 포인터 처리](./lib/screens/dust_dashboard_screen.dart#L867-L935)

## lib/theme/README.md

No drift detected.

## lib/widgets/README.md

- **임계값 편집기 입력 제약.** 적용 시 오름차순 검사 외에도 텍스트 입력은 숫자 최대 네 자리로 제한되고, 슬라이더는 인접 기준값을 바탕으로 이동 범위를 조정합니다. 사용자 지정 모드일 때만 편집기가 표시되는 조건도 빠져 있습니다. [편집기 표시 조건](./lib/widgets/dashboard_sections.dart#L850-L875) · [슬라이더 제약](./lib/widgets/dashboard_sections.dart#L1139-L1160) · [텍스트 입력 제약](./lib/widgets/dashboard_sections.dart#L1200-L1217)

## linux/README.md

- **번들 설치와 실행 가능 범위.** CMake는 설치 번들에서 실행할 것을 전제로 빌드 중간 바이너리를 `intermediates_do_not_run`에 두고, 설치 시 기존 `bundle` 디렉터리를 비운 뒤 배치합니다. 이 동작과 Linux 대상 Firebase 설정 미지원이 문서에 빠져 있습니다. [번들 배치](./linux/CMakeLists.txt#L64-L92) · [Firebase 초기화 제한](./lib/firebase_options.dart#L19-L36)

## linux/flutter/README.md

No drift detected.

## linux/runner/README.md

- **GTK 프로그램 이름.** `my_application_new`는 `APPLICATION_ID`로 GTK 애플리케이션을 생성하기 전에 같은 값으로 프로세스 프로그램 이름을 설정합니다. 데스크톱에서 실행 파일 이름과 구분되는 이 식별값의 부수 효과가 빠져 있습니다. [GTK 프로그램 이름과 앱 생성](./linux/runner/my_application.cc#L138-L148)

## macos/README.md

- **배포 대상과 번들 ID.** 프로젝트의 macOS 배포 대상 `10.15`와 앱 구성의 번들 ID `com.example.dustk`가 Xcode 호스트 설명에 빠져 있습니다. [최소 배포 버전](./macos/Runner.xcodeproj/project.pbxproj#L451-L468) · [앱 식별자](./macos/Runner/Configs/AppInfo.xcconfig#L7-L13)

## macos/Flutter/README.md

No drift detected.

## macos/Runner/README.md

- **네트워크와 위치 선언.** 문서의 샌드박스 설명에 Firestore 및 위치 플러그인과 관련된 권한 구성이 빠져 있습니다. 저장소의 두 entitlement 파일에서 `com.apple.security.network.client` 및 `com.apple.security.personal-information.location`은 미선언 상태입니다. Runner `Info.plist`의 위치 사용 설명도 미선언 상태입니다. [플러그인 등록](./macos/Flutter/GeneratedPluginRegistrant.swift#L8-L22) · [Debug/Profile entitlement](./macos/Runner/DebugProfile.entitlements) · [Release entitlement](./macos/Runner/Release.entitlements) · [Info.plist](./macos/Runner/Info.plist)

## tool/README.md

- **에뮬레이터 복원 조건.** 이전 데이터가 있으면 복원한다는 설명은 조건을 정확히 표현하지 않습니다. `start-firebase.ps1`은 `firebase-export-metadata.json`이 있을 때만 `--import`를 지정합니다. [에뮬레이터 시작 스크립트](./tool/start-firebase.ps1#L10-L16)
- **로컬 검증 옵션의 전제.** `--check-pubsub`은 프로젝트 로컬 Firebase CLI 설치의 Pub/Sub 패키지에 의존합니다. 실제 AirKorea 호출 옵션은 Git 제외 로컬 설정에서 관리자 토큰을 읽습니다. 옵션이 요구하는 파일과 실행 환경이 빠져 있습니다. [Pub/Sub 옵션](./tool/verify-firebase-local.mjs#L30-L44) · [실제 호출 옵션](./tool/verify-firebase-local.mjs#L46-L59)
- **CanvasKit 패치 실행 조건.** 문서는 매 실행에서 백업과 스탬프 삭제가 일어나는 것으로 읽힙니다. 스크립트는 수정 전 소스 패턴이 맞을 때만 패치합니다. 기존 백업이 있으면 재사용하고 스탬프는 파일이 있을 때만 삭제합니다. 이미 패치된 소스는 그대로 두며 다른 패턴은 오류를 반환합니다. [패치 분기](./tool/patch-flutter-web-tests.ps1#L6-L19)

## windows/README.md

- **설치 시 자산 교체.** 엔진 라이브러리와 `data` 배치 설명에 `data/flutter_assets`가 설치 시 기존 내용과 통째로 교체된다는 점이 빠져 있습니다. CMake는 플러그인 및 네이티브 자산도 실행 파일 옆에 설치하고, AOT 라이브러리는 Profile·Release에서 `data`에 설치합니다. [Windows 설치 규칙](./windows/CMakeLists.txt#L84-L107)

## windows/flutter/README.md

No drift detected.

## windows/runner/README.md

- **창 메시지 전달 순서 및 글꼴 갱신.** README가 설명하는 기본 Win32 처리에 앞서 `FlutterWindow::MessageHandler`가 메시지를 Flutter와 플러그인에 먼저 전달합니다. Flutter가 처리하지 않은 `WM_FONTCHANGE`에서는 시스템 글꼴을 다시 불러옵니다. [Flutter 창 메시지 처리](./windows/runner/flutter_window.cpp#L50-L71)

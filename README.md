# DUSTK

## System Overview

DUSTK는 빠르게 미세먼지 상태를 확인하기 위한 위치 기반 대기질 앱입니다.  
앱을 실행하면 현재 위치에서 가까운 측정소를 찾고, PM10 미세먼지와 PM2.5 초미세먼지 수치를 게임 감성 UI로 보여줍니다.

## 특징

- 현재 위치 기반 가까운 측정소 자동 선택
- PM10, PM2.5 수치와 상태를 직관적으로 표시
- 좋음, 보통, 나쁨, 매우 나쁨, 측정소 오류 상태 지원
- 측정소 점검이나 통신장애 시 `???`로 명확하게 표시
- 주변 측정소 보조 설정을 켜면 가장 가까운 측정소의 관측 문서가 없거나 PM10·PM2.5 중 하나 이상이 유효하지 않을 때 두 번째 측정소를 조회
- 사용자 커스텀 미세먼지 기준 설정 지원
- Android 홈 화면 위젯으로 앱을 열지 않고도 미세먼지 확인 가능

## UI 컨셉

미세먼지와 공기질이라는 주제를 포스트 아포칼립스 게임 감성과 연결했습니다.  
구형 터미널, CRT 모니터, 생존 장비 대시보드 같은 시각 요소를 활용해 단순 정보 확인 앱이 아니라 공기 상태를 하나의 세계관처럼 확인할 수 있도록 구성했습니다.

## 화면

| 좋음 | 보통 | 나쁨 |
| --- | --- | --- |
| <img src="docs/screenshots/01.png" width="220"> | <img src="docs/screenshots/02.png" width="220"> | <img src="docs/screenshots/03.png" width="220"> |

| 매우 나쁨 | 알 수 없음 | 홈 화면 위젯 |
| --- | --- | --- |
| <img src="docs/screenshots/04.png" width="220"> | <img src="docs/screenshots/05.png" width="220"> | <img src="docs/screenshots/06.png" width="220"> |

## 동작 흐름

```text
사용자가 앱 실행
└─ 네트워크 연결 확인
   ├─ 연결 없음 → 기기에 저장된 마지막 관측 확인
   │  ├─ 최신 캐시 → 대시보드에 OFFLINE / CACHED와 관측 시각 표시
   │  ├─ 오래된 캐시 → 대시보드에 OFFLINE / STALE과 관측 시각 또는 UNKNOWN 표시
   │  └─ 캐시 없음 → 부팅 오류와 RETRY 표시
   └─ 연결 있음 → 재사용할 수 있는 최신 캐시 확인
      ├─ 캐시 사용 가능 → 저장된 측정값 사용
      └─ 캐시 사용 불가 → 위치를 확인하고 가까운 측정소를 Firestore에서 조회

온라인 부팅 성공 → 대시보드 표시 → 백그라운드에서 가까운 측정소 다시 확인
온라인 부팅 실패 → 부팅 오류와 RETRY 표시
```

오프라인 대시보드에서 `RETRY`를 누르거나 당겨서 새로고침하면 연결을 확인하고 가까운 측정소를 다시 조회합니다. 실패하면 표시하던 관측값과 시각을 유지합니다. 새 서버 관측을 저장하면 온라인 대시보드로 돌아갑니다. [오프라인 정책](./docs/designs/offline-startup.md)

주변 측정소 보조를 켜면 첫 관측 문서가 없거나 PM10·PM2.5 중 하나 이상이 유효하지 않을 때 두 번째 측정소를 조회합니다. 두 번째 측정소의 두 수치가 모두 유효하면 그 관측값을 사용합니다. 두 번째 응답이 불완전하거나 Firestore 읽기에 실패하면 첫 부분 관측을 표시하거나 첫 문서 누락 오류를 전달합니다. 첫 측정소의 서버 조회 자체가 실패하면 그 오류를 전달합니다. [부팅 흐름](./lib/screens/README.md) · [측정소 대체 규칙](./lib/data/README.md#invariants)

## 기술 스택

- Flutter
- Firebase Firestore
- Firebase Functions
- Geolocator
- Home Widget
- Workmanager

## Subdirectories & System Boundaries

- [Flutter 앱](./lib/README.md) · 앱 초기화, 측정소 선택 및 데이터 조회, UI, Android 홈 화면 위젯 동기화
- [Firebase Functions](./functions/README.md) · AirKorea 자료 수집과 Firestore 기록
- [Android](./android/README.md) · Flutter 호스트, 위젯 추가 요청과 홈 화면 렌더링
- [iOS](./ios/README.md), [macOS](./macos/README.md), [Windows](./windows/README.md) · 각 플랫폼의 Flutter 실행기와 플러그인 연결
- Linux에는 GTK 실행기가 있습니다. 앱을 시작하면 Dart의 Firebase 초기화에서 `UnsupportedError`가 발생합니다. [Linux 실행기](./linux/README.md)
- [개발 도구](./tool/README.md) · 개발 셸, 에뮬레이터, 로컬 검증, 이미지 생성
- [측정소 초기 목록](./assets/data/stations_seed.json) · 앱의 측정소 탐색과 로컬 데이터 초기화에 사용하는 데이터
- [웹 진입 HTML](./web/index.html) · Flutter 웹 앱의 호스트 페이지

## Global Invariants

- Cloud Functions와 앱은 측정소 코드를 `stations` 및 `airQualityLatest` 문서 ID로 공유합니다. 함수가 기록하는 `pollutants.pm10`과 `pollutants.pm25`를 앱의 `AirQualityRepository`가 읽습니다. [수집 함수](./functions/src/README.md) · [데이터 접근](./lib/data/README.md)
- `USE_FIREBASE_EMULATORS`로 전환하면 `initializeFirebase`는 `demo-dustk`의 `dustk-local` 앱을 사용하고 `AirQualityCacheStore`는 측정값과 측정소 목록을 별도 키에 저장합니다. [앱 초기화](./lib/app/README.md) · [데이터 접근](./lib/data/README.md)
- 저장소의 Firestore 규칙은 모든 문서의 클라이언트 읽기를 허용하고 클라이언트 쓰기를 금지합니다. Functions는 Firebase Admin SDK를 사용합니다. [Firestore 규칙](./firestore.rules)

## Global Side Effects

- 예약 함수와 관리용 HTTP 함수는 AirKorea API를 호출합니다. 측정소 수집 함수는 `stations`를, 측정값 수집 함수는 `airQualityLatest`와 `ingestStatus`를 갱신합니다. [수집 함수](./functions/src/README.md)
- Flutter 앱은 운영체제에 위치 권한을 요청하고 측정값, 측정소 목록과 설정을 기기에 저장합니다. Android에서는 홈 화면 위젯 데이터를 갱신하고 Workmanager에 백그라운드 갱신 등록을 요청합니다. [데이터 접근](./lib/data/README.md) · [Android](./android/README.md)

## System Verification

Windows PowerShell에서 Flutter와 Node.js를 `PATH`에 추가한 뒤 저장소 루트에서 아래 명령을 실행합니다. SDK를 `.devtools/`에 설치했다면 개발 셸을 먼저 엽니다. [검사 도구 버전](./tool/check-versions.json) · [Windows 개발 환경](#windows-개발-환경)

```powershell
.\tool\check.ps1
```

이 명령은 Flutter 잠금 파일 검사와 분석·기본 테스트, Functions의 `npm ci`·빌드·린트·합성 수집 회귀 테스트를 순서대로 실행합니다. 명령 하나가 실패하면 해당 종료 코드로 중단됩니다. GitHub Actions의 PR 검사도 같은 스크립트를 실행합니다. [검증 스크립트](./tool/check.ps1) · [PR 워크플로](./.github/workflows/check.yml)

GitHub Actions는 기본 검사 통과 후 Ubuntu에서 에뮬레이터 통합 검증을 실행합니다. [통합 검증](#firebase-에뮬레이터-통합-검증)

## Windows 개발 환경

프로젝트 로컬 개발 도구는 Git에서 제외된 `.devtools/`에 두고 사용할 수 있습니다.
기본 검사는 Flutter 3.41.8(Dart 3.11.5)과 Node.js 24.22.3을 사용합니다. Android 개발 환경은 JDK 21과 Android SDK를 사용합니다. [검사 도구 버전](./tool/check-versions.json)
Flutter가 플러그인 심볼릭 링크를 만들 수 있도록 Windows 개발자 모드를 켭니다.
VS Code에는 Flutter/Dart 확장이 필요합니다.

설치 후 VS Code와 터미널을 다시 열면 사용자 PATH가 적용됩니다.
기존 터미널에서 바로 작업하려면 프로젝트 루트에서 다음 명령으로 개발 셸을 여세요.

```powershell
.\tool\dev-shell.cmd
```

```powershell
flutter doctor -v
.\tool\check.ps1
flutter emulators --launch dustk_api36
flutter devices
flutter run -d <device-id>
```

iOS/macOS 네이티브 빌드는 macOS와 Xcode에서 진행해야 합니다.
프로젝트 폴더를 이동하면 사용자 PATH와 SDK 경로도 새 위치에 맞게 변경해야 합니다.

## Firebase 로컬 개발

기존 운영 프로젝트는 `dustk-51e83`이며, 기본 앱 실행은 이 프로젝트에 연결됩니다.
로컬 개발 옵션을 켜면 별도 Firebase 앱 `dustk-local`과 에뮬레이터 프로젝트
`demo-dustk`를 사용합니다. 측정값·측정소 캐시도 로컬 개발용으로 분리됩니다.

### Firebase 에뮬레이터 통합 검증

Flutter와 Node.js를 [검사 버전](./tool/check-versions.json)에 맞추고, JDK 21과
Chrome을 설치합니다. Flutter가 Chrome을 찾지 못하면 `CHROME_EXECUTABLE`에
실행 파일의 경로를 지정합니다. Windows에서 `.devtools/`의 SDK를 사용한다면 개발 셸을 열고,
저장소 루트에서 Windows PowerShell 또는 PowerShell 7로 다음 명령을 실행합니다.

```powershell
.\tool\check-firebase.ps1
```

스크립트가 잠금 파일로 의존성을 설치하고 Functions를 빌드한 뒤, 지정된 Firebase CLI 버전으로
빈 `demo-dustk` 에뮬레이터를 시작합니다. 개발용 에뮬레이터가 실행 중이면 먼저 종료해
포트 `5001`, `8080`, `8085`를 비워 둡니다. 합성 데이터로 Node 검증을 수행한 뒤
Chrome에서 Flutter 테스트 1개를 실행합니다. Node 검사에 `PASS`, Flutter 검사에 `+1: All tests passed!`가
표시됩니다. 성공하거나 검사에 실패하면 에뮬레이터를 종료합니다.
Firebase 로그인과 AirKorea 키 없이 실행할 수 있습니다. 도구·패키지 다운로드와 Chrome의
Firebase 웹 SDK 로딩에는 인터넷 연결이 필요합니다. [검증 스크립트](./tool/check-firebase.ps1)

Windows의 Flutter 3.41.8에서 CanvasKit 요청이 404를 반환하면 프로젝트 로컬 SDK에
`.\tool\patch-flutter-web-tests.ps1`을 적용하고 다시 실행합니다. GitHub Actions는
Ubuntu 러너의 Chrome으로 같은 통합 검증 명령을 실행합니다. [PR 워크플로](./.github/workflows/check.yml)

### 앱 개발용 에뮬레이터

현재 PC에는 Firebase CLI 로그인과 `functions/.secret.local` 설정이 완료되어 있습니다.
이 파일은 Git에서 제외되며 AirKorea 서비스 키와 로컬 전용 관리자 토큰을 담습니다.
다른 PC에서 준비할 때는 개발 셸에서 다음 명령으로 설정할 수 있습니다.
해당 프로젝트의 Secret Manager 읽기 권한이 필요합니다.

```powershell
npx.cmd -y firebase-tools@latest login
.\tool\configure-firebase-local.ps1
```

첫 번째 터미널에서 로컬 서버를 시작합니다.

```powershell
.\tool\dev-shell.cmd
.\tool\start-firebase.ps1
```

Emulator UI는 `http://127.0.0.1:4000`, Firestore는 `8080`, Functions는 `5001`,
Pub/Sub는 `8085` 포트를 사용합니다. 종료할 때 `Ctrl+C`를 누르면 로컬 데이터가
`.devtools/firebase-data/`에 저장됩니다. 다음 실행에서는 해당 디렉터리에
`firebase-export-metadata.json`이 있을 때 기존 데이터를 가져옵니다. [에뮬레이터 시작 스크립트](./tool/start-firebase.ps1#L9-L16)
운영 Firestore 문서를 복사하지 않고, 저장소의 측정소 목록과 합성 측정값으로
개발용 초기 데이터를 구성했습니다.

두 번째 터미널에서 Android 가상 기기에 앱을 실행합니다.

```powershell
.\tool\dev-shell.cmd
flutter devices
flutter run -d <device-id> --dart-define=USE_FIREBASE_EMULATORS=true
```

Android 가상 기기는 PC 서버에 `10.0.2.2`로 접근합니다.
USB로 연결한 실제 Android 휴대폰은 다음처럼 포트를 연결하고 실행합니다.

```powershell
adb -s <device-id> reverse tcp:8080 tcp:8080
flutter run -d <device-id> --dart-define=USE_FIREBASE_EMULATORS=true --dart-define=FIREBASE_EMULATOR_HOST=127.0.0.1
```

서버가 실행 중일 때 개발용 데이터 재생성과 기본 연결 검증을 할 수 있습니다.

```powershell
node tool/seed-firestore.mjs
node tool/verify-firebase-local.mjs
```

`node tool/verify-firebase-local.mjs --live-airkorea`는 초기 샘플을 구성한 뒤 실제
AirKorea API를 호출하고 결과를 로컬 Firestore에 기록합니다.
측정소 API는 `--live-stations`, 예약 함수의 Pub/Sub 등록은 `--check-pubsub` 옵션으로 검증합니다.
Flutter SDK 자체의 연결과 클라이언트 쓰기 차단은 아래 테스트로 확인합니다.

```powershell
flutter test --platform chrome test/firebase_emulator_test.dart --dart-define=USE_FIREBASE_EMULATORS=true
```

예약 함수는 Pub/Sub 에뮬레이터에 등록되지만, 시간에 따른 자동 실행은 운영의
Cloud Scheduler에서 처리합니다. 로컬 데이터 갱신은 HTTP 새로고침 함수로 검증합니다.

`firestore.rules`와 `firestore.indexes.json`은 기존 운영 설정을 그대로 반영한 파일입니다.
현재 규칙은 모든 문서의 공개 읽기를 허용하고 클라이언트 쓰기를 금지합니다.
새로운 비공개 데이터 컬렉션을 추가하기 전에는 읽기 범위를 검토해야 합니다.

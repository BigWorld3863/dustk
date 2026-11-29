# DUSTK

DUSTK는 빠르게 미세먼지 상태를 확인하기 위한 위치 기반 대기질 앱입니다.  
앱을 실행하면 현재 위치에서 가까운 측정소를 찾고, PM10 미세먼지와 PM2.5 초미세먼지 수치를 게임 감성 UI로 보여줍니다.

## 특징

- 현재 위치 기반 가까운 측정소 자동 선택
- PM10, PM2.5 수치와 상태를 직관적으로 표시
- 좋음, 보통, 나쁨, 매우 나쁨, 측정소 오류 상태 지원
- 측정소 점검이나 통신장애 시 `???`로 명확하게 표시
- 설정을 통해 측정값이 없을 때 주변 측정소를 보조로 사용 가능
- 사용자 커스텀 미세먼지 기준 설정 지원
- 홈 화면 위젯으로 앱을 열지 않고도 미세먼지 확인 가능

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
→ 네트워크 연결 및 위치 권한 확인
→ 최신 캐시가 있으면 우선 빠르게 대시보드 표시
→ GPS로 현재 위치 확인
→ 가장 가까운 측정소 탐색
→ Firestore에 저장된 AirKorea 최신 데이터 조회
→ PM10, PM2.5 값과 측정소 상태 검증
→ 필요 시 주변 측정소 보정
→ 미세먼지 등급 산정
→ 색상, 마스코트, 상태 메시지로 최종 표시
```

## 기술 스택

- Flutter
- Firebase Firestore
- Firebase Functions
- Geolocator
- Home Widget
- Workmanager

## Windows 개발 환경

개발 도구는 Git에서 제외된 `.devtools/`에 설치되어 있습니다.
Flutter 3.41.8(Dart 3.11.5), Node.js 24, JDK 21, Android SDK를 사용합니다.
VS Code에는 Flutter/Dart 확장이 필요합니다.

설치 후 VS Code와 터미널을 다시 열면 사용자 PATH가 적용됩니다.
기존 터미널에서 바로 작업하려면 프로젝트 루트에서 다음 명령으로 개발 셸을 여세요.

```powershell
.\tool\dev-shell.cmd
```

```powershell
flutter doctor -v
flutter pub get --enforce-lockfile
flutter analyze
flutter test
flutter emulators --launch dustk_api36
flutter devices
flutter run -d <device-id>

cd functions
npm.cmd ci
npm.cmd run build
npm.cmd run lint
```

iOS/macOS 네이티브 빌드는 macOS와 Xcode에서 진행해야 합니다.
프로젝트 폴더를 이동하면 사용자 PATH와 SDK 경로도 새 위치에 맞게 변경해야 합니다.

## Firebase 로컬 개발

기존 운영 프로젝트는 `dustk-51e83`이며, 기본 앱 실행은 이 프로젝트에 연결됩니다.
로컬 개발 옵션을 켜면 별도 Firebase 앱 `dustk-local`과 에뮬레이터 프로젝트
`demo-dustk`를 사용합니다. 측정값·측정소 캐시도 로컬 개발용으로 분리됩니다.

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
`.devtools/firebase-data/`에 저장되고 다음 실행에서 복원됩니다.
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

이 PC의 Flutter 3.41.8 SDK에는 Windows 웹 테스트의 CanvasKit URL 경로 수정을 적용했습니다.
같은 SDK를 다시 설치한 뒤 해당 파일에 404가 발생하면 개발 셸에서
`.\tool\patch-flutter-web-tests.ps1`을 실행하고 Flutter 명령을 다시 실행하세요.

예약 함수는 Pub/Sub 에뮬레이터에 등록되지만, 시간에 따른 자동 실행은 운영의
Cloud Scheduler에서 처리합니다. 로컬 데이터 갱신은 HTTP 새로고침 함수로 검증합니다.

`firestore.rules`와 `firestore.indexes.json`은 기존 운영 설정을 그대로 반영한 파일입니다.
현재 규칙은 모든 문서의 공개 읽기를 허용하고 클라이언트 쓰기를 금지합니다.
새로운 비공개 데이터 컬렉션을 추가하기 전에는 읽기 범위를 검토해야 합니다.

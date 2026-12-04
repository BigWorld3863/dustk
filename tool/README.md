# 개발 도구

## Overview

Windows 개발 환경 설정, Firebase 에뮬레이터 구동 및 검증, 앱 이미지 생성에 사용하는 스크립트입니다.

## Interface

| 스크립트 | 역할 |
| --- | --- |
| [`dev-shell.cmd`](./dev-shell.cmd), [`dev-env.ps1`](./dev-env.ps1) | 프로젝트의 `.devtools/`에 설치된 SDK와 캐시를 사용하는 개발 셸을 설정합니다. |
| [`check.ps1`](./check.ps1) | Windows PowerShell에서 기본 Flutter·Functions 검사를 실행합니다. PR 워크플로에서도 같은 스크립트를 실행합니다. |
| [`check-firebase.ps1`](./check-firebase.ps1) | 새 `demo-dustk` 에뮬레이터에서 Node 검증과 Flutter Chrome 통합 테스트를 실행합니다. Windows와 Ubuntu PR 검사에서 같은 진입점을 사용합니다. |
| [`configure-firebase-local.ps1`](./configure-firebase-local.ps1) | 권한이 있는 Firebase CLI 세션에서 AirKorea 키를 읽고 로컬 관리자 토큰을 생성해 `functions/.secret.local`을 구성합니다. |
| [`start-firebase.ps1`](./start-firebase.ps1) | Functions를 빌드하고 `demo-dustk` 프로젝트로 Functions, Firestore, Pub/Sub 에뮬레이터를 시작합니다. |
| [`seed-firestore.mjs`](./seed-firestore.mjs) | `seedLocalFirestore`로 저장소의 측정소 목록과 합성 측정값을 로컬 Firestore에 기록합니다. |
| [`set-widget-test-reading.ps1`](./set-widget-test-reading.ps1) | 로컬 `demo-dustk`의 양천구 측정소에 위젯 기기 검증용 관측값을 넣거나 지웁니다. [기기 검증](/docs/qa/android-widget-refresh.md) |
| [`verify-firebase-local.mjs`](./verify-firebase-local.mjs) | 로컬 데이터 공개 읽기, 클라이언트 쓰기 거부, 토큰 없이 호출한 새로고침 함수의 `403` 응답을 확인합니다. 옵션으로 예약 함수 등록이나 실제 AirKorea 호출을 검증합니다. |
| [`patch-flutter-web-tests.ps1`](./patch-flutter-web-tests.ps1) | 프로젝트 로컬 Flutter SDK의 Windows 웹 테스트 CanvasKit 요청 경로를 수정합니다. |
| [`generate_foreground_icon.dart`](./generate_foreground_icon.dart), [`generate_splash_logo.dart`](./generate_splash_logo.dart), [`tint_icon.dart`](./tint_icon.dart) | 각 `main`이 입력 PNG와 출력 PNG 경로를 받아 전경 아이콘, 스플래시 로고, 녹색 톤 아이콘을 생성합니다. |

## Invariants

- `check.ps1`은 `PATH`의 Flutter와 Node.js 버전을 확인한 뒤 Flutter 잠금 파일 검사, 분석, 기본 테스트와 Functions의 설치, 빌드, 린트, 수집 회귀 테스트를 순서대로 실행합니다. 첫 실패의 종료 코드로 중단합니다. [도구 버전](./check-versions.json) · [검증 스크립트](./check.ps1)
- `seedLocalFirestore`는 `FIRESTORE_EMULATOR_HOST`를 `127.0.0.1:8080`으로 고정하고 프로젝트 ID로 `demo-dustk`를 사용합니다.
- `check-firebase.ps1`은 현재 Firestore 규칙과 빌드된 Functions에 예시 비밀값을 적용한 임시 구성을 사용합니다. `emulators:exec`가 기동과 종료를 담당하고 Node 검증 성공 후 `USE_FIREBASE_EMULATORS=true`로 Chrome 테스트를 실행합니다. [통합 검증](../README.md#firebase-에뮬레이터-통합-검증)
- `configure-firebase-local.ps1`은 `functions/.secret.local`이 Git에서 제외된 경우에만 로컬 파일을 작성합니다. `start-firebase.ps1`은 이 파일이 없으면 종료합니다.
- 이미지 도구는 경로 인수 두 개가 필요합니다. 아이콘 전경과 스플래시 로고는 1024×1024 투명 캔버스에 배치하고, 색조 도구는 입력 이미지의 크기를 유지합니다.

## Side Effects

- `start-firebase.ps1`은 종료 시 에뮬레이터 데이터를 `.devtools/firebase-data/`로 내보냅니다. 다음 실행에서는 이 디렉터리에 `firebase-export-metadata.json`이 있을 때만 기존 데이터를 가져옵니다. [내보내기와 복원](./start-firebase.ps1#L10-L16)
- 통합 검사 중에 `functions/.firebase-integration-*`에 임시 파일을 만들고 종료할 때 삭제합니다. 합성 측정값은 해당 실행의 메모리에 저장합니다. [통합 검사 스크립트](./check-firebase.ps1)
- `seedLocalFirestore`와 검증 스크립트는 `stations`와 `airQualityLatest`의 샘플 문서를 덮어씁니다. `--check-pubsub`은 `.devtools/npm-global/`에 설치된 Firebase CLI의 Pub/Sub 패키지를 사용합니다. `--live-airkorea`와 `--live-stations`는 `functions/.secret.local`에서 로컬 관리자 토큰을 읽은 뒤 에뮬레이터의 함수에 실제 AirKorea 조회를 요청합니다. [검증 스크립트 옵션](./verify-firebase-local.mjs#L30-L59)
- CanvasKit 패치는 수정 전 소스 패턴이 일치할 때만 SDK를 수정합니다. 패치할 때 원본 백업이 없으면 만들고, Flutter 도구 캐시 스탬프가 있으면 삭제합니다. 패치된 패턴이 감지되면 파일을 그대로 두고, 알 수 없는 패턴이면 오류를 냅니다. 이미지 도구는 필요한 출력 폴더를 만들고 지정된 PNG 파일을 씁니다. [CanvasKit 패치 분기](./patch-flutter-web-tests.ps1#L6-L19)

## Verification

저장소 루트에서 `./tool/check.ps1`로 기본 검사를, `./tool/check-firebase.ps1`로 통합 검사를 실행합니다. 별도로 기동한 개발용 에뮬레이터는 `node tool/verify-firebase-local.mjs`로 확인할 수 있습니다. [기본 검증](../README.md#system-verification) · [통합 검증](../README.md#firebase-에뮬레이터-통합-검증)

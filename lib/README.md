# Flutter 앱

## Overview

DUSTK의 Flutter 진입점과 플랫폼별 Firebase 설정을 담습니다. 시작 화면에서 측정값을 준비하고 대시보드에서 위치 기반 대기질과 사용자 설정을 표시합니다.

## Interface

- [`main`](./main.dart)은 Flutter 바인딩, `initializeFirebase`, `HomeWidgetBackgroundRefresh.initialize`를 순서대로 실행한 뒤 `DustkApp`을 시작합니다.
- [`DefaultFirebaseOptions.currentPlatform`](./firebase_options.dart)은 웹, Android, iOS, macOS, Windows의 Firebase 설정을 선택합니다.
- [앱 초기화](./app/README.md) · `DustkApp`, Firebase와 Firestore 연결
- [데이터 접근](./data/README.md) · 위치 및 측정소 조회, 캐시, 설정 저장, 홈 화면 위젯 동기화
- [데이터 모델](./models/README.md) · 측정값, 측정소, 대기질 등급과 기준
- [화면](./screens/README.md) · 부팅 화면과 대시보드의 상태 전환
- [테마](./theme/README.md) · 터미널 테마와 등급별 색상
- [UI 컴포넌트](./widgets/README.md) · CRT 효과, 대시보드 표시, 설정 입력

## Invariants

- `main`은 Firebase와 홈 화면 위젯 백그라운드 작업 초기화가 완료된 뒤 `runApp`을 호출합니다.
- `DefaultFirebaseOptions.currentPlatform`은 웹 여부를 우선 확인합니다. Linux와 지원되지 않는 대상에서는 `UnsupportedError` 예외를 던집니다.

## Side Effects

- `main`은 Firebase를 초기화하고 Android에서 홈 화면 위젯 주기 작업 등록을 시도한 다음 Flutter UI를 시작합니다. 예약 작업 등록 조건은 [데이터 접근 계약](./data/README.md)에 있습니다.

## Verification

저장소 루트에서 `flutter analyze`와 `flutter test`를 실행합니다.

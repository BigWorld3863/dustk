# 앱 진입과 Firebase 초기화

## Overview

앱의 최상위 위젯과 Firebase 연결을 구성합니다. `main()`은 Flutter 바인딩을 준비하고 Firebase와 홈 위젯 백그라운드 갱신 초기화를 차례로 기다린 뒤 `DustkApp`을 실행합니다. [main.dart](../main.dart#L7)

## Interface

- `DustkApp.build()`는 `buildTerminalTheme()`을 적용한 `MaterialApp`을 만들고 `BootSequenceScreen`을 첫 화면으로 지정합니다. [dustk_app.dart](./dustk_app.dart#L6)
- `initializeFirebase()`는 선택한 Firebase 앱을 반환합니다. `useFirebaseEmulators`는 컴파일 시점의 `USE_FIREBASE_EMULATORS` 값을 사용하며, `applicationFirestore`는 해당 모드의 Firestore 클라이언트를 반환합니다. [firebase_bootstrap.dart](./firebase_bootstrap.dart#L7)

## Invariants

- 초기화할 앱 이름은 기본 모드에서 `[DEFAULT]`, 에뮬레이터 모드에서 `dustk-local`입니다. 이름이 같은 앱이 이미 있으면 `initializeFirebase()`는 그 앱을 재사용합니다. `applicationFirestore`로 에뮬레이터용 클라이언트를 얻으려면 먼저 `dustk-local`이 초기화되어 있어야 합니다. [firebase_bootstrap.dart](./firebase_bootstrap.dart#L10)
- 에뮬레이터 호스트는 비어 있지 않은 `FIREBASE_EMULATOR_HOST` 값을 우선 사용합니다. 기본값은 Android 네이티브에서 `10.0.2.2`, 그 외에서는 `127.0.0.1`이며 포트는 `8080`입니다. [firebase_bootstrap.dart](./firebase_bootstrap.dart#L36)

## Side Effects

- 새 Firebase 앱이 필요하면 기본 모드에서 `DefaultFirebaseOptions.currentPlatform`으로 초기화합니다. 에뮬레이터 모드에서는 `demo-dustk` 프로젝트의 이름 있는 앱을 초기화하고, 이 앱의 Firestore에서 로컬 영속 캐시와 자동 호스트 매핑을 끄고 에뮬레이터를 지정합니다. [firebase_bootstrap.dart](./firebase_bootstrap.dart#L20)

## Verification

- 저장소 루트에서 `flutter analyze`와 `flutter test`를 실행합니다.

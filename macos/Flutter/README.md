# macOS Flutter 플러그인 등록

## Overview

Flutter 도구가 생성한 등록 코드와 빌드 설정을 macOS Runner에 연결한다.

## Interface

- `GeneratedPluginRegistrant.swift:RegisterGeneratedPlugins(registry:)`는 `FlutterPluginRegistry`를 받는다. `macos/Runner/MainFlutterWindow.swift`의 `awakeFromNib`이 창의 Flutter 컨트롤러를 넘겨 호출한다.

## Invariants

- `Flutter-Debug.xcconfig`와 `Flutter-Release.xcconfig`는 둘 다 Flutter 도구가 생성하는 `ephemeral/Flutter-Generated.xcconfig`를 포함한다.
- `GeneratedPluginRegistrant.swift`의 등록 목록은 `cloud_firestore`, `connectivity_plus`, `firebase_core`, `geolocator_apple`, `package_info_plus`, `shared_preferences_foundation` 모듈의 네이티브 구현에 대응한다.

## Side Effects

- `GeneratedPluginRegistrant.swift:RegisterGeneratedPlugins`는 각 플러그인 이름으로 registrar를 가져와 전달받은 Flutter 레지스트리에 등록한다.

## Verification

- 저장소 루트에서 `flutter analyze`와 `flutter test`로 공통 Flutter 검사와 테스트를 실행한다.

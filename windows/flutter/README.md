# Windows Flutter 빌드 및 등록

## Overview

Flutter 도구가 생성한 엔진 설정과 C++ 래퍼를 Windows 빌드에 연결하고 러너의 플러그인 등록을 제공한다.

## Interface

- `generated_plugin_registrant.h:RegisterPlugins`는 `flutter::PluginRegistry*`를 받는다. `windows/runner/flutter_window.cpp`의 `FlutterWindow::OnCreate`가 엔진을 넘겨 이 함수를 호출한다.
- `CMakeLists.txt`는 `flutter`, `flutter_wrapper_app`, `flutter_wrapper_plugin`, `flutter_assemble` 타깃을 정의한다.

## Invariants

- `CMakeLists.txt`는 `ephemeral/generated_config.cmake`를 포함하고 `FLUTTER_TARGET_PLATFORM`이 정의되지 않았을 때 `windows-x64`를 사용한다.
- `generated_plugins.cmake`의 `FLUTTER_PLUGIN_LIST`는 `cloud_firestore`, `connectivity_plus`, `firebase_core`, `geolocator_windows`로 구성된다. `jni`는 `FLUTTER_FFI_PLUGIN_LIST`에 따로 지정되어 있다.

## Side Effects

- `generated_plugin_registrant.cc:RegisterPlugins`는 레지스트리에서 각 registrar를 가져와 Cloud Firestore, Connectivity Plus, Firebase Core, Geolocator를 등록한다.
- `CMakeLists.txt:flutter_assemble`은 Flutter SDK의 `tool_backend.bat`를 호출해 엔진 DLL, 헤더와 C++ 래퍼 소스를 생성한다. `generated_plugins.cmake`는 플러그인을 빌드에 추가하고 번들 대상 라이브러리를 모은다.

## Verification

- 저장소 루트에서 `flutter analyze`와 `flutter test`로 공통 Flutter 검사와 테스트를 실행한다.

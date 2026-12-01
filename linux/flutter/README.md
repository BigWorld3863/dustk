# Linux Flutter 빌드 및 등록

## Overview

Flutter 도구가 생성한 엔진 설정을 CMake에 연결하고 GTK 러너가 호출하는 플러그인 등록 함수를 제공한다.

## Interface

- `generated_plugin_registrant.h:fl_register_plugins`는 `FlPluginRegistry*`를 받는다. 현재 `generated_plugin_registrant.cc:fl_register_plugins`의 본문은 비어 있다.
- `CMakeLists.txt`는 `flutter` 인터페이스 라이브러리와 `flutter_assemble` 타깃을 제공한다. 상위 CMake에 `FLUTTER_LIBRARY`, `FLUTTER_ICU_DATA_FILE`, `PROJECT_BUILD_DIR`, `AOT_LIBRARY`를 전달한다.

## Invariants

- `CMakeLists.txt`는 `ephemeral/generated_config.cmake`와 GTK 3, GLib, GIO에 의존한다. `add_dependencies(flutter flutter_assemble)`로 엔진 파일을 준비하는 순서를 지정한다.
- `generated_plugins.cmake`의 `FLUTTER_PLUGIN_LIST`는 비어 있고 `FLUTTER_FFI_PLUGIN_LIST`에는 `jni`가 지정되어 있다.

## Side Effects

- `CMakeLists.txt:flutter_assemble`은 Flutter SDK의 `tool_backend.sh`를 호출해 엔진 라이브러리와 헤더를 생성한다.
- `generated_plugins.cmake`는 `jni`의 Linux 하위 프로젝트를 빌드에 추가하고 번들 대상 라이브러리를 `PLUGIN_BUNDLED_LIBRARIES`에 모은다.

## Verification

- 저장소 루트에서 `flutter analyze`와 `flutter test`로 공통 Flutter 검사와 테스트를 실행한다.

# Windows

## Overview

`CMakeLists.txt`가 Win32 Flutter 호스트를 `dustk` 실행 파일로 구성한다. 설치 단계는 Flutter 엔진 라이브러리와 `data` 디렉터리를 실행 파일 옆에 배치한다.

설치할 때 `data/flutter_assets`를 통째로 교체하고, 플러그인 라이브러리와 네이티브 자산을 실행 파일 옆에 복사한다. Profile 및 Release 설치에는 `data` 아래에 AOT 라이브러리도 포함한다. [CMake 설치 규칙](./CMakeLists.txt#L84-L107)

## Subdirectories & Boundaries

- `flutter`는 엔진 빌드 연결, C++ 래퍼와 생성된 플러그인 등록 코드를 제공한다. [flutter](./flutter/README.md)
- `runner`는 Win32 창과 Flutter 화면, 메시지 루프를 구현한다. [runner](./runner/README.md)

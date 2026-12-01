# Linux

## Overview

`CMakeLists.txt`가 GTK 3 기반 Flutter 호스트를 `dustk` 실행 파일로 구성한다. 중간 실행 파일은 `intermediates_do_not_run`에 두고, 설치 단계에서 기존 `bundle` 디렉터리를 지운 뒤 실행 파일과 `data`, `lib`를 배치한다. [CMake 번들 규칙](./CMakeLists.txt#L64-L101)

현재 Linux에서 앱을 시작하면 `DefaultFirebaseOptions.currentPlatform`이 `UnsupportedError`를 던진다. 운영 모드와 에뮬레이터 모드 모두 이 설정을 사용한다. [플랫폼별 Firebase 설정](/lib/firebase_options.dart#L19-L36) · [Firebase 초기화](/lib/app/firebase_bootstrap.dart#L14-L33)

## Subdirectories & Boundaries

- `flutter`는 Flutter 엔진 빌드 연결과 생성된 플러그인 등록 코드를 관리한다. [flutter](./flutter/README.md)
- `runner`는 GTK 애플리케이션과 Flutter 뷰를 시작한다. [runner](./runner/README.md)

# Android

## Overview

Flutter 앱과 Android 홈 화면 위젯을 빌드하는 Gradle 프로젝트다. `settings.gradle.kts`는 `local.properties`의 `flutter.sdk`에서 Flutter Gradle 도구를 불러오고 `:app` 모듈을 포함한다. `build.gradle.kts`는 모듈의 산출물 경로를 저장소의 `build/` 아래로 설정하며, 루트 Gradle `clean` 작업은 이 공용 빌드 디렉터리를 삭제한다. [Gradle 빌드 설정](./build.gradle.kts)

## Subdirectories & Boundaries

- `app`은 Flutter 액티비티, 홈 화면 위젯 제공자와 리소스를 Android 애플리케이션으로 묶는다. [app](./app/README.md)

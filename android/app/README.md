# Android 앱 모듈

## Overview

`build.gradle.kts`가 Android 애플리케이션, Google Services, Kotlin, Flutter Gradle 플러그인을 설정한다. `namespace`와 `applicationId`는 `com.example.dustk`이며 Java와 Kotlin 타깃은 17이다. SDK 및 앱 버전 값은 Flutter Gradle 설정에서 가져온다.

현재 `release` 빌드는 `signingConfigs.getByName("debug")`로 디버그 키를 사용한다. [Android 앱 빌드 설정](./build.gradle.kts#L36-L41)

## Subdirectories & Boundaries

- `src`에는 앱 및 홈 화면 위젯의 Android 소스 세트가 있다. [src](./src/README.md)

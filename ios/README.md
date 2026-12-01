# iOS

## Overview

`Runner.xcodeproj/project.pbxproj`의 `Runner` 애플리케이션 타깃이 iOS Flutter 호스트를 빌드한다. Xcode 빌드 단계의 `xcode_backend.sh`가 Flutter 코드 빌드와 엔진 포함을 처리한다.

Runner의 최소 iOS 배포 대상은 `13.0`이고 앱 번들 ID는 `com.example.dustk`다. [Xcode 빌드 설정](./Runner.xcodeproj/project.pbxproj#L345-L379)

## Subdirectories & Boundaries

- `Runner`는 앱과 씬의 수명 주기, 엔진 초기화 시 플러그인 등록, 스토리보드 설정을 담당한다. [Runner](./Runner/README.md)

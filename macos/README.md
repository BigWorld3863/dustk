# macOS

## Overview

`Runner.xcodeproj/project.pbxproj`의 `Runner` 애플리케이션 타깃이 AppKit 기반 Flutter 호스트를 구성한다. Xcode 빌드 단계는 `macos_assemble.sh`를 호출해 Flutter를 빌드하고 앱에 포함한다.

프로젝트의 최소 macOS 배포 대상은 `10.15`이고 앱 번들 ID는 `com.example.dustk`다. [Xcode 빌드 설정](./Runner.xcodeproj/project.pbxproj#L451-L468) · [앱 식별자](./Runner/Configs/AppInfo.xcconfig#L7-L13)

## Subdirectories & Boundaries

- `Flutter`는 Flutter 도구가 생성한 플러그인 등록 코드와 빌드 설정을 제공한다. [Flutter](./Flutter/README.md)
- `Runner`는 AppKit 진입점과 Flutter 화면을 담는 창을 구현한다. [Runner](./Runner/README.md)

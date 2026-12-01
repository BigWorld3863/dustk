# Android 앱 소스 세트

## Overview

공통 앱 코드와 리소스는 `main` 소스 세트에 있다. 모든 변형에 적용되는 `main/AndroidManifest.xml`이 인터넷 권한을 선언한다. `debug/AndroidManifest.xml`과 `profile/AndroidManifest.xml`도 이 권한을 선언한다. [공용 매니페스트](./main/AndroidManifest.xml#L1-L5)

## Subdirectories & Boundaries

- `main`은 앱 진입점과 위젯 등록, 네이티브 코드, 리소스를 묶는다. [main](./main/README.md)

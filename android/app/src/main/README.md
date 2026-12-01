# Android 앱 메인 소스 세트

## Overview

`AndroidManifest.xml`은 Flutter 런처인 `.MainActivity`와 `APPWIDGET_UPDATE`를 받는 `.DustkHomeWidgetProvider`를 등록한다. `res/xml/dustk_home_widget.xml`은 `home_screen` 위젯의 기본 레이아웃과 크기 조절 조건을 정의하며, `res/layout`에는 일반 및 compact 레이아웃이 있다.

`updatePeriodMillis`는 Android 위젯에 한 시간 간격의 화면 갱신을 요청한다. Dart의 Workmanager 작업은 별도로 30분 간격의 측정값 조회를 요청한다. [위젯 제공자 설정](./res/xml/dustk_home_widget.xml#L1-L13) · [Dart 백그라운드 작업](/lib/data/README.md#side-effects)

## Subdirectories & Boundaries

- `kotlin`은 매니페스트에 등록된 앱 진입점과 홈 화면 위젯 제공자를 구현한다. [kotlin](./kotlin/README.md)

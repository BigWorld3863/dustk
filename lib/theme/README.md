# 터미널 테마

## Overview

앱에서 사용하는 Material 테마와 미세먼지 등급별 기본색을 정의한다. CRT와 터미널 위젯이 사용하는 명도 변형도 이 모듈에서 계산한다.

## Interface

- [색상 상수](./terminal_theme.dart#L5)는 `terminalGreen`, `terminalDim`, `terminalFaint`, `terminalBlack`, `terminalAmber`, `terminalBlue`, `terminalOrange`, `terminalRed`, `terminalSilver`를 제공한다.
- [`colorForAirGrade(AirGrade grade)`](./terminal_theme.dart#L15)는 등급에 대응하는 `Color`를 반환한다.
- [`dimForTerminalColor(Color color)`](./terminal_theme.dart#L23)와 [`faintForTerminalColor(Color color)`](./terminal_theme.dart#L27)는 같은 기준색의 어두운 변형을 반환한다.
- [`buildTerminalTheme()`](./terminal_theme.dart#L31)는 앱에서 사용할 `ThemeData`를 반환한다.

## Invariants

- [`colorForAirGrade`](./terminal_theme.dart#L15)는 `clear`를 `terminalBlue`, `normal`을 `terminalGreen`, `bad`를 `terminalOrange`, `critical`을 `terminalRed`, `sensorError`를 `terminalSilver`에 대응시킨다.
- [`dimForTerminalColor`와 `faintForTerminalColor`](./terminal_theme.dart#L23)는 `terminalBlack`에서 입력색까지 각각 0.62와 0.34로 선형 보간한다.
- [`buildTerminalTheme`](./terminal_theme.dart#L31)는 Material 3 다크 테마, 고정폭 글꼴, 검은색 스캐폴드 배경, `terminalGreen` 기본색, `terminalBlack` 표면색을 설정한다.

## Side Effects

없음. 공개 함수는 색상을 계산하거나 테마 객체를 생성해 반환한다.

## Verification

저장소 루트에서 `flutter analyze`와 `flutter test`를 실행한다.

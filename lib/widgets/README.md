# 터미널 및 대시보드 위젯

## Overview

부팅 화면과 대시보드에서 공유하는 CRT 표현 요소와 대시보드 전용 표시 및 설정 위젯을 제공한다. 설정 위젯은 사용자 입력을 검증한 뒤 콜백으로 변경을 전달한다.

## Interface

- [`TerminalPanel`](./crt_widgets.dart#L7), [`TerminalText`](./crt_widgets.dart#L49), [`TerminalLine`](./crt_widgets.dart#L95)은 패널, 고정폭 텍스트, 구분선을 그린다.
- [`CrtGlass`](./crt_widgets.dart#L105), [`CrtBackdrop`](./crt_widgets.dart#L142), [`CrtOverlay`](./crt_widgets.dart#L190), [`CrtBootTransition`](./crt_widgets.dart#L258)은 CRT 테두리, 배경, 주사선 오버레이, 부팅 전환을 구성한다. [`CrtBackdropPainter`](./crt_widgets.dart#L156), [`CrtOverlayPainter`](./crt_widgets.dart#L206), [`BootFlashPainter`](./crt_widgets.dart#L308)는 배경, 오버레이, 전환 효과를 그린다.
- [`TerminalHeader`](./dashboard_sections.dart#L12)는 일반 대시보드에서 측정소, 위치 확인 상태와 갱신 시각을 표시한다. 오프라인 모드에서는 전달받은 캐시 상태와 관측 시각, 재시도 제어를 표시한다. [`TerminalRule`](./dashboard_sections.dart#L90)은 제목이 있는 구분선을 제공한다.
- [`StatusKernel`](./dashboard_sections.dart#L116), [`TerminalHazardBar`](./dashboard_sections.dart#L182), [`TerminalBarPainter`](./dashboard_sections.dart#L279), [`TerminalStatusStamp`](./dashboard_sections.dart#L307)은 등급, 위험도 막대와 눈금, 등급별 아이콘을 표시한다.
- [`DustMetrics`](./dashboard_sections.dart#L355), [`DustMetricBlock`](./dashboard_sections.dart#L388), [`TerminalMascot`](./dashboard_sections.dart#L458)은 PM10 및 PM2.5 수치, 등급별 마스코트와 권고 문구를 표시한다.
- [`GradeCommandRow`](./dashboard_sections.dart#L541), [`TerminalCommandButton`](./dashboard_sections.dart#L574), [`KernelLog`](./dashboard_sections.dart#L615)은 등급 선택과 모의 모드 제어에 쓰이는 표시 및 버튼을 제공한다. [`TerminalActionButton`](./dashboard_sections.dart#L1265)은 `RETRY` 등 패널의 동작을 실행한다.
- [`DashboardSettingsPanel`](./dashboard_sections.dart#L687)은 `AirQualityStandardSettings`를 받고 `onModeChanged`, `onCustomApplied`, `onNearbyStationFallbackChanged`, `onHomeWidgetPinRequested`로 사용자 입력을 호출자에게 전달한다.

## Invariants

- [`TerminalText`](./crt_widgets.dart#L49)는 명시된 색상이 없으면 현재 테마의 기본색을 사용한다. [`CrtOverlay`](./crt_widgets.dart#L190)와 [`CrtBootTransition`의 플래시](./crt_widgets.dart#L258)는 `IgnorePointer`로 포인터 입력을 통과시킨다.
- [`StatusKernel`](./dashboard_sections.dart#L116)은 유효한 PM10과 PM2.5를 각각 150과 75로 나눈 뒤, 그중 큰 비율을 0에서 1 사이로 제한해 위험도 막대에 전달한다. [`DustMetrics`](./dashboard_sections.dart#L355)도 각각 같은 분모를 사용하며, [`DustMetricBlock`](./dashboard_sections.dart#L388)은 유효하지 않은 수치를 `???`로 표시하고 해당 막대 값은 0으로 설정한다.
- [`_DashboardSettingsPanelState._apply`](./dashboard_sections.dart#L1032)는 PM10과 PM2.5 각각에 대해 `0 ≤ GOOD < NORMAL < BAD`를 만족할 때만 적용 콜백을 호출한다. [`_reset`](./dashboard_sections.dart#L1025)은 입력값을 `AirQualityThresholds.korea`로 되돌리며, 기준값 적용은 `APPLY`에서 처리한다.
- 임계값 편집기는 사용자 지정 모드에서만 표시한다. 숫자 칸은 최대 네 자리 입력을 허용하며, 슬라이더는 인접한 기준값을 바탕으로 이동 범위를 정한다. [편집기 표시](./dashboard_sections.dart#L864-L889) · [슬라이더 범위](./dashboard_sections.dart#L1153-L1174) · [숫자 입력](./dashboard_sections.dart#L1214-L1231)
- [`_DashboardSettingsPanelState._requestHomeWidgetPin`](./dashboard_sections.dart#L1052)은 요청이 진행 중이면 중복 호출을 건너뛰고, 콜백이 `false`를 반환하면 홈 화면에서 직접 추가하라는 안내를 표시한다.

## Side Effects

- [`TerminalStatusStamp`](./dashboard_sections.dart#L307)는 등급에 맞는 앱 번들의 `assets/images/icon_01.png`부터 `icon_05.png`까지의 아이콘 중 하나를 읽는다.
- [`DashboardSettingsPanel`](./dashboard_sections.dart#L687)은 패널의 펼침 상태, 임계값 입력과 유효성 오류, 홈 화면 위젯 요청 상태를 관리한다. [`_revealExpandedContent`](./dashboard_sections.dart#L1004)는 패널이나 편집기를 펼친 뒤 보이는 위치로 스크롤하고, [`_apply`](./dashboard_sections.dart#L1032)는 유효한 입력을 적용할 때 포커스를 해제한다.

## Verification

저장소 루트에서 `flutter analyze`와 `flutter test`를 실행한다.

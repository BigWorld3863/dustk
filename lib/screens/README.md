# 화면

## Overview

부팅 화면이 기준 설정과 첫 측정값을 준비한 뒤 대시보드를 표시한다. 대시보드는 측정소 데이터 구독, 위치 확인, 새로고침, 대기질 기준 설정, 홈 화면 위젯 연동을 조율한다.

## Interface

- [`BootSequenceScreen({key})`](./boot_sequence_screen.dart#L17)는 부팅 진행 상태를 표시하고, 초기 측정값을 얻으면 `CrtBootTransition`으로 대시보드를 표시한다. 측정값을 얻지 못하면 오류 로그와 `RETRY` 버튼을 표시한다.
- [`DustDashboardScreen({key, initialReading, initialStandardSettings})`](./dust_dashboard_screen.dart#L21)는 선택적인 초기 측정값과 기준 설정을 받아 미세먼지 상태를 표시한다. 초기 기준 설정을 생략하면 `AirQualityStandardSettings()`를 사용한다.

## Invariants

- [`_loadInitialReading`](./boot_sequence_screen.dart#L127)은 Firebase 앱이 없으면 내장 측정값을 반환하고, Firebase 앱이 있지만 네트워크 연결이 없으면 실패를 반환한다. 연결되면 만료되지 않은 캐시를 우선 사용한다. 주변 측정소 대체 설정이 켜져 있으면 캐시의 PM10과 PM2.5가 모두 유효해야 한다. 사용할 수 있는 캐시가 없으면 마지막으로 알려진 위치를 우선하는 조회를 요청한다.
- [`_completeWhenReady`](./boot_sequence_screen.dart#L75)는 기준 설정을 먼저 불러오고, 데이터 준비와 최소 1.5초 대기가 끝나면 결과에 따른 부팅 로그를 표시한다. 초기 측정값이 있는 경우에만 대시보드로 전환한다.
- `_refreshLocation`은 수동 새로고침 결과를 반영하기 전에 최소 2초를 기다린다. 기존 측정소 코드가 있으면 현재 측정소의 결과를 먼저 반영한다. 뒤이은 최근접 측정소 보정이 실패하면 이미 표시한 결과를 유지한다. 네트워크 확인이나 첫 조회가 실패하면 `NO SIGNAL`을 표시한다. 실시간 구독 오류에서는 대시보드가 보관 중인 `_liveReading`을 유지하며, 이 값이 `null`이면 `NO SIGNAL`을 선택한다. [수동 새로고침](./dust_dashboard_screen.dart#L125-L205) · [구독 오류 처리](./dust_dashboard_screen.dart#L356-L382)
- [`_applyStandard`](./dust_dashboard_screen.dart#L328)는 측정소 코드가 있는 실시간 측정값의 등급을 활성 기준으로 다시 계산한다. 모의 측정값과 측정소 코드가 빈 값은 원래 등급을 사용한다. [`_buildThemedDashboard`](./dust_dashboard_screen.dart#L394)는 표시하는 등급에 맞춰 화면의 테마 기본색을 설정한다.
- [`_DashboardFrameState.build`](./dust_dashboard_screen.dart#L756)는 디버그 빌드에서 등급 선택과 모의 모드 제어를 표시한다.
- 당겨서 새로고침은 스크롤이 맨 위일 때 아래로 움직인 거리를 누적한다. 포인터를 떼거나 입력이 취소되면 `_finishPull`이 누적 값 `64` 도달 여부와 진행 중인 갱신 여부를 확인한 뒤 새로고침을 요청한다. [당김 거리와 포인터 처리](./dust_dashboard_screen.dart#L867-L935)

## Side Effects

- 부팅과 대시보드는 `AirQualityRepository`로 측정값을 조회하고 `AirQualityCacheStore`에 조회 결과를 기록한다. Firebase가 초기화된 대시보드는 첫 프레임 뒤 [최근접 측정소 보정](./dust_dashboard_screen.dart#L207)을 한 번 시작한다. Firebase 앱이 있고 현재 측정값의 측정소 코드가 `null`이 아니면 [측정소 스트림](./dust_dashboard_screen.dart#L357)을 구독한다.
- 대시보드는 변경된 기준과 주변 측정소 대체 설정을 [비동기로 저장](./dust_dashboard_screen.dart#L342)한다. [대체 설정 변경](./dust_dashboard_screen.dart#L296) 시 이미 실시간 측정값을 보유하고 있으면 새로고침도 요청한다.
- [`_syncHomeWidget`](./dust_dashboard_screen.dart#L441)은 모의 모드가 꺼져 있고 이전과 다른 측정값이 표시되면 `HomeWidgetSync.updateReading`을 요청한다. [`_requestHomeWidgetPin`](./dust_dashboard_screen.dart#L352)은 사용자가 홈 화면 위젯 추가 버튼을 누르면 고정 요청을 전달한다.
- [`_handleBackPressed`](./dust_dashboard_screen.dart#L450)는 뒤로 가기를 가로채 종료 확인 대화상자를 연다. 대화상자에서 `EXIT`를 누르거나 시스템 뒤로 가기로 대화상자를 닫으면 `SystemNavigator.pop`을 호출한다.

## Verification

저장소 루트에서 `flutter analyze`와 `flutter test`를 실행한다.

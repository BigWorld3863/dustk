# 화면

## Overview

부팅 화면이 기준 설정과 첫 측정값을 준비한 뒤 대시보드를 표시한다. 대시보드는 측정소 데이터 구독, 위치 확인, 새로고침, 대기질 기준 설정, 홈 화면 위젯 연동을 조율한다.

## Interface

- [`BootSequenceScreen`](./boot_sequence_screen.dart#L17)은 부팅 진행 상태를 표시하고, 초기 측정값을 얻으면 `CrtBootTransition`으로 대시보드를 표시한다. 측정값을 얻지 못하면 오류 로그와 `RETRY` 버튼을 표시한다.
- [`DustDashboardScreen`](./dust_dashboard_screen.dart#L21)은 선택적인 초기 측정값과 기준 설정을 받아 미세먼지 상태를 표시한다. 초기 기준 설정을 생략하면 `AirQualityStandardSettings()`를 사용한다. `initiallyOffline`이 참이면 초기 측정값을 캐시로 표시한다. 두 화면의 선택 인자인 `repository`, `cacheStore`, `now`는 조회, 캐시와 시계의 기본 구현을 바꿀 수 있다.

## Invariants

- [`_loadInitialReading`](./boot_sequence_screen.dart#L144)은 Firebase 앱이 없으면 내장 측정값을 반환한다. 연결 유형이 없으면 읽을 수 있는 최근 관측 캐시로 오프라인 대시보드를 열고, 캐시가 없으면 부팅 오류와 `RETRY`를 표시한다. 부팅 화면에서 재시도하면 연결과 캐시를 다시 확인한다.
- 연결 유형이 있으면 최신 캐시를 우선 사용한다. 주변 측정소 대체 설정이 켜져 있으면 캐시의 PM10과 PM2.5가 모두 유효해야 한다. 사용할 캐시가 없으면 마지막으로 알려진 위치를 우선하는 조회를 요청한다. 초기 측정값이 있는 경우에만 대시보드로 전환하며, 기준 설정과 측정값을 준비하고 최소 1.5초가 지난 뒤 결과에 따른 부팅 로그를 표시한다. [부팅 처리](./boot_sequence_screen.dart#L86)
- 오프라인 대시보드는 읽을 수 있는 `dataTime`이 최근 측정 기준 시각부터 현재 시각 사이에 있으면 `OFFLINE / CACHED`, 그 외에는 `OFFLINE / STALE`을 표시한다. `OBSERVED`에 실제 관측 시각 또는 `UNKNOWN`을 표시하며, 무효 농도는 `???`로 표시한다. 매시 16분의 기준 전환과 앱이 다시 활성화된 시점에 상태를 갱신한다. [시각 갱신](./dust_dashboard_screen.dart#L156) · [화면 표시](./dust_dashboard_screen.dart#L541) · [오프라인 정책](../../docs/designs/offline-startup.md)
- 오프라인 대시보드에서는 `RETRY`와 당겨서 새로고침이 같은 재시도를 실행한다. 연결이 있으면 현재 위치에서 가까운 측정소를 조회한다. 조회와 저장이 성공하면 일반 대시보드로 전환한다. 실패하면 캐시 관측과 시각을 유지하며 진행 중에는 중복 요청을 막는다. 대체 설정을 바꾸면 진행 중인 조회 결과를 버린다. 저장을 시작한 결과는 계속 처리한다. [캐시 재시도](./dust_dashboard_screen.dart#L183) · [대체 설정](./dust_dashboard_screen.dart#L427)
- 일반 대시보드의 `_refreshLocation`은 수동 새로고침 결과를 반영하기 전에 최소 2초를 기다린다. 표시 중인 측정소 코드가 있으면 해당 조회와 최근접 조회를 함께 시작한다. 현재 코드 조회가 성공하면 그 관측을 먼저 반영한다. 최근접 조회까지 성공하면 위치를 보정하고, 최근접 조회만 실패하면 먼저 표시한 값을 유지한다. 대체 설정이 켜져 있고 현재 코드 조회만 실패하면 최근접 결과를 표시한다. 대체가 꺼져 있으면 현재 코드 조회 실패 시 `NO SIGNAL`을 표시한다. [수동 새로고침](./dust_dashboard_screen.dart#L232)
- 일반 대시보드에서 사용할 측정소 코드가 없으면 최근접 조회만 실행한다. 연결이 없거나 사용할 수 있는 조회 결과가 없으면 `NO SIGNAL`을 표시하고 마지막 관측 캐시를 유지한다. 대체 설정을 바꾸면 새 갱신을 시작하고, 갱신 결과를 적용할 때 요청 번호를 확인한다. [첫 위치 보정](./dust_dashboard_screen.dart#L334) · [대체 설정](./dust_dashboard_screen.dart#L427)
- 실시간 구독에서 현재 측정소 코드와 일치하는 관측값을 반영한다. 구독이 바뀌는 동안에는 선택된 관측값을 표시한다. 구독 오류에서는 대시보드가 보관 중인 `_liveReading`을 유지하며, 이 값이 `null`이면 `NO SIGNAL`을 선택한다. [구독과 표시](./dust_dashboard_screen.dart#L494)
- [`_applyStandard`](./dust_dashboard_screen.dart#L465)는 측정소 코드가 있는 관측의 등급을 활성 기준으로 다시 계산한다. 모의 측정값과 측정소 코드가 빈 값은 원래 등급을 사용한다. [`_buildThemedDashboard`](./dust_dashboard_screen.dart#L541)는 표시하는 등급에 맞춰 화면의 테마 기본색을 설정한다.
- [`_DashboardFrameState.build`](./dust_dashboard_screen.dart#L945)는 디버그 빌드의 일반 대시보드에 등급 선택과 모의 모드 제어를 표시한다.
- 당겨서 새로고침은 스크롤이 맨 위일 때 아래로 움직인 거리를 누적한다. 포인터를 떼거나 입력이 취소되면 `_finishPull`이 누적 값 `64` 도달 여부와 진행 중인 갱신 여부를 확인한 뒤 새로고침을 요청한다. [당김 거리와 포인터 처리](./dust_dashboard_screen.dart#L1074)

## Side Effects

- 부팅과 대시보드는 `AirQualityRepository`로 측정값을 조회하고 `AirQualityCacheStore`에 조회 결과를 기록한다. 일반 대시보드에서 Firebase가 초기화돼 있으면 첫 프레임 뒤 [최근접 측정소 보정](./dust_dashboard_screen.dart#L334)을 시작하고, 측정소 코드가 있을 때 [측정소 스트림](./dust_dashboard_screen.dart#L494)을 구독한다. 오프라인 대시보드는 위치 보정, 측정소 구독, 캐시 재저장과 위젯 동기화를 시작하지 않는다. 성공한 수동 재시도가 첫 위치 보정을 겸하고 조회한 측정소의 구독과 위젯 동기화를 시작한다.
- 대시보드는 변경된 기준과 주변 측정소 대체 설정을 [비동기로 저장](./dust_dashboard_screen.dart#L479)한다. 일반 대시보드에서 Firebase가 초기화됐거나 표시 중인 관측이 있으면 대체 설정 변경 시 새로고침도 요청한다.
- [`_syncHomeWidget`](./dust_dashboard_screen.dart#L624)은 일반 대시보드에서 모의 모드가 꺼져 있고 이전과 다른 측정값이 표시되면 `HomeWidgetSync.updateReading`을 요청한다. 사용자가 홈 화면 위젯 추가 버튼을 누르면 고정 요청을 전달한다.
- [`_handleBackPressed`](./dust_dashboard_screen.dart#L633)는 뒤로 가기를 가로채 종료 확인 대화상자를 연다. 대화상자에서 `EXIT`를 누르거나 시스템 뒤로 가기로 대화상자를 닫으면 `SystemNavigator.pop`을 호출한다.

## Verification

저장소 루트에서 `./tool/check.ps1`을 실행한다. `flutter test --no-pub test/offline_startup_test.dart test/dust_dashboard_refresh_test.dart`는 합성 응답으로 캐시 상태별 부팅과 관측 시각, 오프라인 재시도, 온라인 갱신 순서와 `NO SIGNAL` 이후 복구를 검증한다. [오프라인 회귀 테스트](../../test/offline_startup_test.dart) · [대시보드 회귀 테스트](../../test/dust_dashboard_refresh_test.dart)

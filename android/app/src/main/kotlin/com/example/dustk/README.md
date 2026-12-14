# Android DUSTK 진입점과 홈 화면 위젯

## Overview

`com.example.dustk` 패키지는 Flutter 화면을 여는 Android 액티비티와 저장된 미세먼지 수치를 홈 화면에 표시하는 위젯을 제공한다. 두 클래스는 `android/app/src/main/AndroidManifest.xml`에 등록된다.

## Interface

- `MainActivity.kt:MainActivity.configureFlutterEngine`은 기본 Flutter 엔진 설정을 호출한 뒤 `dustk/home_widget_pin` 채널에 `requestPinWidget`을 연결한다. 고정 요청 결과는 Boolean으로 반환하고 다른 메서드에는 `notImplemented`를 반환한다.
- `DustkHomeWidgetProvider.kt:DustkHomeWidgetProvider.onUpdate`는 전달받은 `SharedPreferences`로 각 위젯 ID의 뷰를 갱신한다. `onAppWidgetOptionsChanged`는 상위 콜백을 호출하고 `HomeWidgetPlugin.getData`와 새 옵션으로 해당 위젯을 다시 그린다.

## Invariants

- `MainActivity.kt:requestPinWidget`은 Android O 이상에서 런처가 고정 요청을 지원할 때만 `AppWidgetManager.requestPinAppWidget`을 호출한다. 두 조건 중 하나라도 충족하지 못하면 `false`를 반환한다.
- `DustkHomeWidgetProvider.kt:updateWidget`은 `stationName`, `pm10`, `pm25`, `updatedAt`을 문자열로 읽는다. 값이 없으면 각각 `DUSTK`, `--`, `--`, `SYNC_WAIT`를 표시한다. `color`는 `accentColor`의 정수, Long, 숫자 문자열을 처리하며 기본값은 `0xFF7CFF5B`다.
- `DustkHomeWidgetProvider.kt:isCompactSize`는 치수별로 양수인 최소값을 우선해 양수인 최대값을 대체값으로 쓴다. 너비가 145dp 미만이거나, 양수인 너비와 높이의 비율이 2.25 이하면 compact 레이아웃을 선택한다. 양수인 너비를 얻지 못하면 일반 레이아웃을 사용한다. compact는 PM10과 PM2.5만 표시하며 일반 레이아웃은 측정소 이름과 `compactUpdatedAt`으로 가공한 갱신 시각을 추가한다.
- `DustkHomeWidgetProvider.kt:chipBackgroundFor`는 `accentColor`의 하위 24비트와 레이아웃 종류에 따라 두 수치 칩의 배경을 선택한다.
- `compactUpdatedAt`은 16자 이상이며 연·월 구분 위치에 `-`가 있는 시각 문자열에서 `MM-DD HH:mm` 부분을 표시한다. 그 밖의 입력은 그대로 표시한다. Dart의 `displayUpdatedAt`은 관측 시각 `dataTime`을 우선하고, 이 값이 비어 있으면 조회 시 저장한 `updatedAt`을 사용한다. [시각 포맷](./DustkHomeWidgetProvider.kt#L109-L115) · [Dart 관측 모델](/lib/models/dust_reading.dart#L42-L49)

### 갱신 결과별 표시

| 백그라운드 갱신 결과 | 저장한 `syncStatus` | 일반 | compact |
| --- | --- | --- | --- |
| 서버 관측값 조회 성공 | `SYNC_OK` | 조회한 측정소, PM10·PM2.5, 관측 시각 | 조회한 PM10·PM2.5 |
| 연결 유형 없음 | `SYNC_FAIL: NETWORK` | 직전 측정소, PM10·PM2.5, 시각 | 직전 PM10·PM2.5 |
| 서버 조회 또는 갱신 처리 중 오류 | `SYNC_FAIL: SERVER` | 직전 측정소, PM10·PM2.5, 시각 | 직전 PM10·PM2.5 |
| 조회할 측정소 코드 없음 | `SYNC_WAIT: STATION` | 저장된 관측 또는 초기 표시 | 저장된 수치 또는 `--` |

성공한 조회의 PM 항목은 유효한 실측 `0`을 `0`, 무효 값을 `???`로 표시한다. `syncStatus`는 내부 저장값이다. 사용자는 일반 위젯의 마지막 관측 시각을 확인할 수 있다. 두 레이아웃 모두 실패나 관측 경과 시간에 따른 안내 문구가 없다. `SYNC_WAIT`는 일반 위젯에 저장된 시각이 없을 때 쓸 기본 문구다. [백그라운드 갱신](/lib/data/home_widget_background_refresh.dart#L50-L79) · [Dart 위젯 동기화](/lib/data/home_widget_sync.dart#L29-L98)

## Side Effects

- `MainActivity.kt:requestPinWidget`은 런처에 `DustkHomeWidgetProvider` 고정을 요청한다.
- `DustkHomeWidgetProvider.kt:updateWidget`은 `MainActivity`를 여는 `PendingIntent`를 위젯 컨테이너에 연결하고 `AppWidgetManager.updateAppWidget`으로 `RemoteViews`를 게시한다. `isDebuggable`이 참이면 `DustkWidget` 태그로 위젯 치수와 compact 여부를 기록한다.

## Verification

- 저장소 루트에서 `./tool/check.ps1`로 기본 검사를 실행한다.
- [Android 위젯 갱신 기기 검증](/docs/qa/android-widget-refresh.md) 절차로 로컬 합성 관측과 WorkManager를 사용해 실제 런처의 수치와 시각을 확인한다.

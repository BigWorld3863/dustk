# 관측 데이터 접근과 로컬 저장

## Overview

Firestore에서 관측값과 측정소를 읽어 Dart 모델로 변환합니다. 기기 위치로 가까운 측정소를 찾고, 최근 관측값·측정소 목록·등급 설정을 저장하며, Android 홈 위젯에 관측값을 전달합니다.

## Interface

- `AirQualityRepository`의 `watchStation()`과 `fetchStation()`은 `airQualityLatest/{stationCode}`의 변경을 구독하거나 서버에서 한 번 읽습니다. `watchFixedStation()`과 `fetchFixedStation()`은 고정 코드 `111301`을 사용합니다. `fetchNearestStation()`과 `refreshNearestStation()`은 기기 위치 기반 조회와 갱신을 제공합니다. [air_quality_repository.dart](./air_quality_repository.dart#L9)
- `StationLocator.findNearestStation()`과 `findNearestStations()`는 기기 위치에서 측정소까지의 거리를 계산해 가까운 순서로 반환합니다. 복수 조회의 기본 `limit`는 `2`입니다. [station_locator.dart](./station_locator.dart#L25)
- `AirQualityCacheStore`는 `loadLastReading()`·`saveLastReading()`·`clearLastReading()`과 `loadStations()`·`saveStations()`·`clearStations()`를 제공합니다. `currentMeasurementSlot()`, `currentRefreshSlot()`, `currentStationRefreshSlot()`은 최신 여부 판단에 쓰는 기준 시각을 계산하고 `parseAirKoreaDataTime()`은 관측 시각 문자열을 파싱합니다. `CachedDustReading.isFreshAt()`은 관측값의 최신 여부를 판단하고, `CachedStations`는 목록과 저장 시각을 함께 전달합니다. [캐시 모델](./air_quality_cache_store.dart#L11-L57) · [시각 계산과 파싱](./air_quality_cache_store.dart#L58-L133)
- `AirQualityStandardStore.load()`와 `save()`는 등급 기준 모드, 사용자 지정 임계값, 인근 측정소 대체 설정을 읽고 저장합니다. [air_quality_standard_store.dart](./air_quality_standard_store.dart#L7)
- `NetworkStatus.isConnected`는 `ConnectivityResult.none` 이외의 연결 유형이 하나라도 있으면 `true`를 반환합니다. [network_status.dart](./network_status.dart#L3)
- `HomeWidgetSync`의 `loadStationCode()`·`updateReading()`·`updateSyncStatus()`는 위젯 상태를 읽고 갱신합니다. `HomeWidgetPinRequest.requestPin()`은 홈 화면 고정 요청에 대한 플랫폼 결과를 반환합니다. [home_widget_sync.dart](./home_widget_sync.dart#L8) · [home_widget_pin_request.dart](./home_widget_pin_request.dart#L4)
- `HomeWidgetBackgroundRefresh.initialize()`는 주기 작업을 등록하고, `homeWidgetBackgroundCallbackDispatcher()`는 등록된 갱신 작업을 `HomeWidgetBackgroundRefresh.runTask()`에 전달합니다. [home_widget_background_refresh.dart](./home_widget_background_refresh.dart#L15)

## Invariants

- `AirQualityRepository._readingFromSnapshot()`은 먼저 오프라인 캐시 스냅샷을 거부한 뒤 문서 유무를 확인합니다. 단일 서버 조회와 구독은 두 경우 모두 `StateError`를 전달합니다. 존재하는 문서의 `pollutants.pm10`과 `pollutants.pm25`는 각각 농도와 상태를 검사합니다. 유한한 숫자와 유한한 숫자로 파싱되는 문자열은 정수로 반올림하며, 실측 `0`도 유효한 수치입니다. `status`는 양끝 공백을 제거하고 소문자로 정규화합니다. 농도가 유효하면 생략되거나 빈 상태를 `ok`로 처리합니다. PM 항목이나 농도가 누락됐거나 농도가 `null`, 파싱 불가 또는 비유한 값이면 생략되거나 비어 있는 상태와 명시적 `ok`를 `invalid`로 처리합니다. 명시적 오류 상태는 정규화한 상태를 유지합니다. [스냅샷 변환](./air_quality_repository.dart#L119-L156) · [농도와 상태 판정](./air_quality_repository.dart#L158-L166) · [수치 변환](./air_quality_repository.dart#L206-L213)
- 파싱 가능한 유한한 농도가 없으면 `DustReading`의 정수 필드에 `0`을 저장합니다. 농도가 유한하고 정규화된 상태가 `ok`일 때 해당 유효 플래그는 `true`입니다. 한 항목이라도 유효하지 않으면 `AirGrade.sensorError`가 적용되며 대시보드는 그 항목에 `???`를 표시합니다. 나머지 항목이 유효하면 해당 수치를 표시합니다. [스냅샷 변환](./air_quality_repository.dart#L130-L166) · [대시보드 농도 표시](../widgets/dashboard_sections.dart#L343-L426)
- 관측 문서에 측정소 코드가 비어 있으면 문서 ID를 사용합니다. 이름과 지역이 비어 있으면 각각 `UNKNOWN STATION`과 `UNKNOWN AREA`를 사용합니다. 문서의 `confirmedAt`은 `DustReading.backendConfirmedAt`으로 변환합니다. [관측값 기본 필드](./air_quality_repository.dart#L141-L155)
- 두 오염 물질이 모두 유효하면 `AirQualityRepository._gradeFromPollutants()`가 각각의 `grade1h ?? grade`를 정수로 변환해 큰 값을 사용합니다. 변환할 수 없는 등급은 `0`으로 처리합니다. 두 등급 중 큰 값이 `1`~`4`이면 `AirGrade`에 순서대로 대응하고, 범위를 벗어나면 PM10 `30/80/150`, PM2.5 `15/35/75`의 농도 상한으로 등급을 계산합니다. [air_quality_repository.dart](./air_quality_repository.dart#L168-L196)
- `fetchNearestStation()`은 `useNearbyStationFallback`이 켜져 있고 후보가 두 곳이면, 첫 측정소의 서버 문서가 없거나 PM10·PM2.5 중 하나 이상이 유효하지 않을 때 두 번째 측정소를 읽습니다. 두 번째 결과의 두 값이 모두 유효하면 해당 관측 전체를 반환합니다. 두 번째 결과가 부분 관측, 문서 누락, 캐시 전용 응답 또는 `FirebaseException`이면 첫 부분 관측을 반환하거나 첫 문서 누락 오류를 전달합니다. 첫 측정소의 서버 조회 오류와 캐시 응답, 두 번째 조회의 예기치 않은 실행 오류는 호출자에게 전달합니다. 대체가 꺼졌거나 후보가 한 곳이면 첫 측정소의 결과를 사용합니다. [측정소 대체](./air_quality_repository.dart#L44-L81) · [대체 결과 판정](./air_quality_repository.dart#L104-L117) · [결정 표](../../docs/designs/station-fallback.md#선택한-정책)
- `refreshNearestStation()`은 현재 코드의 조회를 먼저 시작하고 최근접 선택을 기다립니다. 최근접 선택이 같은 코드를 반환하면 먼저 시작한 조회의 결과나 오류를 사용합니다. 코드가 다르면 최근접 결과를 사용하며, 최근접 선택이 실패하면 그 오류를 호출자에게 전달합니다. [측정소 갱신](./air_quality_repository.dart#L83-L102)
- `StationLocator._position()`은 위치 서비스와 권한을 확인합니다. 위치 서비스가 꺼져 있거나 권한이 거부된 상태면 조회가 실패합니다. `preferLastKnownPosition`을 켜면 현재 시각 기준 0~30분 된 최근 위치를 재사용할 수 있으며, 새 위치 요청의 시간 제한은 8초입니다. 사용할 수 있는 측정소 목록이 비어 있으면 `findNearestStations()`는 `StateError`를 던집니다. [목록 검사](./station_locator.dart#L40-L51) · [위치와 권한 검사](./station_locator.dart#L72-L116)
- 온라인 캐시 재사용에 쓰는 `CachedDustReading.isFreshAt()`은 두 PM 값이 유효하면 `dataTime`을 최근 측정 기준 시각과 비교하고, 유효하지 않은 값이 있으면 `backendConfirmedAt`을 최근 갱신 기준 시각과 비교합니다. 비교에 필요한 시각을 읽을 수 없으면 오래된 값으로 판단합니다. 오프라인 대시보드는 `dataTime`을 최근 측정 기준 시각부터 현재 시각까지의 범위와 비교합니다. `dataTime`과 기준 시각은 기기 현지 시간을 기준으로 계산합니다. 매시 16분에 두 기준 시각이 한 시간씩 이동합니다. 14시 16분부터는 측정 기준이 14시 정각, 갱신 기준이 14시 16분입니다. 시각 파서는 유효한 달력 날짜와 시각을 확인하며 `24:00`은 다음 날 `00:00`으로 읽습니다. [온라인 캐시 판정](./air_quality_cache_store.dart#L17) · [시각 파서](./air_quality_cache_store.dart#L92) · [오프라인 표시](../screens/README.md#invariants)
- `StationLocator._loadStations()`는 매일 로컬 시각 03시를 최신 목록의 기준으로 삼습니다. 오래된 캐시나 번들 목록이 있으면 현재 조회에 사용하면서 서버 목록을 비동기로 갱신합니다. 둘 다 없으면 서버 조회가 끝날 때까지 기다립니다. [station_locator.dart](./station_locator.dart#L118) · [air_quality_cache_store.dart](./air_quality_cache_store.dart#L120)
- `AirQualityStandardStore.load()`는 사용자 지정 임계값의 `isValid`를 검사합니다. 저장 항목이 없거나, 설정 파싱 또는 임계값 검사에 실패하면 기본 설정을 반환합니다. [air_quality_standard_store.dart](./air_quality_standard_store.dart#L12)
- `HomeWidgetSync`, `HomeWidgetPinRequest.requestPin()`, `HomeWidgetBackgroundRefresh.initialize()`는 Android 네이티브에서만 플랫폼 위젯 기능을 호출합니다. [home_widget_sync.dart](./home_widget_sync.dart#L15) · [home_widget_pin_request.dart](./home_widget_pin_request.dart#L9) · [home_widget_background_refresh.dart](./home_widget_background_refresh.dart#L31)

## Side Effects

- `AirQualityRepository.watchStation()`은 메타데이터 변경을 포함해 Firestore를 구독하고, `fetchStation()`은 `Source.server`로 읽습니다. `StationLocator._loadStationsFromServer()`는 `stations` 컬렉션을 읽고 캐시 응답을 거부합니다. `location.latitude`와 `location.longitude`를 파싱할 수 있는 문서만 목록에 포함합니다. [air_quality_repository.dart](./air_quality_repository.dart#L27) · [station_locator.dart](./station_locator.dart#L156)
- `StationLocator`는 필요할 때 시스템 위치 권한을 요청하고, 번들 `assets/data/stations_seed.json`을 읽으며, 서버에서 받은 목록을 로컬 캐시에 씁니다. [station_locator.dart](./station_locator.dart#L101) · [station_locator.dart](./station_locator.dart#L150)
- `AirQualityCacheStore`는 SharedPreferences에 관측값과 목록을 JSON으로 저장합니다. 키는 `dustk.lastReading`과 `dustk.stationsCache`이며, 에뮬레이터에서는 `dustk.local.lastReading`과 `dustk.local.stationsCache`를 사용합니다. `AirQualityStandardStore`는 `dustk.airQualityStandard`에 설정을 저장합니다. 저장 데이터 파싱 중 예외가 발생하면 각 저장소가 해당 키를 삭제합니다. [air_quality_cache_store.dart](./air_quality_cache_store.dart#L49) · [air_quality_standard_store.dart](./air_quality_standard_store.dart#L10)
- 로컬 관측 캐시를 읽으려면 파싱 가능한 저장 시각 `cachedAt`, 관측 객체, 비어 있지 않은 측정소 코드와 유한한 수로 읽을 수 있는 두 PM 농도가 필요합니다. PM 유효 플래그가 있으면 불리언이어야 합니다. 에러로 캐시를 파싱할 수 없으면 저장 항목을 제거합니다. 유효 플래그를 생략한 이전 형식에는 기존 기본값을 적용합니다. 이전 버전이 누락값을 유효한 `0`으로 기록한 캐시는 새 측정값을 조회할 때까지 그 상태를 유지할 수 있습니다. `cachedAt`은 저장 메타데이터이며, 관측 시각을 읽을 수 없는 관측도 보관할 수 있습니다. [캐시 조회](./air_quality_cache_store.dart#L137) · [관측 캐시 변환](./air_quality_cache_store.dart#L248)
- 관측 캐시 저장이 실패하면 SharedPreferences의 메모리 캐시를 저장소에서 다시 읽고 오류를 전달합니다. [캐시 저장](./air_quality_cache_store.dart#L155)
- `NetworkStatus.isConnected`는 `connectivity_plus` 플러그인에 연결 유형을 조회합니다. `HomeWidgetPinRequest`는 `dustk/home_widget_pin` 채널에서 `requestPinWidget`을 호출합니다. [network_status.dart](./network_status.dart#L9) · [home_widget_pin_request.dart](./home_widget_pin_request.dart#L7)
- `HomeWidgetSync.updateReading()`은 측정소, 등급, 센서 상태, 농도, 갱신 시각, 강조색과 동기화 상태를 저장한 뒤 `DustkHomeWidgetProvider`에 갱신을 요청합니다. `updateSyncStatus()`는 상태만 저장하고 화면 갱신을 요청합니다. 두 메서드는 플랫폼 오류를 내부에서 처리한 뒤 반환합니다. [위젯 동기화](./home_widget_sync.dart#L29-L98)
- `HomeWidgetBackgroundRefresh.initialize()`는 Workmanager에 30분 주기를 요청합니다. 작업은 네트워크 연결 유형을 먼저 확인하고 Firebase를 초기화한 뒤, 위젯에 저장된 측정소 코드를 우선 사용하고 없으면 최근 관측 캐시의 코드를 읽습니다. 서버 조회에 성공하면 로컬 캐시와 위젯을 갱신합니다. 연결·측정소·서버 처리 실패는 각각 `SYNC_FAIL: NETWORK`, `SYNC_WAIT: STATION`, `SYNC_FAIL: SERVER`로 기록합니다. `runTask()`는 정상 완료와 이 세 분기에서 모두 Workmanager에 `true`를 반환합니다. [백그라운드 작업](./home_widget_background_refresh.dart#L31-L80)
- Android 런처가 표시하는 수치와 시각은 [위젯 표시 계약](../../android/app/src/main/kotlin/com/example/dustk/README.md#갱신-결과별-표시)에 정리합니다. [기기 검증 절차](../../docs/qa/android-widget-refresh.md)

## Verification

- 저장소 루트에서 `flutter test --no-pub test/air_quality_repository_test.dart`를 실행하면 합성 스냅샷으로 PM 농도 표시, 조회·구독의 오류 반환, 최근접 후보별 조회 순서와 결과를 검사합니다. [저장소 회귀 테스트](../../test/air_quality_repository_test.dart)
- `flutter test --no-pub test/air_quality_cache_store_test.dart`는 관측 시각과 슬롯 계산, 저장된 관측 구조 검사와 이전 캐시 복원을 검증합니다. [캐시 회귀 테스트](../../test/air_quality_cache_store_test.dart)
- 전체 기본 검사는 저장소 루트에서 `./tool/check.ps1`로 실행합니다. [기본 검증](../../README.md#system-verification)

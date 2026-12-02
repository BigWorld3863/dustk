## lib/data/README.md

- [관측값 기본 필드](./lib/data/README.md#invariants)에는 `updatedAt`과 `dataTime`의 출처가 빠져 있습니다. `updatedAt`은 변환 시점의 기기 현지 시각이고, `dataTime`은 관측 문서의 문자열에서 양끝 공백을 제거한 값입니다. `confirmedAt`은 Firestore `Timestamp`, `DateTime`, 파싱 가능한 날짜 문자열에서 변환합니다. [관측값 조립](./lib/data/air_quality_repository.dart#L115-L129) · [시각 변환](./lib/data/air_quality_repository.dart#L189-L219)
- [관측 시각 파싱 설명](./lib/data/README.md#interface)에 입력 형식과 날짜 경계 동작이 빠져 있습니다. `parseAirKoreaDataTime()`은 `YYYY-MM-DD HH:mm` 형태를 확인한 뒤 현지 `DateTime`을 생성합니다. 필드별 범위 검증이 없어 `24:00`은 다음 날 `00:00`으로 넘어갑니다. [시각 파서](./lib/data/air_quality_cache_store.dart#L92-L118)
- [측정소 목록 정책](./lib/data/README.md#invariants)에 캐시 우선순위와 비동기 갱신 실패 처리가 빠져 있습니다. 03시 기준의 최신 캐시는 즉시 반환합니다. 오래된 캐시가 있으면 번들 목록보다 우선 사용합니다. 캐시가 없을 때 읽는 번들의 로딩이나 파싱에 실패하면 빈 목록으로 처리합니다. 백그라운드 서버 갱신 오류는 내부에서 처리합니다. [캐시 우선순위와 갱신](./lib/data/station_locator.dart#L118-L147) · [번들 로딩](./lib/data/station_locator.dart#L168-L179)
- [캐시 복원 설명](./lib/data/README.md#side-effects)에 필드 기본값과 빈 목록 처리가 빠져 있습니다. 관측 캐시에 유효 플래그나 상태 필드가 없으면 각각 `true`와 `ok`가 적용됩니다. 측정소 목록 캐시는 필수 필드를 읽을 수 없는 항목을 건너뛰고, 남은 측정소가 없으면 키를 보존한 채 `null`을 반환합니다. [PM 캐시 기본값](./lib/data/air_quality_cache_store.dart#L239-L255) · [목록 반환과 키 삭제 분기](./lib/data/air_quality_cache_store.dart#L172-L196) · [측정소 필드 검사](./lib/data/air_quality_cache_store.dart#L266-L285)
- [등급 기준 복원 설명](./lib/data/README.md#invariants)에 SharedPreferences 초기화 실패와 일부 설정의 기본값이 빠져 있습니다. 초기화 실패 시 기본 설정을 반환합니다. 임계값 검사를 통과하면 `custom` 이외의 모드는 `korea`로 읽고, 대체 설정은 저장된 값이 불리언 `true`일 때 켭니다. [설정 복원](./lib/data/air_quality_standard_store.dart#L12-L50)
- [홈 위젯 인터페이스와 저장 설명](./lib/data/README.md#interface)에 반환값과 저장 형식이 빠져 있습니다. `loadStationCode()`는 양끝 공백을 제거한 코드를 반환하며, 빈 코드나 읽기 오류에서는 `null`을 반환합니다. `requestPin()`은 플랫폼 호출 결과가 `null`이거나 오류가 발생하면 `false`를 반환합니다. `updateReading()`은 유효 플래그가 꺼진 PM을 `???` 문자열로 저장합니다. [측정소 코드 읽기](./lib/data/home_widget_sync.dart#L15-L30) · [고정 요청](./lib/data/home_widget_pin_request.dart#L9-L20) · [농도 저장](./lib/data/home_widget_sync.dart#L58-L65)
- [백그라운드 작업 설명](./lib/data/README.md#side-effects)에 작업 등록과 분기 조건이 빠져 있습니다. `initialize()`는 기존 주기 작업에 `ExistingPeriodicWorkPolicy.update`를 적용하고 등록 오류를 내부에서 처리합니다. 디스패처는 이름이 다른 작업에서 갱신 호출 없이 `true`를 반환합니다. [디스패처와 작업 등록](./lib/data/home_widget_background_refresh.dart#L15-L47)

## README.md · PR 4 변경분

No drift detected.

## lib/data/README.md · PR 4 변경분

No drift detected.

## lib/screens/README.md · PR 4 변경분

No drift detected.

## docs/designs/station-fallback.md

No drift detected.

## functions/src/README.md · PR 6

- [응답 처리](./functions/src/README.md#side-effects)에 유효한 측정소 코드가 하나도 없는 응답의 처리 차이가 빠져 있습니다. 측정값 수집은 오류 처리로 들어갑니다. 측정소 목록 수집은 기록 건수 0을 반환합니다. [측정값 응답 분기](./functions/src/index.ts#L201-L205) · [측정소 목록 분기](./functions/src/index.ts#L308-L346)
- [측정 상태 규칙](./functions/src/README.md#invariants)에 플래그가 없는 경우의 우선순위가 빠져 있습니다. 관측 시각이 비었으면 `unknown`, 확정 시 기대 시각보다 오래됐거나 비교할 수 없으면 `stale`, 앞 조건에 해당하지 않고 수치를 파싱할 수 없으면 `invalid`입니다. [확정 시 시각 검사](./functions/src/index.ts#L507-L512) · [상태 우선순위](./functions/src/index.ts#L845-L878)

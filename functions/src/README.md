# AirKorea 수집 함수

## Overview

[`index.ts`](./index.ts)가 AirKorea 응답을 정규화해 `asia-northeast3`의 Firebase Functions에서 Firestore에 기록합니다. 측정값과 측정소 목록은 별도 작업으로 갱신합니다.

## Interface

| 공개 함수 | 실행 조건 | 기록 대상 |
| --- | --- | --- |
| `refreshAirQualityHourly` | 한국 시간 매시 16분, 18분, 20분 | `airQualityLatest/{stationCode}`, `ingestStatus/airQualityLatest` |
| `refreshStationsDaily` | 한국 시간 매일 03:00 | `stations/{stationCode}` |
| `refreshAirQualityNow` | `x-dustk-admin-token` 헤더로 인증하는 HTTP 요청 | `airQualityLatest/{stationCode}`, `ingestStatus/airQualityLatest` |
| `refreshStationsNow` | 동일한 인증 헤더를 사용하는 HTTP 요청 | `stations/{stationCode}` |

- `isAuthorized`는 비어 있지 않은 `DUSTK_ADMIN_TOKEN`과 요청 헤더를 비교합니다. 인증에 실패한 두 HTTP 함수는 `403`을 반환합니다.
- `airQualityDocument`는 `dataTime`, 통합대기환경지수 `khai`, `pollutants`에 속한 `pm10`, `pm25`, `so2`, `co`, `o3`, `no2`를 저장합니다. 각 오염물질 객체는 `value`, `value24`, `grade`, `grade1h`, `flag`, `status`를 가집니다. `refreshStations`는 `location.latitude`와 `location.longitude`에 측정소 좌표를 기록합니다. [측정값 문서](./index.ts#L502-L578) · [측정소 문서](./index.ts#L299-L346)

## Invariants

- `expectedAirQualityDataTime`은 한국 시간 기준 매시 16분부터 해당 시간의 정각을 기대 측정 시각으로 사용합니다. 16분 전에는 직전 정각을 사용합니다.
- `refreshAirQuality`는 기대 시각과 같거나 더 최근인 데이터 또는 명시적 PM 플래그가 있는 항목의 비율이 80% 이상이면 해당 시각을 `completed`로 기록합니다. 분모는 기존 문서 수, 측정소 코드가 있는 응답 항목 수, API가 보고한 전체 수 중 최댓값입니다. 비율에는 중복을 제거하기 전의 응답 항목을 사용합니다. 예약 호출은 `ingestStatus/airQualityLatest`의 현재 `status`가 `completed`이고 `completedDataTime`이 기대 시각과 같을 때 건너뜁니다. 수동 호출은 이 완료 확인을 생략하며, 완료 외의 상태를 쓰면 `completedDataTime`이 `null`로 바뀝니다. [수집 집계](./index.ts#L177-L225) · [완료 확인과 상태 저장](./index.ts#L724-L765)
- 측정값 수집은 80%에 도달했거나, 한국 시간으로 매시 20분부터 시작하는 마지막 예약 시도이거나, 수동 호출이면 확정 경로를 사용합니다. 80% 미만의 예약 호출은 마지막 시도에서 `partial_finalized`를, 이전 시도에서는 `retry_pending`을 기록합니다. 수동 호출이 80% 미만이면 응답의 `finalized`는 `true`이고 저장 상태는 `retry_pending`입니다. [확정 분기](./index.ts#L215-L254) · [마지막 예약 시도](./index.ts#L938-L940)
- `buildAirQualityWrites`는 같은 측정소 코드에 대해 마지막 응답 항목을 사용합니다. 확정 전에는 최신 시각도 명시적 PM 플래그도 없는 항목을 보류합니다. 확정 시 기존 측정소가 응답에서 빠졌으면 PM 상태를 `missing`으로 기록합니다. 측정값 기록은 비교 대상 값이 달라졌거나 해당 시각의 비정상 PM 상태를 새로 확인해야 할 때 수행합니다. [기록 목록과 중복 처리](./index.ts#L359-L438) · [기록 여부](./index.ts#L618-L660)
- `measurementStatus`는 AirKorea 플래그를 먼저 해석합니다. `점검및교정`, `장비점검`, `자료이상`, `통신장애`는 각각 `maintenance`, `device_check`, `invalid`, `network_error`가 되고, 나머지 명시적 플래그는 `unknown`이 됩니다. 플래그가 없으면 시각과 수치로 상태를 결정합니다. `pollutant`는 상태가 `ok`인 경우에만 현재 `value`를 저장합니다. 비정상 PM 상태를 확인할 때 `withWriteTimestamps`는 `confirmedAt`에 서버 시각을 기록합니다. [PM 상태 확인 시각](./index.ts#L662-L678) · [수치와 상태 변환](./index.ts#L817-L878)
- 모듈은 `FUNCTIONS_EMULATOR=true`일 때 `FIRESTORE_EMULATOR_HOST`가 설정되어 있어야 초기화됩니다.

## Side Effects

- `fetchAirKorea`는 `AIRKOREA_SERVICE_KEY`를 써서 AirKorea의 `getCtprvnRltmMesureDnsty`와 `getMsrstnList`를 호출합니다. 두 요청 모두 첫 페이지에 1,000건을 요청합니다. HTTP 오류와 명시적인 비정상 API 결과 코드는 예외로 처리합니다. [측정값 조회](./index.ts#L193-L199) · [측정소 조회](./index.ts#L299-L307) · [응답 처리](./index.ts#L768-L795)
- `commitInBatches`는 최대 450개씩 문서를 순차적으로 병합합니다. 뒤의 배치나 수집 상태 저장이 실패해도 먼저 완료된 배치의 변경은 남습니다. 측정소 수집은 응답에 있는 코드만 갱신하므로 응답에서 사라진 `stations` 문서는 유지됩니다. `writeAirQualityIngestStatus`는 집계 수치와 수집 결과를 저장합니다. [측정소 갱신](./index.ts#L308-L346) · [측정값과 수집 상태 기록 순서](./index.ts#L221-L243) · [배치 기록](./index.ts#L797-L815)
- 수집 작업이 결과를 반환하면 예약 함수는 로그를 남기고 HTTP 함수는 결과를 JSON으로 반환합니다. `refreshAirQuality`의 완료 상태와 기존 관측 문서 조회는 오류 처리 블록 앞에서 실행됩니다. 이 조회의 실패는 호출자에게 직접 전달됩니다. 블록 안에서 잡힌 오류는 마지막 예약 시도에서 오래된 기존 문서를 `stale`로 표시하고 `failed_stale_marked`를 기록한 뒤 실패 결과를 반환합니다. 그 외 시도에서는 `retry_pending`을 기록한 뒤 원래 오류를 다시 던집니다. 오류를 처리하는 중 기록이 실패하면 그 기록 오류가 전달됩니다. [함수 래퍼](./index.ts#L125-L175) · [오류 처리 범위](./index.ts#L177-L205) · [오류 처리](./index.ts#L255-L296)

## Verification

`functions/`에서 `npm.cmd run build`와 `npm.cmd run lint`를 실행합니다. [로컬 에뮬레이터 검증](/tool/README.md#verification)

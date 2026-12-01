# 대기질과 측정소 모델

## Overview

미세먼지 관측값, 측정소 좌표, 대기질 등급과 판정 기준을 정의합니다. 모델에서 화면과 홈 위젯에 사용할 표시 문자열을 계산합니다.

## Interface

- `AirGrade`는 `clear`, `normal`, `bad`, `critical`, `sensorError`와 각 등급의 `label`, `stateLabel`, `kernelState`, `mascotLine`, `recommendation`, `severity`를 제공합니다. [air_grade.dart](./air_grade.dart#L1)
- `AirQualityThresholds`의 `korea`, `isValid`, `gradeFor()`는 기본 임계값, 임계값 검사, 관측값의 등급 판정을 제공합니다. `AirQualityStandardMode`는 `korea`와 `custom`이며, `AirQualityStandardSettings`는 모드와 사용자 임계값, 인근 측정소 대체 여부를 보관합니다. `activeThresholds`로 모드에 해당하는 임계값을 얻습니다. [air_quality_standard.dart](./air_quality_standard.dart#L3)
- `DustReading`은 측정소 식별 정보, PM10·PM2.5 농도와 상태, 등급, 시각을 담습니다. `sensorStateLabel`과 `displayUpdatedAt`은 표시용 값을 반환하고, `copyWith(grade:)`로 등급을 바꾼 새 관측값을 만들 수 있습니다. [dust_reading.dart](./dust_reading.dart#L3)
- `MonitoringStation`은 `stationCode`, `stationName`, `latitude`, `longitude`를 필수 필드로 받습니다. [monitoring_station.dart](./monitoring_station.dart#L1)

## Invariants

- `AirGrade.severity`는 `clear`부터 `sensorError`까지 `1`~`5`입니다. [air_grade.dart](./air_grade.dart#L45)
- `AirQualityThresholds.isValid`를 통과하려면 각 오염 물질의 상한이 `0 ≤ 좋음 < 보통 < 나쁨`을 만족해야 합니다. `korea`의 상한은 PM10 `30/80/150`, PM2.5 `15/35/75`입니다. `gradeFor()`는 상한값 자체를 해당 등급에 포함하며 두 등급 중 더 나쁜 값을 반환합니다. PM10 또는 PM2.5가 유효하지 않으면 `sensorError`를 반환합니다. [air_quality_standard.dart](./air_quality_standard.dart#L15)
- `AirQualityStandardSettings`는 기본으로 `korea` 모드를 사용하고 인근 측정소 대체를 끕니다. `activeThresholds`는 `custom` 모드에서 `customThresholds`를 반환합니다. [air_quality_standard.dart](./air_quality_standard.dart#L84)
- `DustReading`의 생성 기본값은 빈 `stationCode`, `true`인 `pm10Valid`·`pm25Valid`, `ok`인 `pm10Status`·`pm25Status`입니다. `dataTime`과 `backendConfirmedAt`은 생략할 수 있습니다. [DustReading 생성자](./dust_reading.dart#L3-L32)
- `DustReading.displayUpdatedAt`은 `dataTime`이 없거나 앞뒤 공백을 제거한 값이 비어 있으면 `updatedAt`을 반환합니다. 16자인 `dataTime`이 ` 24:00`으로 끝나고 앞 10자가 날짜로 파싱되면 다음 날 `00:00`으로 표시합니다. [dust_reading.dart](./dust_reading.dart#L42)
- `DustReading.sensorStateLabel`은 일반 등급에서 `grade.stateLabel`을 반환합니다. `sensorError`일 때는 `ok` 이외의 상태 중 `missing`, `stale`, `network_error`, `maintenance`, `device_check`, `invalid`, `unknown` 순으로 우선하는 상태를 골라 표시합니다. 우선순위에 해당하는 상태가 하나도 없으면 첫 비정상 상태를 선택합니다. 알려진 상태명이 없거나 두 상태가 모두 `ok`이면 `상태불명`으로 표시합니다. [표시값 선택](./dust_reading.dart#L34-L40) · [상태 우선순위와 라벨](./dust_reading.dart#L82-L119)

## Side Effects

없음. 등급 판정과 표시값 계산은 입력값과 모델 필드만 사용합니다.

## Verification

- 저장소 루트에서 `flutter analyze`와 `flutter test`를 실행합니다.

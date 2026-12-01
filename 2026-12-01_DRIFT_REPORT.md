# DUSTK EGM Drift Report · 2026-12-01

1단계에서 우선 검토한 README 5개를 정정 전 작업트리의 소스와 대조했다. 이번 정정 결과와 11월 29일 보고서의 항목별 상태는 [드리프트 검토 기록](./docs/egm/drift-triage.md)에 있다.

## README.md

- 에뮬레이터 데이터가 다음 실행에서 복원된다고 설명한다. 시작 스크립트는 `firebase-export-metadata.json`이 있을 때만 `--import`를 전달한다. [가져오기 조건](./tool/start-firebase.ps1#L9-L16)

## lib/data/README.md

- 스냅샷 변환이 “내용이 없는 문서”를 거부한다고 설명한다. 코드는 `snapshot.data()`가 `null`이면 실패하고, 존재하는 문서의 PM 필드가 비어 있으면 `0`과 `ok` 기본값을 사용한다. `status`가 명시적으로 `ok`여도 `value`가 없거나 파싱에 실패하면 유효한 `0`으로 처리한다. [스냅샷과 PM 변환](./lib/data/air_quality_repository.dart#L93-L137) · [농도 파싱](./lib/data/air_quality_repository.dart#L177-L192)

## lib/screens/README.md

- 실시간 구독 오류에서 유지하는 값을 실측값으로 설명한다. 구독 오류 분기는 `_liveReading`의 `null` 여부를 검사한다. 수동 새로고침 실패 시에도 `_applyLiveReading`이 `NO SIGNAL`을 이 필드에 저장할 수 있다. [새로고침 실패와 상태 반영](./lib/screens/dust_dashboard_screen.dart#L154-L185) · [구독 오류 처리](./lib/screens/dust_dashboard_screen.dart#L356-L382)

## functions/src/README.md

- 완료된 시각의 예약 수집을 건너뛴다고 설명한다. 확인 범위는 `ingestStatus/airQualityLatest` 한 문서에 있는 현재 상태다. 수동 호출은 완료 확인을 건너뛰고, 같은 시각에 80% 미만이면 `retry_pending`을 쓰며 `completedDataTime`을 `null`로 덮는다. [완료 확인과 수동 분기](./functions/src/index.ts#L177-L193) · [상태 결정](./functions/src/index.ts#L229-L243) · [완료 상태 저장](./functions/src/index.ts#L724-L765)
- 수집 오류 처리 설명에 예약 완료 여부와 기존 관측 문서를 조회하는 시점이 빠져 있다. 두 조회는 수집 `try` 블록 앞에서 실행되므로 조회 실패는 `retry_pending` 및 마지막 예약 시도의 `stale` 처리 밖으로 전달된다. [수집 시작](./functions/src/index.ts#L177-L205) · [수집 오류 처리](./functions/src/index.ts#L255-L296)
- 배치 기록 설명에 실패 시 남는 변경이 빠져 있다. 문서 병합은 배치별로 순차 커밋하며 수집 상태는 그 뒤에 쓴다. 뒤의 배치나 상태 저장이 실패하면 이전 커밋은 유지된다. [측정값과 수집 상태 기록 순서](./functions/src/index.ts#L221-L243) · [배치 커밋](./functions/src/index.ts#L797-L815)

## tool/README.md

No drift detected.

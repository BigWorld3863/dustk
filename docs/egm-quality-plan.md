# DUSTK 문서·검증 하네스·코드 품질 개선 계획

구현은 아래 **PR 1개를 새 세션 1개에 위임**한다. 표의 번호는 이 계획에서 사용하는 작업 번호다. 선행 PR이 반영된 브랜치에서 해당 작업을 시작한다.

| PR | 작업 범위 | 선행 PR |
| --- | --- | --- |
| [PR 1](#pr-1-문서-기준과-기본-검증-하네스) | 기존 Drift 점검 결과를 기준으로 `AGENTS.md`, 로컬 검증 명령, 기본 CI를 마련한다. | — |
| [PR 2](#pr-2-에뮬레이터-통합-검증) | 합성 데이터로 Firebase 에뮬레이터 통합 검증을 자동화한다. | PR 1 |
| [PR 3](#pr-3-pm-누락값-수정) | PM 누락값 처리, 회귀 테스트, 데이터 계약을 함께 수정한다. | PR 1 |
| [PR 4](#pr-4-측정소-대체-정책) | 측정소 대체 정책의 설계, 구현, 회귀 테스트를 묶는다. | PR 3 |
| [PR 5](#pr-5-오프라인-부팅-정책) | 오프라인 부팅 정책의 설계, 구현, 회귀 테스트를 묶는다. | PR 4 |
| [PR 6](#pr-6-수집-함수-회귀-테스트) | 합성 AirKorea 응답으로 수집 함수의 핵심 분기를 검증한다. | PR 1 |
| [PR 7](#pr-7-android-위젯-갱신-검증) | 성공·실패 갱신 후 표시를 검증하고, 합의한 표시 변경을 반영한다. | PR 3 |

기존 계획의 1단계와 2단계 기본 하네스는 PR 1, 2단계의 통합 검증은 PR 2다. 기존 3단계는 PR 3, 4단계는 PR 4·5, 5단계는 PR 6·7에 해당한다. [드리프트 검토 기록](./egm/drift-triage.md)

기존 README 대조와 정정 결과는 12월 1일 기록에 있다. 당시 Flutter 분석, 기본 테스트 15개, Functions 빌드·린트가 통과했다. 에뮬레이터 통합 테스트 1개는 기본 실행에서 건너뛰었다. [11월 29일 Drift Report](../2026-11-29_DRIFT_REPORT.md) · [12월 1일 재검토 보고서](../2026-12-01_DRIFT_REPORT.md)

## 프롬프트 사용법

DUSTK 작업 폴더를 연 새 세션에 계획서 경로와 담당 PR 번호를 먼저 전달하고, 해당 PR의 프롬프트를 보낸다. 하나의 PR에 여러 프롬프트가 있으면 같은 세션에서 순서대로 보낸다. `@egm`으로 플러그인을 선택하고, 구현 요청에는 스크립트·테스트·소스 변경과 검증까지 요청한다.

새 세션에는 선행 PR의 링크나 커밋, 합의된 설계 경로, 실제 검사 결과를 전달한다. 아직 커밋되지 않은 EGM 문서는 같은 작업트리에서 읽거나 새 작업트리에 필요한 파일을 전달한다. 독립 리뷰에는 설계 문서와 필요한 참조 파일을 제공하고, 지적 사항의 검토·반영은 설계를 작성한 대화에서 이어간다.

## PR 1. 문서 기준과 기본 검증 하네스

**PR 산출물** — `AGENTS.md`, `tool/check.ps1`, GitHub Actions PR 워크플로, 검증 명령 안내, 하네스가 참조하는 EGM 문서.

### 기존 문서 점검 결과 확인

12월 1일 점검 결과를 입력으로 삼는다. 기존 문서가 달라졌거나 후속 작업의 근거가 필요한 항목이 있으면 좁은 범위에서 다시 확인한다.

```text
@egm docs/egm-quality-plan.md의 PR 1을 맡아줘.
docs/egm/drift-triage.md와 2026-12-01_DRIFT_REPORT.md를 읽고 기본 하네스에
반영할 명령과 전제 조건을 확인해줘. 추가 확인이 필요한 README가 있으면 해당 파일만
egm-drift-report로 대조하고, 새로 확인한 차이와 근거를 검토 기록에 남겨줘.
```

계약 README를 보완할 항목이 남았다면 해당 컴포넌트에만 `egm-bootstrap`을 실행한다. 예를 들어 `lib/data`의 현재 동작을 문서에 반영할 때는 아래 프롬프트를 사용한다.

```text
@egm egm-bootstrap을 path=lib/data, target_filename=README.md로 실행해줘.
docs/egm/drift-triage.md에서 현재 동작을 문서에 보완하기로 한 항목을 참고해줘.
기존 설명은 살리고 소스로 확인한 인터페이스, 동작 조건, 부수 효과, 검증 명령을
보완해줘. 변경한 설명의 코드 근거와 확인한 링크를 알려줘.
```

### 기본 검증 하네스 구현

`AGENTS.md`에 작업 시작 시 읽을 README, 로컬 실행 방법, 변경 영역별 검증 명령, 운영 환경 접근 기준을 적는다. `tool/check.ps1`을 로컬 진입점으로 두고 GitHub Actions의 PR 검사에서 같은 명령을 실행한다. [README에 명시된 도구 버전과 설치 명령](../README.md#windows-개발-환경)을 시작점으로 삼는다.

```text
@egm docs/egm-quality-plan.md의 PR 1 범위인 기본 검증 하네스를 구현해줘.
docs/egm/drift-triage.md, README.md, tool/README.md, functions/package.json과
기존 테스트를 먼저 읽어줘.

루트 AGENTS.md에는 읽을 EGM README, 로컬 실행 환경, 검증 명령, 운영 접근 기준을
짧게 적어줘. tool/check.ps1과 GitHub Actions PR 워크플로에서 flutter pub get --enforce-lockfile,
flutter analyze, flutter test, Functions의 npm ci, 빌드와 린트를 연결해줘.
로컬과 CI에서 도구 버전과 검사 대상이 일치하도록 구성해줘.

현재 작업트리의 README 수정과 새 문서를 보존해줘. 하네스에서 참조하는 문서가
PR을 적용한 체크아웃에 있는지 확인해줘. 로컬 명령별 결과와 실제 CI에서 확인한
결과를 기록해줘. 에뮬레이터 통합 검증은 PR 2에 넘겨줘.
```

**완료 기준** — 체크아웃한 저장소에서 안내된 도구를 준비하면 한 명령으로 기본 검사를 실행할 수 있고, 어느 검사든 실패하면 종료 코드로 드러난다. PR 워크플로에서도 같은 검사를 실행하고 결과를 확인한다.

**다음 세션에 넘길 것** — `AGENTS.md`, 검증 스크립트와 워크플로 경로, 로컬·CI 실행 결과, 준수할 도구 버전.

## PR 2. 에뮬레이터 통합 검증

**선행 PR** — PR 1. **PR 산출물** — 에뮬레이터 실행·검증 진입점, CI 통합 검사, 로컬 실행 안내.

기본 검사 다음으로 에뮬레이터 작업을 추가한다. `demo-dustk`에서 합성 데이터를 사용하고, 시작·준비 대기·데이터 주입·검사·종료를 자동화한다. [기존 로컬 검증 스크립트](../tool/verify-firebase-local.mjs)와 [Flutter 통합 테스트](../test/firebase_emulator_test.dart)를 재사용한다.

```text
@egm docs/egm-quality-plan.md의 PR 2를 맡아줘. AGENTS.md, tool/check.ps1,
PR 1의 워크플로와 README의 Firebase 로컬 개발 절을 읽고 통합 검증을 구현해줘.
demo-dustk를 깨끗한 상태에서 시작하고 tool/verify-firebase-local.mjs의 기본 검사와
Flutter의 Chrome 통합 테스트를 연결해줘.

Flutter 테스트에는 USE_FIREBASE_EMULATORS=true를 적용해 실제로 실행됐는지 확인해줘.
합성 데이터로 실행할 수 있게 하고 실제 AirKorea 키나 운영 Firebase 인증이
필요한 명령은 기본 검사 경로에서 제외해줘. 실패해도 에뮬레이터가 종료되도록 구성해줘.
실행 결과와 필요한 SDK·CLI·브라우저 조건을 문서에 남겨줘.
```

**완료 기준** — 합성 데이터로 로컬·CI 통합 검증을 재현할 수 있다. Flutter 통합 테스트의 실행 결과와 검사 종료 후 에뮬레이터가 정리됐는지 확인한다.

**다음 세션에 넘길 것** — 통합 검사 명령, CI 실행 결과, 남은 브라우저나 SDK 조건.

## PR 3. PM 누락값 수정

**선행 PR** — PR 1. **PR 산출물** — PM 값 변환 수정, 회귀 테스트, 데이터 README.

[측정값 변환 코드](../lib/data/air_quality_repository.dart)는 파싱할 수 없는 농도에 `0`을, 비어 있는 상태에 `ok`를 기본으로 사용한다. 두 기본값이 함께 적용되면 누락된 관측값이 정상처럼 표시될 수 있다.

| 입력 | 검증할 기대 동작 |
| --- | --- |
| 실측 숫자 `0`과 정상 상태 | 정상 농도로 표시한다. |
| 값 누락, `null`, 파싱 불가 문자열 | 해당 오염물질을 무효로 처리하고 화면에 `???`를 표시한다. |
| 명시적 센서 오류 상태 | 기존 센서 오류 규칙을 적용한다. |
| 농도는 정상이고 상태 필드가 없는 기존 문서 | 현재 호환 동작을 회귀 테스트로 확인한다. |

```text
@egm docs/egm-quality-plan.md의 PR 3을 맡아줘.
docs/egm/drift-triage.md와 lib/data/README.md를 읽고
lib/data/air_quality_repository.dart의 PM10·PM2.5 누락값 문제를 수정해줘.
실측 0, 값 누락, null, 파싱 불가 값, 명시적 센서 오류, 수치는 정상이고 상태
필드가 없는 기존 문서를 테스트해줘. PM10과 PM2.5 중 하나만 무효인 경우도 포함해줘.

현재 코드에서 회귀 테스트가 실패하는 이유를 확인한 뒤 고쳐줘.
정상 조회 경로와 기존 센서 오류 표시를 유지하고, 측정소 선택과 대체 조회 정책은
다음 작업에서 다뤄줘. 데이터 README를 실제 동작에 맞게 갱신하고
egm-drift-report를 lib/data/README.md 범위로 실행해줘.
관련 테스트, 전체 기본 검사, 문서 검토 결과를 남겨줘.
```

**완료 기준** — 누락값과 실측 `0`이 각자의 기대 결과를 내며 기존 정상 조회와 명시적 센서 오류 검사가 통과한다.

**다음 세션에 넘길 것** — 수정한 파일과 회귀 테스트, 갱신된 [데이터 계약](../lib/data/README.md), 검사 결과.

## PR 4. 측정소 대체 정책

**선행 PR** — PR 3. **PR 산출물** — `docs/designs/station-fallback.md`, 측정소 대체 구현, 실패 경로별 테스트, 관련 README.

첫 측정소 문서 누락과 조회 실패를 어디까지 대체 조회로 이어갈지 결정한다. 설계 초안, 독립 리뷰, 승인된 수정, 구현을 같은 PR에 묶는다.

### 설계 초안

```text
@egm docs/egm-quality-plan.md의 PR 4를 맡아줘. egm-draft로 측정소 대체 정책을 설계해줘.
참조 파일은 docs/egm/drift-triage.md, lib/data/README.md,
lib/data/air_quality_repository.dart, lib/screens/boot_sequence_screen.dart야.

첫 측정소의 문서 누락, 측정값 무효, 조회 실패를 각각 어떤 결과로 처리할지 검토해줘.
두 번째 측정소도 실패하거나 대체 옵션을 끈 경우를 포함해줘.
확정이 필요한 선택지는 장단점과 함께 제시하고 내 결정을 설계에 반영해줘.
최종 설계 파일은 docs/designs/station-fallback.md로 저장해줘.
```

### 독립 리뷰와 반영

```text
@egm egm-review로 docs/designs/station-fallback.md의 기능 설계를 리뷰해줘.
Step은 feature_spec이야. GoldfishContext로 lib/data/README.md,
lib/data/air_quality_repository.dart, lib/screens/boot_sequence_screen.dart를 전달해줘.
실패 경로와 각 조건의 기대 결과를 독자가 문서만 보고 판단할 수 있는지 확인하고,
리뷰 보고서 경로를 알려줘.
```

```text
@egm egm-resolve로 docs/designs/station-fallback.md 전체를 대상으로,
방금 나온 리뷰 보고서 <실제 경로>의 지적을 검토해줘.
수정 근거와 선택이 필요한 항목을 제시하고, 내가 승인한 변경을 설계에 반영해줘.
구현에 넘길 수 있도록 결정된 정책과 기대 결과를 설계에 기록해줘.
```

### 구현 에이전트에 인계

```text
@egm PR 4의 합의된 docs/designs/station-fallback.md를 기준으로 측정소 대체를 구현하고
검증해줘. AGENTS.md, 관련 데이터·화면 README, 기존 테스트를 먼저 읽어줘.
설계에 적힌 실패 경로마다 회귀 테스트를 추가하고 기존 정상 조회도 확인해줘.
관련 README를 갱신하고 기본 검사와 변경분 대상 egm-drift-report를 실행해줘.
합의한 동작, 변경 파일, 검증 결과를 구현 기록으로 남겨줘.
```

**완료 기준** — 대체 옵션과 조회 결과별 기대 동작이 설계에 있고, 테스트로 확인된다.

**다음 세션에 넘길 것** — 승인한 대체 정책, 관련 테스트 결과, 부팅 시 측정소 조회에 적용되는 규칙.

## PR 5. 오프라인 부팅 정책

**선행 PR** — PR 4. **PR 산출물** — `docs/designs/offline-startup.md`, 부팅·캐시 조회 변경, 회귀 테스트, 화면·데이터 README.

오프라인에서 저장한 관측값을 언제 보여줄지 결정한다. 설계 초안이 나오면 PR 4의 `egm-review`와 `egm-resolve` 예시를 사용한다. 대상 설계는 `docs/designs/offline-startup.md`로, 참조 파일은 부팅 화면과 캐시 구현으로 바꾼다. [부팅 화면](../lib/screens/boot_sequence_screen.dart) · [캐시 구현](../lib/data/air_quality_cache_store.dart)

```text
@egm docs/egm-quality-plan.md의 PR 5를 맡아줘. egm-draft로 오프라인 부팅 정책을
설계해줘. PR 4의 합의된 정책, lib/screens/README.md,
lib/screens/boot_sequence_screen.dart, lib/data/air_quality_cache_store.dart를 읽어줘.
오프라인에서 최신 캐시, 오래된 캐시, 캐시 없음 각각에 대해 화면과 관측 시각,
재시도 동작을 제안해줘. 결정할 사항을 검토하고 내 선택을 반영한 최종 설계를
docs/designs/offline-startup.md에 저장해줘.
```

```text
@egm PR 5의 합의된 docs/designs/offline-startup.md를 기준으로 구현하고 검증해줘.
최신 캐시, 오래된 캐시, 캐시 없음에 대한 회귀 테스트를 추가하고 온라인 부팅도 확인해줘.
관련 README를 갱신하고 기본 검사와 변경분 대상 egm-drift-report를 실행해줘.
승인한 설계와 리뷰 보고서 경로, 변경 파일, 검증 결과를 남겨줘.
```

**완료 기준** — 캐시 상태별 화면, 관측 시각, 재시도 동작이 설계와 테스트 결과에서 일치한다.

**다음 세션에 넘길 것** — 승인한 오프라인 정책, 리뷰 보고서, 구현과 테스트 결과.

## PR 6. 수집 함수 회귀 테스트

**선행 PR** — PR 1. **PR 산출물** — 합성 응답을 쓰는 Functions 테스트, 반복 실행 명령, 수집 함수 README.

```text
@egm docs/egm-quality-plan.md의 PR 6을 맡아줘.
functions/src/README.md와 functions/src/index.ts를 읽어줘.
합성 AirKorea 응답으로 정상 수집, 80% 경계, 중복 측정소, 같은 시간대의 재시도,
수동과 예약 수집의 확정 상태를 검증할 테스트를 구현해줘.
현재 코드와 문서가 다르면 실제 분기와 영향을 먼저 남겨줘.
검증한 동작을 함수 README에 반영하고 Functions 검사와 해당 범위의
egm-drift-report를 실행해줘.
```

**완료 기준** — Functions는 실제 AirKorea 요청 없이 핵심 분기를 반복 검증할 수 있다.

**다음 세션에 넘길 것** — 테스트 명령, 합성 입력의 위치, 검증한 수집 분기와 남은 동작 결정.

## PR 7. Android 위젯 갱신 검증

**선행 PR** — PR 3. **PR 산출물** — 위젯 표시 계약, 검증 절차나 테스트, 합의한 표시 변경 코드.

수치와 관측 시각, 실패 상태의 기대 표시가 열려 있으면 PR 4의 초안·리뷰·반영 순서를 이 주제에 적용한다.

```text
@egm docs/egm-quality-plan.md의 PR 7을 맡아줘. Android 위젯 README와
home_widget_sync.dart, DustkHomeWidgetProvider.kt를 대조해줘.
성공 갱신과 실패 갱신 뒤에 수치,
관측 시각, 상태가 어떻게 보이는지 Android 에뮬레이터나 기기에서 확인해줘.
확정한 표시 정책을 README와 테스트 또는 기기 검증 절차에 기록해줘.
코드 변경이 필요하면 승인한 정책을 구현하고 기기에서 확인한 결과를 남겨줘.
```

**완료 기준** — Android 에뮬레이터나 기기에서 정상·실패 갱신 후 표시 내용을 재현할 수 있다.

**다음 세션에 넘길 것** — 표시 정책, 재현 절차, 확인한 기기와 결과.

2026년 12월 4일 Android API 36에서 성공, 네트워크 실패, 서버 조회 실패, 복구를 확인했다. [위젯 표시 계약](../android/app/src/main/kotlin/com/example/dustk/README.md#갱신-결과별-표시) · [기기 검증 절차와 실행 기록](./qa/android-widget-refresh.md)

`functions/src/index.ts`나 대시보드 파일 분리는 관련 동작을 고정할 테스트를 확보한 뒤 대상 파일을 정해 후속 PR로 잡는다.

## 이후 PR에 재사용할 인계 프롬프트

```text
@egm docs/egm-quality-plan.md의 PR <번호>를 이 세션에서 맡아줘.
선행 PR 또는 커밋은 <링크나 해시>이고, 읽을 설계와 문서는 <경로 목록>이야.
선행 검사의 명령과 결과는 <명령과 결과>야. 이 PR에 명시된 범위를 구현하고 검증해줘.
완료하면 변경 파일, 실제 통과한 검사, 미실행 검사와 사유를 PR 설명에 옮길 수 있게 정리해줘.
```

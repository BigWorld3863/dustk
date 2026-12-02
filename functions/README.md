# Firebase Functions

## Overview

Node.js 24에서 AirKorea 측정값과 측정소 정보를 수집해 Flutter 앱이 읽는 Firestore 문서로 저장합니다. `build` 스크립트는 `src/`를 `lib/`로 컴파일하며, Functions 런타임은 `lib/index.js`를 불러옵니다. [패키지 설정](./package.json#L3-L16) · [TypeScript 설정](./tsconfig.json#L7-L16)

## Subdirectories & Boundaries

- [수집 함수](./src/README.md) · 예약 및 HTTP 함수, 수집 완료 판정, Firestore 문서 규약을 정의합니다.
- [에뮬레이터 및 배포 구성](/firebase.json) · Functions 소스 경로, 에뮬레이터 포트, 배포 전 `lint`와 `build`를 지정합니다.

## Verification

이 디렉터리에서 `npm.cmd run build`, `npm.cmd run lint`, `npm.cmd test`를 순서대로 실행합니다. `npm.cmd run serve`는 빌드한 뒤 `demo-dustk`의 Functions, Firestore, Pub/Sub 에뮬레이터를 시작합니다. [수집 회귀 테스트](./src/README.md#verification) · [패키지 스크립트](./package.json#L3-L12) · [Firebase 로컬 개발](/README.md#firebase-로컬-개발)

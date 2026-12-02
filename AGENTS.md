# DUSTK 작업 안내

- 작업을 시작할 때 [루트 README](./README.md)와 변경 영역의 계약을 읽는다. Flutter는 [앱 초기화](./lib/app/README.md), [데이터 접근](./lib/data/README.md), [화면](./lib/screens/README.md)에서 관련 범위를 찾는다. Functions는 [수집 함수](./functions/src/README.md), Windows 개발 환경은 [개발 도구](./tool/README.md), Android 위젯은 [렌더러](./android/app/src/main/kotlin/com/example/dustk/README.md)를 확인한다.
- Windows에서 이미 설치된 프로젝트 로컬 SDK를 사용하려면 `.\tool\dev-shell.cmd`로 개발 셸을 연다. 새 체크아웃에서는 [버전 설정](./tool/check-versions.json)의 Flutter와 Node.js를 설치해 `PATH`에 추가한다. [개발 환경](./README.md#windows-개발-환경)
- 변경 후 저장소 루트에서 `./tool/check.ps1`을 실행한다. CI에서도 같은 진입점을 사용한다. Flutter 명령은 루트에서 `flutter pub get --enforce-lockfile`, `flutter analyze --no-pub`, `flutter test --no-pub`다. Functions 명령은 `functions/`에서 `npm.cmd ci`, `npm.cmd run build`, `npm.cmd run lint`, `npm.cmd test`다. [기본 검증](./README.md#system-verification) · [CI 워크플로](./.github/workflows/check.yml)
- Firebase 연동은 `demo-dustk`와 합성 데이터로 검사한다. 운영 Firebase 조회·변경, 배포, 실제 AirKorea 호출은 사용자가 해당 작업을 명시적으로 승인한 범위에서 실행한다. `functions/.secret.local`과 인증 정보는 로컬에 보관한다. [로컬 Firebase 절차](./README.md#firebase-로컬-개발)

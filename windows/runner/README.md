# Windows Win32 러너

## Overview

Win32 창 안에 Flutter 뷰를 호스팅한다. `CMakeLists.txt`는 창 구현, 플러그인 등록 코드, 아이콘과 실행 파일 매니페스트를 Windows 실행 파일에 포함한다.

## Interface

- `main.cpp:wWinMain`은 `data`를 데이터 경로로 지정해 `flutter::DartProject`를 만들고 Dart 진입점 인수를 설정한 뒤 Win32 메시지 루프를 실행한다.
- `win32_window.h:Win32Window`는 `Create`, `Show`, `Destroy`, `SetChildContent`, `GetHandle`, `SetQuitOnClose`, `GetClientArea`로 창 수명 주기와 자식 뷰를 관리한다. `FlutterWindow`는 엔진 설정, 정리, 메시지 처리 지점을 재정의한다.
- `utils.h`는 콘솔 연결을 위한 `CreateAndAttachConsole`, UTF-8 변환을 위한 `Utf8FromUtf16`, Dart에 전달할 인수를 얻는 `GetCommandLineArguments`를 제공한다.

## Invariants

- `main.cpp:wWinMain`은 초기 크기를 1280×720으로 요청하고 `Win32Window::SetQuitOnClose(true)`를 설정한다. `win32_window.cpp:Win32Window::Create`는 대상 모니터 DPI를 기준으로 창 위치와 크기를 조정한다.
- `flutter_window.cpp:FlutterWindow::OnCreate`는 창의 클라이언트 영역과 같은 크기로 뷰 컨트롤러를 만들고 엔진과 뷰가 모두 준비되어야 성공한다.
- `FlutterWindow::MessageHandler`는 뷰 컨트롤러가 준비되어 있으면 메시지를 Flutter와 플러그인에 먼저 전달한다. 처리 결과가 있으면 그 결과를 반환하고, 나머지 메시지는 러너의 기본 처리로 이어진다. [Flutter 창 메시지 처리](./flutter_window.cpp#L50-L71)
- `utils.cpp:GetCommandLineArguments`는 실행 파일 이름을 제외하고 인수마다 `Utf8FromUtf16`을 적용한다. `runner.exe.manifest:dpiAwareness`는 `PerMonitorV2`를 선언한다.

## Side Effects

- `main.cpp:wWinMain`은 부모 콘솔 연결을 시도하고 디버거에서 필요할 때 콘솔을 생성한다. 메시지 루프에 앞서 COM을 초기화하고 정상적으로 루프를 마치면 해제한다.
- `flutter_window.cpp:FlutterWindow::OnCreate`는 엔진 플러그인을 등록하고 Flutter 뷰를 자식 창으로 연결한 뒤 다음 프레임에서 창을 표시한다. `OnDestroy`는 뷰 컨트롤러를 해제한다.
- 기본 처리까지 전달된 `WM_FONTCHANGE`는 Flutter 엔진의 시스템 글꼴을 다시 불러온다. [시스템 글꼴 갱신](./flutter_window.cpp#L64-L70)
- `win32_window.cpp:Win32Window::MessageHandler`는 DPI 변경, 크기 조정, 포커스, 테마 변경, 창 닫힘을 처리한다. `UpdateTheme`은 현재 사용자의 `AppsUseLightTheme` 값을 읽어 창 장식 테마에 반영한다.

## Verification

- 저장소 루트에서 `flutter analyze`와 `flutter test`로 공통 Flutter 검사와 테스트를 실행한다.

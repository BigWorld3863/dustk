# Linux GTK 러너

## Overview

GTK 애플리케이션을 시작하고 `FlView`에 Flutter 화면을 표시한다. `CMakeLists.txt`는 러너와 생성된 플러그인 등록 소스를 실행 파일에 포함한다.

## Interface

- `main.cc:main`은 `my_application_new`로 만든 GTK 애플리케이션을 `g_application_run`으로 실행한다.
- `my_application.h`는 `GtkApplication`을 상속하는 최종 타입 `MyApplication`과 생성 함수 `my_application_new`를 공개한다.
- `my_application.cc:my_application_class_init`은 앱 활성화, 명령줄 처리, 시작, 종료, 정리 콜백을 GTK와 GObject에 연결한다.

## Invariants

- `my_application.cc:my_application_new`는 빌드에서 전달한 `APPLICATION_ID`와 `G_APPLICATION_NON_UNIQUE`를 사용한다. `my_application_local_command_line`은 실행 파일 이름을 제외한 인수만 Dart에 전달할 목록으로 보관한다.
- `my_application.cc:my_application_activate`는 기본 크기가 1280×720인 창과 `FlView`를 구성한다. X11에서 창 관리자가 GNOME Shell 이외인 경우 일반 제목 표시줄을 사용한다.

## Side Effects

- `my_application_new`는 GTK 애플리케이션을 생성하기 전에 `g_set_prgname(APPLICATION_ID)`로 프로세스 이름을 설정한다. [GTK 애플리케이션 생성](./my_application.cc#L138-L148)
- `my_application.cc:my_application_local_command_line`은 GTK 앱을 등록하고 성공하면 활성화한다. 등록 실패 시 경고를 남기고 종료 상태를 1로 설정한다.
- `my_application.cc:my_application_activate`는 Flutter 뷰를 실체화한 뒤 `fl_register_plugins`를 호출하고 키보드 포커스를 준다. `first_frame_cb`는 첫 Flutter 프레임에서 최상위 창을 표시한다.
- `my_application.cc:my_application_dispose`는 복사해 둔 Dart 진입점 인수 목록을 해제한다.

## Verification

- 저장소 루트에서 `flutter analyze`와 `flutter test`로 공통 Flutter 검사와 테스트를 실행한다.

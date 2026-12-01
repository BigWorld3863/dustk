# macOS Runner

## Overview

AppKit 앱 수명 주기를 Flutter에 연결하고 `MainMenu` 닙의 기본 창에 Flutter 화면을 표시한다.

## Interface

- `AppDelegate.swift:AppDelegate`는 `FlutterAppDelegate`를 상속하는 `@main` 진입점이다.
- `MainFlutterWindow.swift:MainFlutterWindow.awakeFromNib`은 `NSWindow`가 닙에서 로드될 때 Flutter 뷰 컨트롤러를 연결한다. `Info.plist:NSMainNibFile`이 지정한 `Base.lproj/MainMenu.xib`에는 이 창 클래스가 연결되어 있다.

## Invariants

- `AppDelegate.swift:applicationShouldTerminateAfterLastWindowClosed`와 `applicationSupportsSecureRestorableState`는 둘 다 `true`를 반환한다.
- `MainFlutterWindow.swift:awakeFromNib`은 기존 창 프레임을 보관하고 Flutter 컨트롤러를 설정한 뒤 그 프레임을 복원한다.
- `DebugProfile.entitlements`와 `Release.entitlements`는 앱 샌드박스를 켠다. `DebugProfile.entitlements`에는 JIT 및 네트워크 서버 권한이 추가된다.
- 저장소의 두 entitlement 파일에서 네트워크 클라이언트와 위치 권한은 미선언 상태이며, `Info.plist`의 위치 사용 설명도 미선언 상태다. [Debug/Profile entitlement](./DebugProfile.entitlements) · [Release entitlement](./Release.entitlements) · [Info.plist](./Info.plist)

## Side Effects

- `MainFlutterWindow.swift:awakeFromNib`은 새 `FlutterViewController`를 창의 콘텐츠 컨트롤러로 지정하고 `RegisterGeneratedPlugins`를 호출한 뒤 상위 닙 초기화를 호출한다.

## Verification

- 저장소 루트에서 `flutter analyze`와 `flutter test`로 공통 Flutter 검사와 테스트를 실행한다.

# iOS Runner

## Overview

iOS Runner는 UIKit에서 Flutter 앱과 씬의 시작을 처리한다. `Info.plist`의 `UIApplicationSceneManifest`가 `SceneDelegate`와 `Main` 스토리보드를 연결한다.

## Interface

- `AppDelegate.swift:AppDelegate`는 `@main` 진입점이며 `application(_:didFinishLaunchingWithOptions:)`를 상위 `FlutterAppDelegate`에 위임한다.
- `AppDelegate.swift:AppDelegate.didInitializeImplicitFlutterEngine`은 암시적 Flutter 엔진 초기화 콜백에서 플러그인 레지스트리를 받는다.
- `SceneDelegate.swift:SceneDelegate`는 `FlutterSceneDelegate`를 상속한다. `Base.lproj/Main.storyboard`의 씬은 `FlutterViewController`를 사용한다.

## Invariants

- `Info.plist:UIApplicationSupportsMultipleScenes`는 `false`로 설정되어 있고 `UISceneDelegateClassName`은 `$(PRODUCT_MODULE_NAME).SceneDelegate`를 가리킨다.
- `Runner-Bridging-Header.h`는 `GeneratedPluginRegistrant.h`를 가져온다. `ios/Runner.xcodeproj/project.pbxproj`의 `SWIFT_OBJC_BRIDGING_HEADER`는 이 브리징 헤더를 사용한다.
- `Info.plist`는 iPhone에서 세로와 가로 양쪽 방향을 허용한다. iPad에서는 거꾸로 세로 방향도 허용한다. [화면 방향 설정](./Info.plist#L58-L70)

## Side Effects

- `AppDelegate.swift:AppDelegate.didInitializeImplicitFlutterEngine`은 `GeneratedPluginRegistrant.register(with:)`를 호출해 전달받은 엔진에 플러그인을 등록한다.
- `Info.plist:UILaunchStoryboardName`은 `LaunchScreen`을 지정하며, `NSLocationWhenInUseUsageDescription`은 사용 중 위치 권한의 용도를 선언한다.

## Verification

- 저장소 루트에서 `flutter analyze`와 `flutter test`로 공통 Flutter 검사와 테스트를 실행한다.

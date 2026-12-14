# Android 위젯 갱신 기기 검증

일반 위젯과 compact 위젯을 같은 홈 화면에 두고 WorkManager가 서버 관측값을 조회한 뒤 런처가 표시하는 내용을 확인한다. [위젯 표시 계약](../../android/app/src/main/kotlin/com/example/dustk/README.md#갱신-결과별-표시)

## 준비

1. 저장소 루트에서 개발 셸을 연다. 별도 터미널에서 빈 로컬 Firestore 에뮬레이터를 시작한다. 합성 입력 스크립트는 `127.0.0.1:8080`의 `demo-dustk`에서 `airQualityLatest/111301`을 덮어쓰거나 삭제한다.

   ```powershell
   firebase.cmd emulators:start --only firestore --project demo-dustk
   ```

2. `dustk_api36` 같은 테스트용 Android 에뮬레이터를 시작한다. 아래 `emulator-5554`는 `adb devices`에 표시되는 기기 ID로 바꾼다. 합성 관측을 넣고 로컬 Firebase 전용 디버그 APK를 설치한다. GPS 좌표는 번들 목록의 양천구 측정소(`111301`)와 같다.

   ```powershell
   $device = 'emulator-5554'
   .\tool\set-widget-test-reading.ps1 initial
   flutter build apk --debug --dart-define=USE_FIREBASE_EMULATORS=true
   adb -s $device install -r build/app/outputs/flutter-apk/app-debug.apk
   adb -s $device emu geo fix 126.858689 37.523286
   adb -s $device shell am start -n com.example.dustk/.MainActivity
   ```

3. 앱에서 위치를 허용하고 `Widget QA` 관측이 표시될 때까지 기다린다. 홈 화면의 위젯 선택기에서 `DUSTK`를 두 개 추가한다. Pixel Launcher에서는 하나를 기본 `3 × 1`로 두고 다른 하나를 `3 × 2`로 늘리면 각각 일반과 compact 레이아웃이 선택된다. 런처에 따라 `adb -s $device logcat -d -s DustkWidget:D`의 `compact=false`와 `compact=true`를 보고 크기를 조절한다. 처음에는 두 위젯에 `45 / 20`, 일반 위젯에 `11-27 10:00`이 표시된다.
4. 홈 화면에서 다음 명령으로 앱의 백그라운드 프로세스를 종료한다. 이후 앱을 다시 열지 않으면 화면 구독이 합성 관측을 반영하는 경로를 제외하고 WorkManager의 갱신 결과를 확인할 수 있다.

   ```powershell
   adb -s $device shell am kill com.example.dustk
   ```

## 갱신 실행

각 단계에서 전제 조건을 만든 뒤 다음 30분 주기 갱신을 기다리거나, 테스트 에뮬레이터에서 아래 명령으로 즉시 실행한다. WorkManager는 Android의 강제 실행 요청을 받아도 자신의 예정 시각이 아직 오지 않았으면 작업을 다시 예약한다. [Android WorkManager 디버깅](https://developer.android.com/develop/background-work/background-tasks/testing/persistent/debug) · [JobScheduler 즉시 실행](https://developer.android.com/develop/background-work/background-tasks/uidt#testing)

```powershell
# 자동 시각 설정을 기록하고 시험 중에 끈다.
$autoTime = (adb -s $device shell cmd time_detector is_auto_detection_enabled).Trim()
adb -s $device shell cmd time_detector set_auto_detection_enabled false

# 다음 블록을 단계마다 실행한다. 작업 ID는 예약할 때 바뀔 수 있다.
$nextTime = ([long] (adb -s $device shell date +%s) + 31 * 60) * 1000
adb -s $device shell cmd alarm set-time $nextTime
$job = adb -s $device shell dumpsys jobscheduler |
    Select-String 'JOB (\S+):u\d+a\d+/(\d+):.*@com\.example\.dustk/.+SystemJobService' |
    Select-Object -First 1
if (!$job) { throw 'DUSTK WorkManager 작업을 찾지 못했습니다.' }
$namespace = $job.Matches[0].Groups[1].Value
$jobId = $job.Matches[0].Groups[2].Value
adb -s $device shell cmd jobscheduler run -f -n $namespace com.example.dustk $jobId
```

| 단계 | 갱신 전 조작 | 예상 저장 상태 | 런처 기대 표시 |
| --- | --- | --- | --- |
| 정상 | `./tool/set-widget-test-reading.ps1 updated` | `SYNC_OK` | 두 위젯 `78 / 31`, 일반 `11-27 11:00` |
| 네트워크 실패 | `adb -s $device shell svc wifi disable`과 `adb -s $device shell svc data disable` 후 연결 해제를 기다린다. | `SYNC_FAIL: NETWORK` | `78 / 31`과 일반 `11-27 11:00` 유지 |
| 서버 조회 실패 | Wi-Fi와 모바일 데이터를 원래대로 복구한 뒤 `./tool/set-widget-test-reading.ps1 missing`을 실행한다. | `SYNC_FAIL: SERVER` | `78 / 31`과 일반 `11-27 11:00` 유지 |
| 복구 및 PM 누락 | `./tool/set-widget-test-reading.ps1 recovered` | `SYNC_OK` | 두 위젯 `0 / ???`, 일반 `11-27 12:00` |

일반 위젯의 `Widget QA`와 `dustk` 제목은 전 단계에서 유지된다. compact 위젯에서는 PM 수치를 확인한다. 실패 단계에서는 내부 상태가 바뀌어도 런처의 표시 문구는 유지된다. 저장한 상태를 확인하고, 필요하면 UI Automator로 런처의 실제 텍스트를 읽는다.

```powershell
adb -s $device shell run-as com.example.dustk cat shared_prefs/HomeWidgetPreferences.xml |
    Select-String 'name="(stationCode|pm10|pm25|updatedAt|syncStatus)"'
adb -s $device shell uiautomator dump /data/local/tmp/dustk-widget.xml
$ui = [xml] ((adb -s $device shell cat /data/local/tmp/dustk-widget.xml) -join '')
$ui.SelectNodes('//node[starts-with(@resource-id, "com.example.dustk:id/dustk_widget_") and @text!=""]') |
    Select-Object resource-id,text,bounds
```

검증을 마치면 에뮬레이터의 네트워크 설정을 복구한다. 즉시 실행 절차를 사용했다면 시각을 PC의 현재 시각으로 되돌리고 자동 시각 설정을 복구한다. 로컬 Firestore는 시작한 터미널에서 `Ctrl+C`로 종료한다.

```powershell
adb -s $device shell cmd alarm set-time ([DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds())
adb -s $device shell cmd time_detector set_auto_detection_enabled $autoTime
```

## 실행 기록

2026년 12월 4일 Windows의 `dustk_api36`(`emulator-5554`, Android 16 API 36, x86_64 Pixel Launcher)에서 위 네 가지 갱신을 확인했다. 저장 상태는 디버그 APK의 환경설정에서, 표시 수치와 시각은 런처의 UI Automator 출력에서 확인했다. 일반 `3 × 1`과 compact `3 × 2` 모두 기대한 수치를 표시했다. 검증에는 로컬 `demo-dustk` Firestore 에뮬레이터 v1.22.0과 이 문서의 합성 입력을 사용했다.

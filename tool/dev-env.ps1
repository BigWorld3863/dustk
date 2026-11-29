# Dot-source from PowerShell: . .\tool\dev-env.ps1
$devTools = Join-Path (Split-Path $PSScriptRoot -Parent) '.devtools'
$env:JAVA_HOME = Join-Path $devTools 'jdk'
$env:ANDROID_HOME = Join-Path $devTools 'android-sdk'
$env:ANDROID_SDK_ROOT = $env:ANDROID_HOME
$env:ANDROID_AVD_HOME = Join-Path $devTools 'android-avd'
$env:PUB_CACHE = Join-Path $devTools 'pub-cache'
$env:GRADLE_USER_HOME = Join-Path $devTools 'gradle-cache'
$env:FIREBASE_EMULATORS_PATH = Join-Path $devTools 'firebase-emulators'
$env:FUNCTIONS_DISCOVERY_TIMEOUT = '60'
$env:METADATA_SERVER_DETECTION = 'none'
$env:npm_config_cache = Join-Path $devTools 'npm-cache'
$env:npm_config_prefix = Join-Path $devTools 'npm-global'
$devPaths = @(
    (Join-Path $devTools 'flutter\bin'),
    (Join-Path $devTools 'node'),
    (Join-Path $env:JAVA_HOME 'bin'),
    (Join-Path $env:ANDROID_HOME 'platform-tools'),
    (Join-Path $env:ANDROID_HOME 'cmdline-tools\latest\bin'),
    (Join-Path $env:ANDROID_HOME 'emulator'),
    (Join-Path $env:PUB_CACHE 'bin'),
    $env:npm_config_prefix
)
$env:Path = (($devPaths + ($env:Path -split ';')) | Select-Object -Unique) -join ';'

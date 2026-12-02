$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false

function Invoke-CheckCommand {
    param ([string] $Command, [string[]] $CommandArguments)

    & $Command @CommandArguments
    if ($LASTEXITCODE -ne 0) {
        exit $LASTEXITCODE
    }
}

$projectDirectory = Split-Path $PSScriptRoot -Parent
$functionsDirectory = Join-Path $projectDirectory 'functions'
$versions = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'check-versions.json') -Raw | ConvertFrom-Json
$stagingDirectory = $null
$npm = 'npm'
$npx = 'npx'
if ($env:OS -eq 'Windows_NT') {
    $npm = 'npm.cmd'
    $npx = 'npx.cmd'
}

Push-Location -LiteralPath $projectDirectory
try {
    Invoke-CheckCommand 'flutter' @('--no-version-check', '--suppress-analytics', 'pub', 'get', '--enforce-lockfile')
    Invoke-CheckCommand $npm @('--prefix', 'functions', 'ci', '--no-audit', '--no-update-notifier')
    Invoke-CheckCommand $npm @('--prefix', 'functions', 'run', 'build', '--no-update-notifier')

    # Isolate Functions from the development .env and .secret.local files.
    # The staged source can resolve the installed dependencies through its parent directories.
    $firebaseConfig = Get-Content -LiteralPath 'firebase.json' -Raw | ConvertFrom-Json
    $stagingDirectory = New-Item -ItemType Directory -Path (Join-Path $functionsDirectory ".firebase-integration-$([guid]::NewGuid())")
    $stagedFunctions = New-Item -ItemType Directory -Path (Join-Path $stagingDirectory.FullName 'functions')
    Copy-Item -LiteralPath 'functions/package.json' -Destination $stagedFunctions.FullName
    Copy-Item -LiteralPath 'functions/lib' -Destination $stagedFunctions.FullName -Recurse
    Copy-Item -LiteralPath 'functions/.secret.local.example' -Destination (Join-Path $stagedFunctions.FullName '.secret.local')
    Copy-Item -LiteralPath $firebaseConfig.firestore.rules, $firebaseConfig.firestore.indexes -Destination $stagingDirectory.FullName

    $configPath = Join-Path $stagingDirectory.FullName 'firebase.json'
    $config = @{
        firestore = $firebaseConfig.firestore
        functions = @{ source = 'functions' }
        emulators = $firebaseConfig.emulators
    } | ConvertTo-Json -Depth 10
    [IO.File]::WriteAllText($configPath, $config)

    $checks = 'node tool/verify-firebase-local.mjs && flutter --no-version-check --suppress-analytics test --no-pub --platform chrome --dart-define=USE_FIREBASE_EMULATORS=true --reporter expanded test/firebase_emulator_test.dart'
    Invoke-CheckCommand $npx @(
        '--yes', '--prefer-offline', "firebase-tools@$($versions.firebaseToolsVersion)",
        'emulators:exec', '--non-interactive', '--project', 'demo-dustk',
        '--config', $configPath, '--only', 'functions,firestore,pubsub', $checks
    )
} finally {
    Pop-Location
    if ($stagingDirectory -and $stagingDirectory.Parent.FullName -eq $functionsDirectory) {
        Remove-Item -LiteralPath $stagingDirectory.FullName -Recurse -Force
    }
}

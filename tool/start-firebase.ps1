$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'dev-env.ps1')
$projectDirectory = Split-Path $PSScriptRoot -Parent
Push-Location $projectDirectory
try {
    if (-not (Test-Path 'functions/.secret.local')) {
        throw 'Create functions/.secret.local using the example or configure-firebase-local.ps1 first.'
    }
    & npm.cmd --prefix functions run build
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    $emulatorArguments = @('-y', 'firebase-tools@latest', 'emulators:start', '--only', 'functions,firestore,pubsub', '--project', 'demo-dustk', '--export-on-exit', '.devtools/firebase-data')
    if (Test-Path '.devtools/firebase-data/firebase-export-metadata.json') {
        $emulatorArguments += @('--import', '.devtools/firebase-data')
    }
    & npx.cmd @emulatorArguments
    exit $LASTEXITCODE
} finally {
    Pop-Location
}

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false

function Invoke-CheckCommand {
    param (
        [string] $Command,
        [string[]] $CommandArguments
    )

    Write-Host "> $Command $($CommandArguments -join ' ')"
    & $Command @CommandArguments
    if ($LASTEXITCODE -ne 0) {
        exit $LASTEXITCODE
    }
}

$versions = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'check-versions.json') -Raw | ConvertFrom-Json
$projectDirectory = Split-Path $PSScriptRoot -Parent
$flutterOptions = @('--no-version-check', '--suppress-analytics')

Push-Location -LiteralPath $projectDirectory
try {
    $flutterInfo = Invoke-CheckCommand 'flutter.bat' ($flutterOptions + @('--version', '--machine'))
    # A fresh Flutter SDK can print tool setup output before its version JSON.
    $flutterVersionJson = ($flutterInfo -join "`n") -replace '(?ms)\A.*?(?=^\{)', ''
    $flutterVersion = $flutterVersionJson | ConvertFrom-Json
    if ($flutterVersion.frameworkVersion -cne $versions.flutterVersion -or $flutterVersion.channel -cne $versions.flutterChannel) {
        throw "Flutter $($versions.flutterVersion) ($($versions.flutterChannel)) is required. Found $($flutterVersion.frameworkVersion) ($($flutterVersion.channel))."
    }

    $nodeVersion = Invoke-CheckCommand 'node.exe' @('--version')
    if ($nodeVersion -cne $versions.nodeVersion) {
        throw "Node.js $($versions.nodeVersion) is required. Found $nodeVersion."
    }

    Invoke-CheckCommand 'flutter.bat' ($flutterOptions + @('pub', 'get', '--enforce-lockfile'))
    Invoke-CheckCommand 'flutter.bat' ($flutterOptions + @('analyze', '--no-pub'))
    Invoke-CheckCommand 'flutter.bat' ($flutterOptions + @('test', '--no-pub'))

    Set-Location -LiteralPath (Join-Path $projectDirectory 'functions')
    Invoke-CheckCommand 'npm.cmd' @('ci', '--no-audit', '--no-update-notifier')
    Invoke-CheckCommand 'npm.cmd' @('run', 'build', '--no-update-notifier')
    Invoke-CheckCommand 'npm.cmd' @('run', 'lint', '--no-update-notifier')
    Invoke-CheckCommand 'npm.cmd' @('test', '--no-update-notifier')
} finally {
    Pop-Location
}

exit 0

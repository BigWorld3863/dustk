$ErrorActionPreference = 'Stop'
$projectDirectory = Split-Path $PSScriptRoot -Parent
$sdkDirectory = Join-Path $projectDirectory '.devtools/flutter'
$sourcePath = Join-Path $sdkDirectory 'packages/flutter_tools/lib/src/test/flutter_web_platform.dart'
$source = [IO.File]::ReadAllText($sourcePath)
$pattern = '(shelf\.Response _localCanvasKitHandler\(shelf\.Request request\) \{\r?\n\s*final String fullPath = )_fileSystem\.path\.fromUri\(request\.url\)(;)'
if ($source -match $pattern) {
    $backup = Join-Path $projectDirectory '.devtools/flutter-web-platform.original.dart'
    if (-not (Test-Path -LiteralPath $backup)) { Copy-Item -LiteralPath $sourcePath -Destination $backup }
    $source = [regex]::Replace($source, $pattern, '$1request.url.path$2')
    [IO.File]::WriteAllText($sourcePath, $source, [Text.UTF8Encoding]::new($false))
    $stampPath = Join-Path $sdkDirectory 'bin/cache/flutter_tools.stamp'
    if (Test-Path -LiteralPath $stampPath) { Remove-Item -LiteralPath $stampPath }
    Write-Output 'Patched Windows CanvasKit test routing; Flutter will rebuild its tool cache.'
} elseif ($source -match '_localCanvasKitHandler\(shelf\.Request request\) \{\r?\n\s*final String fullPath = request\.url\.path;') {
    Write-Output 'Windows CanvasKit test routing is already patched.'
} else {
    throw 'Unrecognized Flutter SDK source; no changes applied.'
}

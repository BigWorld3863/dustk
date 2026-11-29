$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'dev-env.ps1')
$projectDirectory = Split-Path $PSScriptRoot -Parent
Push-Location $projectDirectory
try {
    & git.exe check-ignore --quiet functions/.secret.local
    if ($LASTEXITCODE -ne 0) { throw 'Local secret file must be excluded from Git.' }
    $env:FIREBASE_DEBUG_PATH = Join-Path $projectDirectory '.devtools/firebase-secret-read.log'
    try {
        $serviceKey = (& npx.cmd -y firebase-tools@latest functions:secrets:access AIRKOREA_SERVICE_KEY --project dustk-51e83 | Out-String).Trim()
        if ($LASTEXITCODE -ne 0 -or -not $serviceKey) { throw 'Could not obtain the AirKorea service key.' }
        $randomBytes = New-Object byte[] 32
        $random = [Security.Cryptography.RandomNumberGenerator]::Create()
        try { $random.GetBytes($randomBytes) } finally { $random.Dispose() }
        $localToken = [BitConverter]::ToString($randomBytes).Replace('-', '').ToLowerInvariant()
        $localSecrets = "AIRKOREA_SERVICE_KEY=$($serviceKey | ConvertTo-Json -Compress)`nDUSTK_ADMIN_TOKEN=$localToken`n"
        [IO.File]::WriteAllText((Join-Path $projectDirectory 'functions/.secret.local'), $localSecrets, [Text.UTF8Encoding]::new($false))
        Write-Output 'Local secrets configured; values were not printed.'
    } finally {
        $serviceKey = $null
        $localToken = $null
        $localSecrets = $null
        Remove-Item Env:FIREBASE_DEBUG_PATH -ErrorAction SilentlyContinue
        Get-ChildItem -LiteralPath (Join-Path $projectDirectory '.devtools') -Filter 'firebase-secret-read*.log' | ForEach-Object {
            Remove-Item -LiteralPath $_.FullName
        }
    }
} finally {
    Pop-Location
}

param (
    [Parameter(Mandatory)]
    [ValidateSet('initial', 'updated', 'missing', 'recovered')]
    [string] $Stage
)

$ErrorActionPreference = 'Stop'
$document = 'http://127.0.0.1:8080/v1/projects/demo-dustk/databases/(default)/documents/airQualityLatest/111301'
$headers = @{ Authorization = 'Bearer owner' }
if ($Stage -eq 'missing') {
    Invoke-RestMethod -Uri $document -Headers $headers -Method Delete | Out-Null
    return
}

$reading = @{
    initial   = @{ pm10 = '45'; pm25 = '20'; time = '2026-11-27 10:00' }
    updated   = @{ pm10 = '78'; pm25 = '31'; time = '2026-11-27 11:00' }
    recovered = @{ pm10 = '0'; time = '2026-11-27 12:00' }
}[$Stage]
$pm10 = @{
    value = @{ integerValue = $reading.pm10 }
    status = @{ stringValue = 'ok' }
}
$pm25 = @{ status = @{ stringValue = 'ok' } }
if ($reading.ContainsKey('pm25')) {
    $pm25.value = @{ integerValue = $reading.pm25 }
}
$pollutants = @{
    pm10 = @{ mapValue = @{ fields = $pm10 } }
    pm25 = @{ mapValue = @{ fields = $pm25 } }
}
$body = @{
    fields = @{
        stationCode = @{ stringValue = '111301' }
        stationName = @{ stringValue = 'Widget QA' }
        dataTime = @{ stringValue = $reading.time }
        pollutants = @{ mapValue = @{ fields = $pollutants } }
    }
} | ConvertTo-Json -Depth 10 -Compress
Invoke-RestMethod -Uri $document -Headers $headers -ContentType 'application/json' -Method Patch -Body $body | Out-Null

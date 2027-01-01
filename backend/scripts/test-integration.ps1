<#
.SYNOPSIS
Runs the whole integration suite on disposable MongoDB, Redis and S3
containers and removes them afterwards.

.DESCRIPTION
The tests of internal/app make up nearly all of the time and each one uses
its own database, so they run in parallel parts. Every listed test must
report a result: a part that dies early fails the run instead of passing
with fewer tests. The full output stays in the printed folder on a failure.
#>
param(
    [switch]$KeepDatabase,
    # Each part keeps about one CPU core and MongoDB busy.
    [ValidateRange(1, 8)][int]$Parts = 3
)

$ErrorActionPreference = 'Stop'
$backendRoot = Split-Path -Parent $PSScriptRoot
$composeFile = Join-Path $backendRoot 'testdata\docker-compose.integration.yml'
$projectName = 'ecommerce-integration'
$logs = Join-Path ([IO.Path]::GetTempPath()) "ecommerce-integration-$PID"
$passed = $false

function Start-Part([string]$Name, [string]$Program, [string[]]$Arguments, [string]$Directory) {
    $process = Start-Process -FilePath $Program -ArgumentList $Arguments -WorkingDirectory $Directory `
        -NoNewWindow -PassThru -RedirectStandardOutput "$logs\$Name.log" -RedirectStandardError "$logs\$Name.err.log"
    $null = $process.Handle # keeps ExitCode readable after the process ends
    [pscustomobject]@{ Name = $Name; Process = $process }
}

Push-Location $backendRoot
$running = @()
try {
    New-Item -ItemType Directory -Path $logs | Out-Null
    docker compose --project-name $projectName --file $composeFile up --detach --wait
    if ($LASTEXITCODE -ne 0) {
        throw "Integration database failed to start with exit code $LASTEXITCODE."
    }
    $env:MONGO_TEST_URI = 'mongodb://localhost:27019/?replicaSet=rs0&directConnection=true'
    $env:MEDIA_TEST_S3_ENDPOINT = 'localhost:19095'
    $env:RATE_LIMIT_TEST_REDIS_URL = 'redis://localhost:16380/0'

    $appTests = "$logs\app.test.exe"
    go test -c -tags=integration -o $appTests ./internal/app
    if ($LASTEXITCODE -ne 0) { throw 'The internal/app tests do not compile.' }
    $appDirectory = Join-Path $backendRoot 'internal\app'
    Push-Location $appDirectory
    try { $tests = @(& $appTests '-test.list' '.*' | Where-Object { $_ -like 'Test*' }) } finally { Pop-Location }
    if ($tests.Count -eq 0) { throw 'No tests were found in internal/app.' }
    $packages = @(go list -tags=integration ./... | Where-Object { $_ -notlike '*/internal/app' })

    $clock = [Diagnostics.Stopwatch]::StartNew()
    for ($part = 0; $part -lt $Parts; $part++) {
        $names = @(for ($i = $part; $i -lt $tests.Count; $i += $Parts) { $tests[$i] })
        if ($names.Count -eq 0) { continue }
        $running += Start-Part "app-$part" $appTests @(
            '-test.v', '-test.count=1', '-test.timeout=10m', "-test.run=^($($names -join '|'))`$") $appDirectory
    }
    $running += Start-Part 'packages' 'go' (@('test', '-tags=integration', '-count=1') + $packages) $backendRoot

    $failures = @()
    foreach ($part in $running) {
        $part.Process.WaitForExit()
        if ($part.Process.ExitCode -ne 0) { $failures += "$($part.Name) (exit code $($part.Process.ExitCode))" }
    }
    $results = @(Get-ChildItem $logs -Filter 'app-*.log' | Select-String -Pattern '^--- (PASS|FAIL|SKIP): (\S+)')
    $results | Where-Object { $_.Line -notlike '--- PASS*' } | ForEach-Object { $_.Line }
    Get-Content "$logs\packages.log" | Where-Object { $_ -notmatch 'no test files' }
    if ($results.Count -ne $tests.Count) { $failures += "$($results.Count) of $($tests.Count) app tests reported a result" }
    "internal/app: $($tests.Count) tests in $Parts parts, $([int]$clock.Elapsed.TotalSeconds) s"
    if ($failures.Count -gt 0) {
        Get-ChildItem $logs -Filter '*.log' | Select-String -Pattern '_test\.go:\d+:|^panic|^FAIL' |
            Select-Object -Last 40 | ForEach-Object { "$($_.Filename): $($_.Line)" }
        "Integration tests failed: $($failures -join ', '). Full output: $logs"
    }
    else { $passed = $true }
}
finally {
    foreach ($part in $running) {
        if (-not $part.Process.HasExited) { $part.Process.Kill(); $part.Process.WaitForExit() }
    }
    if (-not $KeepDatabase) {
        docker compose --project-name $projectName --file $composeFile down --volumes
    }
    if ($passed) { Remove-Item -Recurse -Force $logs }
    Pop-Location
}
# After the output, not as an exception: that would lose it in a pipeline.
if (-not $passed) { exit 1 }

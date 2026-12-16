param(
    # Name of this run in docs/perf-log.md and the result files, e.g. baseline
    # or task-1-server-limits.
    [Parameter(Mandatory = $true)][string]$Label,
    # Earlier run to compare against (its <label>-run.json must exist).
    [string]$Baseline = '',
    # How long each k6 scenario runs.
    [string]$Duration = '1m',
    # Catalog and order history size seeded into the disposable database.
    [int]$Products = 50000,
    [int]$Orders = 200000,
    # Browse rate (requests per second) of the stress run.
    [int]$StressRate = 200,
    # Read-scenario rate (requests per second).
    [int]$ReadRate = 30,
    # The API's MAX_IN_FLIGHT_REQUESTS for this run (0 = no load shedding);
    # empty keeps the stack's default.
    [string]$MaxInFlight = '',
    # Leave the stack running afterwards (API on port 18090).
    [switch]$KeepStack
)

# One comparable performance run against the disposable load stack
# (testdata/docker-compose.load.yml):
#  1. start the stack and seed $Products products (loadtest/seed-volume.js);
#  2. k6 checkout.js at its normal rate, then again at $StressRate browse/s;
#  3. seed $Orders orders, turn on MongoDB's profiler (queries over 50 ms);
#  4. k6 reads.js: paging, search, order lists, admin lists, sales report;
#  5. record slow queries and peak container CPU/memory, remove the stack;
#  6. append the summary (with changes against -Baseline) to docs/perf-log.md.
# Results land in backend/loadtest/results/perf/. k6 threshold failures are
# recorded, not fatal: a slow baseline is a result.

# Continue, not Stop: Windows PowerShell 5.1 turns a native command's stderr
# (docker's progress lines) into a terminating error under Stop. Native exit
# codes are checked explicitly and cmdlets that must succeed use -ErrorAction.
$ErrorActionPreference = 'Continue'
$backendRoot = Split-Path -Parent $PSScriptRoot
$repoRoot = Split-Path -Parent $backendRoot
$composeFile = Join-Path $repoRoot 'testdata\docker-compose.load.yml'
$projectName = 'ecommerce-load'
$loadtestDir = Join-Path $backendRoot 'loadtest'
$resultsDir = Join-Path $loadtestDir 'results\perf'
$perfLog = Join-Path $repoRoot 'docs\perf-log.md'
$api = 'http://localhost:18090/api/v1'
$mongo = "${projectName}-mongo-load-1"
New-Item -ItemType Directory -Force -Path $resultsDir | Out-Null

function Invoke-K6([string]$Script, [string]$Out, [hashtable]$Env) {
    $envArgs = @('--env', 'BASE_URL=http://backend-load:8080', '--env', "DURATION=$Duration")
    foreach ($key in $Env.Keys) { $envArgs += @('--env', "$key=$($Env[$key])") }
    docker run --rm --network "${projectName}_default" --volume "${loadtestDir}:/loadtest" @envArgs `
        grafana/k6:2.4.0 run --quiet --summary-export "/loadtest/results/perf/$Out" "/loadtest/$Script" | Out-Host
    Write-Host "k6 $Script exited with $LASTEXITCODE (threshold failures are recorded, not fatal)"
}

function Invoke-Mongo([string]$Script) {
    docker exec $mongo mongosh --quiet ecommerce_load --eval $Script
}

function Invoke-Seed([string]$Mode, [int]$Count) {
    # The script reads MODE and COUNT; prepend them and copy the whole file in.
    $script = Join-Path $resultsDir 'seed-run.js'
    $body = Get-Content -Raw (Join-Path $loadtestDir 'seed-volume.js')
    Set-Content -Path $script -Value ("const MODE = '$Mode', COUNT = $Count;`n" + $body) -Encoding utf8
    docker cp $script "${mongo}:/tmp/seed-run.js" | Out-Null
    Remove-Item $script
    docker exec $mongo mongosh --quiet ecommerce_load /tmp/seed-run.js | Out-Host
    if ($LASTEXITCODE -ne 0) { throw "Seeding $Mode failed." }
}

$sampler = $null
$completed = $false
$env:PERF_MAX_IN_FLIGHT_REQUESTS = $MaxInFlight
if (-not $MaxInFlight) { Remove-Item Env:PERF_MAX_IN_FLIGHT_REQUESTS -ErrorAction SilentlyContinue }
try {
    docker compose --project-name $projectName --file $composeFile up --detach --build --wait
    if ($LASTEXITCODE -ne 0) { throw "Load stack failed to start ($LASTEXITCODE)." }

    # A template product made through the API, cloned by the seed script.
    $login = Invoke-RestMethod -ErrorAction Stop -Method Post -Uri "$api/auth/login" -ContentType 'application/json' `
        -Body '{"email":"seller@example.com","password":"abc12345"}'
    $token = $login.data.token
    Invoke-RestMethod -ErrorAction Stop -Method Post -Uri "$api/products" -ContentType 'application/json' `
        -Headers @{ Authorization = "Bearer $token" } `
        -Body '{"name":"Template Lamp","description":"Template for volume seeding.","price":499,"stock":50,"category":"Electronics","images":[]}' | Out-Null
    Invoke-Seed 'products' $Products

    # Peak CPU / memory per container, sampled every 5 s through the runs.
    $samplesFile = Join-Path $resultsDir "$Label-stats.csv"
    Remove-Item $samplesFile -ErrorAction SilentlyContinue
    $sampler = Start-Job -ArgumentList $samplesFile, $projectName -ScriptBlock {
        param($file, $project)
        while ($true) {
            docker stats --no-stream --format '{{.Name}},{{.CPUPerc}},{{.MemUsage}}' |
                Where-Object { $_ -like "$project*" } | Add-Content -Path $file
            Start-Sleep -Seconds 5
        }
    }

    Invoke-K6 'checkout.js' "$Label-checkout.json" @{}
    Invoke-K6 'checkout.js' "$Label-stress.json" @{ BROWSE_RATE = $StressRate; BROWSE_MAX_VUS = 400 }

    Invoke-Seed 'orders' $Orders
    Invoke-Mongo 'db.setProfilingLevel(0); db.system.profile.drop(); db.setProfilingLevel(1, { slowms: 50 })' | Out-Null
    Invoke-K6 'reads.js' "$Label-reads.json" @{ READ_RATE = $ReadRate }

    $slow = Invoke-Mongo @'
const top = db.system.profile.aggregate([
  { $match: { ns: { $not: /system\.profile$/ } } },
  { $group: { _id: { ns: '$ns', op: '$op', plan: '$planSummary' }, count: { $sum: 1 }, maxMillis: { $max: '$millis' } } },
  { $sort: { count: -1 } },
  { $limit: 12 },
]).toArray().map((row) => ({ ns: row._id.ns.replace('ecommerce_load.', ''), op: row._id.op, plan: row._id.plan || '', count: row.count, maxMillis: row.maxMillis }));
print(JSON.stringify({ slowms: 50, count: db.system.profile.countDocuments({ ns: { $not: /system\.profile$/ } }), top }));
'@
    Set-Content -Path (Join-Path $resultsDir "$Label-slow-queries.json") -Value $slow -Encoding utf8
    # Bytes on the API-MongoDB wire over the whole run (logical vs physical
    # shows what wire compression saved; since task 8).
    $network = Invoke-Mongo 'const n = db.serverStatus().network; print(JSON.stringify({ bytesIn: n.bytesIn, bytesOut: n.bytesOut, physicalBytesIn: n.physicalBytesIn, physicalBytesOut: n.physicalBytesOut, compression: n.compression }))'
    Set-Content -Path (Join-Path $resultsDir "$Label-mongo-network.json") -Value $network -Encoding utf8
    # The API's own view: per-command MongoDB latency (since task 3).
    try {
        (Invoke-WebRequest -UseBasicParsing -Uri 'http://localhost:18090/metrics').Content |
            Set-Content -Path (Join-Path $resultsDir "$Label-metrics.txt") -Encoding utf8
    } catch { Write-Host 'No /metrics snapshot.' }
    $completed = $true
}
finally {
    if ($sampler) {
        Stop-Job $sampler; Remove-Job $sampler
        $peaks = @{}
        if (Test-Path $samplesFile) {
            foreach ($line in Get-Content $samplesFile) {
                $name, $cpu, $mem = $line.Split(',')
                $short = $name -replace "^$projectName-", '' -replace '-1$', ''
                $cpuValue = [double]($cpu.TrimEnd('%'))
                if (-not $peaks[$short] -or $cpuValue -gt $peaks[$short].cpuValue) {
                    $peaks[$short] = @{ cpuValue = $cpuValue; cpu = $cpu; memory = ($mem -split ' / ')[0] }
                }
            }
            $resources = @{}
            foreach ($key in $peaks.Keys) { $resources[$key] = @{ cpu = $peaks[$key].cpu; memory = $peaks[$key].memory } }
            $resources | ConvertTo-Json | Set-Content -Path (Join-Path $resultsDir "$Label-resources.json") -Encoding utf8
        }
    }
    if (-not $KeepStack) {
        docker compose --project-name $projectName --file $composeFile down --volumes
    }
}

if (-not $completed) {
    Write-Error "Run '$Label' did not finish; nothing was added to $perfLog."
    exit 1
}
$section = node (Join-Path $loadtestDir 'summarize.mjs') $resultsDir $Label $Baseline
if ($LASTEXITCODE -ne 0) { throw 'Summarizing failed.' }
Add-Content -Path $perfLog -Value ("`n" + ($section -join "`n")) -Encoding utf8
Write-Host "Appended '$Label' to $perfLog"

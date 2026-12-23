param(
    # Leave the stack running after the test (inspect it on port 18090).
    [switch]$KeepStack,
    # How long the browse and checkout scenarios run, for example 30s or 5m.
    [string]$Duration = '1m',
    # API processes on the same database; customers are shared between them.
    [ValidateRange(1, 3)][int]$ApiInstances = 1
)

# Runs backend/loadtest/checkout.js with the grafana/k6 image against the
# disposable stack in testdata/docker-compose.load.yml, then removes the
# stack. The k6 summary is written to backend/loadtest/results/summary.json.
# The exit code is non-zero when a threshold (latency, errors, oversold
# stock) fails.

$ErrorActionPreference = 'Stop'
$backendRoot = Split-Path -Parent $PSScriptRoot
$repoRoot = Split-Path -Parent $backendRoot
$composeFile = Join-Path $repoRoot 'testdata\docker-compose.load.yml'
$projectName = 'ecommerce-load'
$loadtestDir = Join-Path $backendRoot 'loadtest'
$resultsDir = Join-Path $loadtestDir 'results'
$apiUrls = @('http://backend-load:8080')
for ($i = 2; $i -le $ApiInstances; $i++) { $apiUrls += "http://backend-load-${i}:8080" }
$stack = @('--project-name', $projectName, '--file', $composeFile, '--profile', "instances-$ApiInstances")

New-Item -ItemType Directory -Force -Path $resultsDir | Out-Null
try {
    docker compose @stack up --detach --build --wait
    if ($LASTEXITCODE -ne 0) {
        throw "Load-test stack failed to start with exit code $LASTEXITCODE."
    }
    docker run --rm `
        --network "${projectName}_default" `
        --volume "${loadtestDir}:/loadtest" `
        --env "BASE_URL=$($apiUrls -join ',')" `
        --env DURATION=$Duration `
        grafana/k6:2.4.0 run --summary-export /loadtest/results/summary.json /loadtest/checkout.js
    if ($LASTEXITCODE -ne 0) {
        throw "Load test failed with exit code $LASTEXITCODE (a threshold or check did not pass)."
    }
    # Aborted transactions show how often checkouts collided.
    docker exec "${projectName}-mongo-load-1" mongosh --quiet --eval 'const t = db.serverStatus().transactions; print("transactions committed " + t.totalCommitted + ", aborted " + t.totalAborted)'
}
finally {
    if (-not $KeepStack) {
        docker compose @stack down --volumes
    }
}

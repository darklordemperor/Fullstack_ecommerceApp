param(
    [switch]$KeepDatabase
)

$ErrorActionPreference = 'Stop'
$backendRoot = Split-Path -Parent $PSScriptRoot
$composeFile = Join-Path $backendRoot 'testdata\docker-compose.integration.yml'
$projectName = 'ecommerce-integration'

Push-Location $backendRoot
try {
    docker compose --project-name $projectName --file $composeFile up --detach --wait
    if ($LASTEXITCODE -ne 0) {
        throw "Integration database failed to start with exit code $LASTEXITCODE."
    }
    $env:MONGO_TEST_URI = 'mongodb://localhost:27019/?replicaSet=rs0&directConnection=true'
    go test -tags=integration -count=1 ./...
    if ($LASTEXITCODE -ne 0) {
        throw "Integration tests failed with exit code $LASTEXITCODE."
    }
}
finally {
    if (-not $KeepDatabase) {
        docker compose --project-name $projectName --file $composeFile down --volumes
    }
    Pop-Location
}

param(
    # Leave the stack running after the test (API instances on 18091 and 18092).
    [switch]$KeepStack,
    # Customers, each with one open chat stream.
    [int]$Conversations = 200,
    # Shop replies per conversation.
    [int]$Rounds = 5
)

# Runs backend/loadtest/chatload against the disposable two-instance stack in
# testdata/docker-compose.chatload.yml (shared Redis for chat events), then
# removes the stack. The summary is written to
# backend/loadtest/results/chat-summary.json. The exit code is non-zero when a
# stream does not connect, a reply does not arrive, or p95 delivery is too slow.

$ErrorActionPreference = 'Stop'
$backendRoot = Split-Path -Parent $PSScriptRoot
$repoRoot = Split-Path -Parent $backendRoot
$composeFile = Join-Path $repoRoot 'testdata\docker-compose.chatload.yml'
$projectName = 'ecommerce-chatload'

try {
    docker compose --project-name $projectName --file $composeFile up --detach --build --wait
    if ($LASTEXITCODE -ne 0) {
        throw "Chat load stack failed to start with exit code $LASTEXITCODE."
    }
    Push-Location $backendRoot
    try {
        $env:API_A = 'http://localhost:18091/api/v1'
        $env:API_B = 'http://localhost:18092/api/v1'
        $env:CONVERSATIONS = "$Conversations"
        $env:ROUNDS = "$Rounds"
        go run ./loadtest/chatload
        if ($LASTEXITCODE -ne 0) {
            throw "Chat load test failed with exit code $LASTEXITCODE (a threshold did not pass)."
        }
    }
    finally {
        Pop-Location
    }
}
finally {
    if (-not $KeepStack) {
        docker compose --project-name $projectName --file $composeFile down --volumes
    }
}

param(
    # Name of the k6 summary in backend/loadtest/results/perf/.
    [string]$Label = 'offers',
    # Customers ordering at the same time.
    [ValidateRange(1, 50)][int]$Customers = 10,
    # Seconds per stage; there are three.
    [int]$StageSeconds = 18,
    # Leave the stack running after the test (API on port 18090).
    [switch]$KeepStack
)

# Measures what bundles and loyalty points add to a checkout
# (backend/loadtest/offers.js) on the disposable load stack, and removes the
# stack. Every customer gets 300 lots of 3 points, 200 of them spent, like
# somebody who has bought for a year. The exit code is non-zero when a
# checkout fails or is too slow.

$ErrorActionPreference = 'Continue'
$backendRoot = Split-Path -Parent $PSScriptRoot
$composeFile = Join-Path (Split-Path -Parent $backendRoot) 'testdata\docker-compose.load.yml'
$projectName = 'ecommerce-load'
$loadtestDir = Join-Path $backendRoot 'loadtest'
New-Item -ItemType Directory -Force -Path (Join-Path $loadtestDir 'results\perf') | Out-Null

function Invoke-K6([string[]]$Options) {
    docker run --rm --network "${projectName}_default" --volume "${loadtestDir}:/loadtest" `
        --env BASE_URL=http://backend-load:8080 --env "VUS=$Customers" --env "STAGE=$StageSeconds" `
        @Options | Out-Host
    if ($LASTEXITCODE -ne 0) { throw "k6 failed with exit code $LASTEXITCODE." }
}

try {
    docker compose --project-name $projectName --file $composeFile up --detach --build --wait
    if ($LASTEXITCODE -ne 0) { throw "Load-test stack failed to start with exit code $LASTEXITCODE." }
    Invoke-K6 @('--env', 'PREPARE=1', 'grafana/k6:2.4.0', 'run', '--quiet', '/loadtest/offers.js')
    docker exec "${projectName}-mongo-load-1" mongosh --quiet ecommerce_load --eval @'
const now = new Date(), day = 86400000;
db.users.find({ email: /^offers-/ }, { _id: 1 }).forEach((user) => {
  db.point_lots.insertMany(Array.from({ length: 300 }, (_, i) => ({
    user_id: user._id, order_id: new ObjectId(), kind: 'earned', points: 3, left: i < 200 ? 0 : 3,
    created_at: new Date(now - (340 - i) * day), expires_at: new Date(now.getTime() + (25 + i) * day),
  })));
});
print(db.point_lots.countDocuments({ left: { $gt: 0 } }), 'open lots');
'@
    if ($LASTEXITCODE -ne 0) { throw 'Adding the points failed.' }
    Invoke-K6 @('grafana/k6:2.4.0', 'run', '--quiet', '--summary-export', "/loadtest/results/perf/$Label.json", '/loadtest/offers.js')
    docker exec "${projectName}-mongo-load-1" mongosh --quiet --eval "const t = db.serverStatus().transactions; print('transactions committed', t.totalCommitted, 'aborted', t.totalAborted)"
}
finally {
    if (-not $KeepStack) { docker compose --project-name $projectName --file $composeFile down --volumes }
}

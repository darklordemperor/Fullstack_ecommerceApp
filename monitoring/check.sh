#!/usr/bin/env bash
# Checks the monitoring configuration with the tools' own validators, in the
# image versions docker-compose.yml runs. Needs Docker; starts no stack.
set -euo pipefail
cd "$(dirname "$0")"
# Git Bash would rewrite the container paths below.
export MSYS_NO_PATHCONV=1
dir=$(pwd -W 2>/dev/null || pwd)

image() { sed -n "s|^ *image: \($1:.*\)$|\1|p" ../docker-compose.yml | tr -d '\r' | head -1; }

echo "== Prometheus configuration and alert rules"
prometheus=$(image prom/prometheus)
docker run --rm --entrypoint promtool -v "$dir:/etc/prometheus:ro" "$prometheus" \
  check config /etc/prometheus/prometheus.yml
docker run --rm --entrypoint promtool -v "$dir:/etc/prometheus:ro" "$prometheus" \
  test rules /etc/prometheus/alerts.test.yml

echo "== Loki configuration"
docker run --rm -v "$dir/loki:/etc/loki:ro" "$(image grafana/loki)" \
  -config.file=/etc/loki/loki.yml -verify-config

echo "== Alloy configuration"
docker run --rm -e COMPOSE_PROJECT=check -v "$dir/alloy:/etc/alloy:ro" "$(image grafana/alloy)" \
  validate /etc/alloy/config.alloy
docker run --rm -v "$dir/alloy:/etc/alloy:ro" "$(image grafana/alloy)" \
  fmt --test /etc/alloy/config.alloy

echo "== Alertmanager configuration"
docker run --rm --entrypoint amtool -v "$dir/alertmanager:/etc/alertmanager:ro" "$(image prom/alertmanager)" \
  check-config /etc/alertmanager/alertmanager.yml

echo "== Every alert has a runbook section"
for alert in $(sed -n 's/^ *- alert: //p' alerts.yml | tr -d '\r'); do
  grep -q "^### $alert" ../docs/observability-runbook.md || { echo "missing: $alert"; exit 1; }
done

echo "== Dashboards"
for file in grafana/provisioning/dashboards/*.json; do
  node -e '
    const d = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"));
    const ids = d.panels.map((p) => p.id);
    const uids = d.panels.flatMap((p) => [p, ...(p.targets ?? [])]).map((x) => x.datasource?.uid).filter(Boolean);
    if (!d.uid || new Set(ids).size !== ids.length || uids.some((u) => !["prometheus", "loki", "jaeger"].includes(u))) process.exit(1);
    console.log(`${process.argv[1]}: ${ids.length} panels`);
  ' "$file" || { echo "invalid: $file"; exit 1; }
done

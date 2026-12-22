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

#!/usr/bin/env bash
# docker compose for the disposable observability stack:
#   bash monitoring/stack.sh up -d --build --wait
#   bash monitoring/stack.sh down --volumes
# STACK_FAULTS=1 adds the faults of monitoring/alert-drill.mjs.
set -euo pipefail
cd "$(dirname "$0")/.."
exec docker compose -f docker-compose.yml -f docker-compose.scale.yml \
  -f testdata/docker-compose.observability.yml ${STACK_FAULTS:+-f testdata/docker-compose.alert-faults.yml} --profile monitoring "$@"

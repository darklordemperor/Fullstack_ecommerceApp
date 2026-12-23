#!/usr/bin/env bash
# Checks what customers get when nginx itself has to refuse a request: the
# API's error envelope with a reference that is also in the log. Uses
# throwaway containers and no API; takes about 40 seconds.
set -euo pipefail
cd "$(dirname "$0")"
export MSYS_NO_PATHCONV=1
dir=$(pwd -W 2>/dev/null || pwd)
name="lb-test-$$"
image=$(sed -n 's/^ *image: \(nginx:.*\)$/\1/p' ../docker-compose.scale.yml | tr -d '\r')
trap 'docker rm -f "$name-lb" "$name-api" "$name-api2" >/dev/null 2>&1; docker network rm "$name" >/dev/null 2>&1' EXIT

docker network create "$name" >/dev/null
# Accepts connections on 8080 and never answers, like a frozen replica;
# nothing listens on 8081.
docker run -d --name "$name-api" --network "$name" --network-alias backend "$image" \
  sh -c 'while true; do nc -l -p 8080 -e sleep 60; done' >/dev/null
docker run -d --name "$name-lb" --network "$name" -v "$dir/nginx.conf:/etc/nginx/nginx.conf:ro" "$image" >/dev/null
sleep 2

request() { docker exec "$name-lb" curl -s -m 60 -w '\n%{http_code} %{content_type}' "$@" http://127.0.0.1:8080/api/v1/products; }
expect() { # what, answer, status, code, reference
  if [[ "$2" == *"\"code\":\"$4\""* && "$2" == *"\"request_id\":\"$5\""* && "$2" == *"$3 application/json" ]]; then
    echo "ok    $1"
  else
    echo "FAIL  $1: $2"; exit 1
  fi
}

expect "a body over the limit" "$(docker exec "$name-lb" sh -c 'head -c 13000000 /dev/zero > /tmp/big'; request -H 'X-Request-ID: app-413' -H 'Expect:' --data-binary @/tmp/big)" 413 payload_too_large app-413
expect "a frozen API" "$(request -H 'X-Request-ID: app-504')" 504 gateway_timeout app-504
docker rm -f "$name-api" >/dev/null
# An API that refuses work (overload, Stripe down) is alive. Counting its 503
# as a failure once took every replica out and turned all requests into 502.
# Two replicas, because nginx never gives up on an only one.
for replica in api api2; do
  docker run -d --name "$name-$replica" --network "$name" --network-alias backend "$image" sh -c \
    "echo 'server { listen 8080; location / { default_type application/json; return 503 busy; } }' > /etc/nginx/conf.d/default.conf; exec nginx -g 'daemon off;'" >/dev/null
done
sleep 12 # DNS is asked again every 10 s
busy=$(for _ in $(seq 12); do request | tail -1; echo; done | grep . | sort | uniq -c | xargs)
[ "$busy" = "12 503 application/json" ] && echo "ok    a refusal by the API reaches the customer, every time" \
  || { echo "FAIL  API answering 503: $busy"; exit 1; }
docker rm -f "$name-api" "$name-api2" >/dev/null
gone=$(request -H 'X-Request-ID: bad"id')
[[ "$gone" == *'"code":"service_unavailable"'* || "$gone" == *'"code":"gateway_timeout"'* ]] && [[ "$gone" != *'bad"id'* ]] \
  && echo "ok    no API at all, and an unsafe id is replaced" || { echo "FAIL  no API: $gone"; exit 1; }
docker logs "$name-lb" 2>/dev/null | grep -q '"level":"ERROR".*"request_id":"app-504".*"status":504' \
  && echo "ok    the log line has the reference" || { echo "FAIL  no log line"; docker logs "$name-lb" 2>&1 | tail -5; exit 1; }

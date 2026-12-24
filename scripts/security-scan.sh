#!/usr/bin/env bash
# Looks for leaked secrets in the whole git history and for known holes in
# the API image. Needs Docker and a full clone; nothing leaves the machine.
#
#   bash scripts/security-scan.sh secrets [git log range]   default: everything
#   bash scripts/security-scan.sh image      builds backend/Dockerfile
#   bash scripts/security-scan.sh services   report only: images we only run
#
# The scanners are pinned by digest: they read everything, so a tampered
# release must not slip in with a tag. Dependabot does not see them here;
# update both lines by hand now and then.
set -euo pipefail
cd "$(dirname "$0")/.."
export MSYS_NO_PATHCONV=1
root=$(pwd -W 2>/dev/null || pwd)
gitleaks=zricethezav/gitleaks:v8.30.1@sha256:c00b6bd0aeb3071cbcb79009cb16a60dd9e0a7c60e2be9ab65d25e6bc8abbb7f
grype=anchore/grype:v0.122.1@sha256:661583704a253c0448ed63998b5ea2cd9d5a76ee71eedc4aed439b8ce3e93a1c

case "${1:-}" in
  secrets)
    # gitleaks exits 0 even when git failed and it read nothing.
    status=0
    report=$(docker run --rm -v "$root:/repo:ro" "$gitleaks" git /repo --config /repo/.gitleaks.toml \
      --redact --no-banner --no-color --verbose ${2:+--log-opts="$2"} 2>&1) || status=$?
    printf '%s\n' "$report"
    if grep -qE ' (ERR|FTL) ' <<<"$report"; then
      echo "security-scan: the history could not be read, so this proves nothing" >&2
      exit 1
    fi
    exit "$status"
    ;;
  image | services)
    work=$(mktemp -d)
    trap 'rm -rf "$work"' EXIT
    mount=$(cd "$work" && (pwd -W 2>/dev/null || pwd))
    if [ "$1" = image ]; then
      docker build -q --pull --no-cache-filter runtime -t ecommerce-scan-backend backend >/dev/null
      images=ecommerce-scan-backend
      # Only what an update would fix can be acted on, so only that blocks.
      options="--only-fixed --fail-on high"
    else
      images=$(sed -n 's/^ *image: *\([^ ]*\).*$/\1/p' docker-compose.yml docker-compose.scale.yml | tr -d '\r' | sort -u)
      options="--only-fixed"
    fi
    # The scanner gets each image as a file, not the Docker socket.
    for image in $images; do
      echo "== $image"
      [ "$1" = image ] || docker pull -q "$image" >/dev/null
      docker save -o "$mount/image.tar" "$image"
      docker run --rm -v "$mount:/scan:ro" -v ecommerce-grype-db:/db -e GRYPE_DB_CACHE_DIR=/db \
        "$grype" docker-archive:/scan/image.tar $options --quiet
    done
    ;;
  *)
    echo "usage: $0 secrets | image | services" >&2
    exit 2
    ;;
esac

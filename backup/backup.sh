#!/usr/bin/env bash
# MongoDB backups. Runs inside the mongo image (docker-compose.yml, profile
# "backup"), which has every tool it needs.
#
#   backup.sh loop            create one now, then one every BACKUP_EVERY_HOURS
#   backup.sh create          one backup, proven by restoring it
#   backup.sh verify FILE     restore FILE into a throwaway server
#   backup.sh restore FILE --replace-live-data
#   backup.sh list | fresh    fresh: is the newest one recent? (health check)
#
# A backup covers the whole server at one moment (--oplog), so an order,
# its stock and its payment always match. It holds personal data and
# password hashes: keep the files as private as the database.
set -euo pipefail
umask 077
uri=${MONGO_URI:?set MONGO_URI}
dir=${BACKUP_DIR:-/backups}
every=${BACKUP_EVERY_HOURS:-24}
keep_days=${BACKUP_KEEP_DAYS:-14}
required=${BACKUP_REQUIRED_COLLECTION:-schema_migrations}
scratch=''
server=''

log() { printf '{"time":"%s","level":"%s","msg":"%s"}\n' "$(date -u +%FT%TZ)" "$1" "$2"; }
cleanup() {
  [ -z "$server" ] || { kill "$server" 2>/dev/null || true; wait "$server" 2>/dev/null || true; }
  [ -z "$scratch" ] || rm -rf "$scratch"
  server='' scratch=''
}
trap cleanup EXIT

verify() { # Restores into a server of its own; prints what came back.
  local file=$1 port=27999 output
  scratch=$(mktemp -d)
  mongod --dbpath "$scratch" --port $port --bind_ip 127.0.0.1 --wiredTigerCacheSizeGB 0.25 \
    --setParameter diagnosticDataCollectionEnabled=false >"$scratch.log" 2>&1 &
  server=$!
  for _ in $(seq 60); do
    mongosh --quiet --port $port --eval 'db.version()' >/dev/null 2>&1 && break
    sleep 0.5
  done
  if ! output=$(mongorestore --port $port --archive="$file" --gzip --oplogReplay --stopOnError 2>&1); then
    log ERROR "$(basename "$file") cannot be restored: $(tail -1 <<<"$output" | tr -d '"\\' | cut -c1-300)"
    cleanup; return 1
  fi
  output=$(mongosh --quiet --port $port --eval "
    let documents = 0, collections = 0, found = false;
    for (const { name } of db.adminCommand({ listDatabases: 1 }).databases) {
      if (['admin', 'config', 'local'].includes(name)) continue;
      const one = db.getSiblingDB(name);
      for (const { name: collection, type } of one.getCollectionInfos()) {
        if (type !== 'collection') continue;
        if (one.getCollection(collection).validate().valid !== true) { print('INVALID ' + collection); quit(1); }
        const count = one.getCollection(collection).countDocuments();
        collections++; documents += count;
        found ||= collection === '$required' && count > 0;
      }
    }
    if (!found) { print('MISSING $required'); quit(1); }
    print(collections + ' collections, ' + documents + ' documents');") || {
      log ERROR "$(basename "$file") restores to something unusable: $(tail -1 <<<"$output")"
      cleanup; return 1
    }
  cleanup
  rm -f "$scratch.log"
  log INFO "$(basename "$file") restored completely: $output"
}

create() {
  local name file
  mkdir -p "$dir"
  rm -f "$dir"/*.partial
  name="mongo-$(date -u +%Y%m%dT%H%M%SZ).archive.gz"
  file="$dir/$name.partial"
  if ! mongodump --uri="$uri" --archive="$file" --gzip --oplog --quiet; then
    rm -f "$file"; log ERROR "mongodump failed"; return 1
  fi
  # Only a backup that has been restored once gets its final name.
  verify "$file" || { rm -f "$file"; return 1; }
  mv "$file" "$dir/$name"
  log INFO "$name kept, $(du -h "$dir/$name" | cut -f1)"
  # Old ones go only after a new one exists, and never the newest three.
  ls -1 "$dir"/mongo-*.archive.gz | sort -r | tail -n +4 | while read -r old; do
    [ -z "$(find "$old" -mmin +$((keep_days * 1440)))" ] || { rm -f "$old"; log INFO "$(basename "$old") removed, older than $keep_days days"; }
  done
}

case "${1:-}" in
  loop)
    while true; do
      # A process of its own: inside "if", set -e would ignore failed steps.
      if bash "$0" create; then pause=$((every * 3600)); else pause=600; fi
      sleep $pause & wait $!
    done
    ;;
  create) create ;;
  verify) verify "${2:?which file?}" ;;
  restore)
    file=${2:?which file?}
    if [ "${3:-}" != --replace-live-data ]; then
      echo "This replaces every collection in the live database that the backup contains." >&2
      echo "Stop the API and the worker first, then add --replace-live-data." >&2
      exit 2
    fi
    verify "$file"
    mongorestore --uri="$uri" --archive="$file" --gzip --oplogReplay --drop --stopOnError --quiet
    log INFO "$(basename "$file") is live"
    ;;
  list) ls -lh "$dir" | tail -n +2 ;;
  fresh) [ -n "$(find "$dir" -name 'mongo-*.archive.gz' -mmin -$((every * 60 + 120)) | head -1)" ] ;;
  *) sed -n '2,13p' "$0"; exit 2 ;;
esac

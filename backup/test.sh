#!/usr/bin/env bash
# Proves backup.sh on a disposable MongoDB: loses the data and gets it back,
# refuses a damaged file, and tidies up without removing the last backups.
set -euo pipefail
cd "$(dirname "$0")"
export MSYS_NO_PATHCONV=1
dir=$(pwd -W 2>/dev/null || pwd)
name="backup-test-$$"
image=$(sed -n 's/^ *image: \(mongo:.*\)$/\1/p' ../docker-compose.yml | tr -d '\r' | head -1)
trap 'docker rm -f "$name" >/dev/null 2>&1' EXIT
docker run -d --name "$name" --tmpfs /data/db --tmpfs /backups -v "$dir/backup.sh:/backup.sh:ro" \
  -e MONGO_URI='mongodb://127.0.0.1:27017/?replicaSet=rs0&directConnection=true' "$image" --replSet rs0 >/dev/null
shell() { docker exec "$name" mongosh --quiet shop --eval "$1"; }
backup() { docker exec "$name" bash /backup.sh "$@"; }
ok() { echo "ok    $1"; }
fail() { echo "FAIL  $1"; exit 1; }
for _ in $(seq 60); do shell 'try { rs.status().ok } catch { rs.initiate({_id:"rs0",members:[{_id:0,host:"127.0.0.1:27017"}]}) }; db.hello().isWritablePrimary' 2>/dev/null | grep -q true && break; sleep 1; done

shell 'db.schema_migrations.insertOne({_id: 31});
  db.createCollection("orders", {validator: {$jsonSchema: {required: ["total_satang"]}}});
  db.orders.createIndex({reference: 1}, {unique: true, name: "unique_reference"});
  db.orders.insertMany([...Array(20000).keys()].map(i => ({reference: "o" + i, total_satang: Long(i), paid_at: new Date()})));
  db.stock.insertOne({_id: 1, sold: 0}); db.sales.insertOne({_id: 0})' >/dev/null

# Each sale changes two collections in one transaction while the backup runs.
# mongosh renames its process, so it is stopped by the id kept here.
docker exec -d "$name" sh -c 'echo $$ > /tmp/sales.pid; exec mongosh --quiet shop --eval "$1"' sales '
  const s = db.getMongo().startSession(), d = s.getDatabase("shop");
  for (let i = 1; i < 1e6; i++) s.withTransaction(() => { d.sales.insertOne({_id: i}); d.stock.updateOne({_id: 1}, {$inc: {sold: 1}}); })'
sold() { shell 'print(db.stock.findOne().sold)'; }
for _ in $(seq 60); do [ "$(sold)" -gt 0 ] && break; sleep 0.5; done
[[ $(backup create) == *'restored completely'* ]] && ok "a backup taken during sales restores" || fail "create"
file=$(docker exec "$name" sh -c 'ls /backups/*.gz')
docker exec "$name" sh -c 'kill "$(cat /tmp/sales.pid)"; while kill -0 "$(cat /tmp/sales.pid)" 2>/dev/null; do sleep 0.1; done'
sold_live=$(sold)
sleep 1
[ "$(sold)" = "$sold_live" ] || fail "sales did not stop before the restore"

shell 'db.dropDatabase()' >/dev/null
backup restore "$file" >/dev/null 2>&1 && fail "restore ran without the confirmation" || ok "restore needs the explicit flag"
[[ $(backup restore "$file" --replace-live-data) == *'is live'* ]] || fail "restore"
result=$(shell 'const sold = db.stock.findOne().sold, sales = db.sales.countDocuments() - 1;
  let guarded = 0; try { db.orders.insertOne({reference: "x"}) } catch { guarded++ } try { db.orders.insertOne({reference: "o1", total_satang: 1}) } catch { guarded++ }
  print([db.orders.countDocuments(), guarded, sales, sold].join(" "))')
read -r orders guarded sales stock <<<"$result"
[ "$orders $guarded" = "20000 2" ] && [ "$sales" = "$stock" ] && ok "all orders are back, sales match stock, index and validator work" \
  || fail "restored data: $orders orders, $guarded of 2 guards, $sales sales for $stock sold"
[ "$sales" -gt 0 ] && [ "$sales" -lt "$sold_live" ] && ok "the backup is one moment while sales went on ($sales of $sold_live)" || fail "no sales during the backup: $sales of $sold_live"

docker exec "$name" sh -c "head -c 20000 $file > /tmp/damaged.gz"
backup verify /tmp/damaged.gz >/dev/null 2>&1 && fail "a damaged file passed" || ok "a damaged file is refused"

docker exec "$name" sh -c 'for d in 1 2 3 4 5; do touch -d "$((d + 20)) days ago" /backups/mongo-2020010${d}T000000Z.archive.gz; done'
backup create >/dev/null
left=$(docker exec "$name" sh -c 'ls /backups | wc -l')
[ "$left" = 3 ] && ok "old backups are removed, the newest three stay" || fail "$left files left"
backup fresh && ok "the health check sees a recent backup" || fail "fresh"
docker exec "$name" sh -c '[ "$(stat -c %a /backups/*.gz | sort -u | head -1)" = 600 ]' && ok "only the owner can read the files" || fail "file mode"

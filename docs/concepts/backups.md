# How do we distinguish an archive from a usable backup?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Deployment and recovery

An operator needs more than a file with today's date.

```mermaid
flowchart TD
    A["Dump with oplog"] --> B["Verify scratch restore"]
    B --> C["Keep and rotate"]
    B -->|Verification fails| D["Keep previous backups"]
```

## Follow the implementation

The backup script writes a compressed partial archive with the operation log and verifies a scratch restoration before promotion.

[backup.sh · L73–81](../../backup/backup.sh#L73-L81)

```bash
name="mongo-$(date -u +%Y%m%dT%H%M%SZ).archive.gz"
file="$dir/$name.partial"
if ! mongodump --uri="$uri" --archive="$file" --gzip --oplog --quiet; then
  rm -f "$file"; log ERROR "mongodump failed"; return 1
fi
# Only a backup that has been restored once gets its final name.
verify "$file" || { rm -f "$file"; return 1; }
mv "$file" "$dir/$name"
log INFO "$name kept, $(du -h "$dir/$name" | cut -f1)"
```

## Outcome and limits

Pruning follows success and protects the newest three. This is a MongoDB procedure. External media, off-site retention and measured recovery time require separate evidence.

[backup.sh · L82–85](../../backup/backup.sh#L82-L85)

```bash
# Old ones go only after a new one exists, and never the newest three.
ls -1 "$dir"/mongo-*.archive.gz | sort -r | tail -n +4 | while read -r old; do
  [ -z "$(find "$old" -mmin +$((keep_days * 1440)))" ] || { rm -f "$old"; log INFO "$(basename "$old") removed, older than $keep_days days"; }
done
```

## Check it

[Verification source · test.sh](../../backup/test.sh)

Read the verify function and the backup runbook. Confirm rename follows verification. Do not run restore or cleanup against a live environment.

Related · [What does a product photo store in MongoDB?](media.md)

---

Previous · [Can a proxy retry a busy checkout?](load-balancing.md)

Next · [How can an operator follow one failed request?](request-logs.md)

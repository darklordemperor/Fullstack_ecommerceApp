# Backup and restore

`backup/backup.sh` copies the whole MongoDB server at one moment, then
restores that copy into a throwaway server. Only a copy that came back
complete is kept. Backups older than 14 days are removed, but never the
newest three.

## Turn it on

```bash
docker compose --profile backup up -d backup
docker compose --profile backup ps backup      # unhealthy = no recent backup
docker compose --profile backup logs backup    # what each backup contained
```

Set `BACKUP_PATH` in the root `.env` to a folder on another disk or a mounted
bucket. The default volume is on the same disk as the database, which
protects against mistakes but not against losing that disk. A managed MongoDB
(Atlas) has its own backups; use those instead.

## Restore after a loss

1. Stop everything that writes: `docker compose stop backend` (and `worker`).
2. Find the backup: `docker compose --profile backup run --rm backup list`
3. Restore it. It is checked first; the live collections are then replaced:

   ```bash
   docker compose --profile backup run --rm backup restore /backups/<file> --replace-live-data
   ```

4. Start the API again. It applies newer migrations by itself.
5. Compare the payments since the backup with Stripe: orders placed after it
   are gone from the database, but their customers may have paid.

At most one day of data is lost (`BACKUP_EVERY_HOURS` shortens that).

## What to know

- The files hold personal data and password hashes, readable only by their
  owner. Keep them on an encrypted disk.
- An account erased today stays in older backups until they expire. A
  restore brings back accounts erased after that backup, and the only list
  of them is the log (`account deleted by its owner`, with the user id):
  search Loki for it and erase those accounts again.
- Uploaded images are not in MongoDB. In production they are in S3: turn on
  versioning there. The local `media_data` volume is for development.
- `bash backup/test.sh` proves the whole path on a disposable server.

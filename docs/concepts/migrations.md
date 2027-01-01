# What stops two starting replicas applying the same upgrade?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Storage and performance

Startup coordinates schema changes through a database lease.

```mermaid
flowchart TD
    A["Acquire lease"] --> B["Apply pending versions"]
    B --> C["Record success"]
    B -->|Upgrade fails| D["Stop startup"]
```

## Follow the implementation

The registry reaches version 38. The migration ledger records successful steps for each database.

[migrate_lock.go · L20–22](../../backend/internal/adapter/mongodb/db/migrate_lock.go#L20-L22)

```go
	migrationLockLease = 2 * time.Minute
	migrationLockPoll  = 200 * time.Millisecond
)
```

## Outcome and limits

The lease renews while work runs. A failure between changing data and recording completion can require a safe rerun. Source versions cannot establish the live ledger.

[migrate.go · L1275–1294](../../backend/internal/adapter/mongodb/db/migrate.go#L1275-L1294)

```go
release, err := acquireMigrationLock(ctx, db, migrationLockLease)
if err != nil {
	return fmt.Errorf("migration lock: %w", err)
}
defer release()
coll := db.Collection("schema_migrations")
applied, err := appliedVersions(ctx, coll)
if err != nil {
	return err
}
for _, m := range pendingMigrations(applied, migrations) {
	if err := m.Up(ctx, db); err != nil {
		return fmt.Errorf("migration %d (%s): %w", m.Version, m.Name, err)
	}
	if _, err := coll.InsertOne(ctx, migrationRecord{
		Version:   m.Version,
		Name:      m.Name,
		AppliedAt: time.Now(),
	}); err != nil {
		return err
```

## Check it

Compare the last entry in the registry with pendingMigrations and the insert following Up. Use a disposable database for lock contention tests.

[Read the local tests](../../backend/internal/adapter/mongodb/db/migrate_test.go) for the scope of the assertions.

Related · [Can a shop vote for its own review?](review-votes.md)

---

Previous · [Why does a deployed dashboard contact the wrong server?](api-origin.md)

Next · [Can adding API replicas overload MongoDB?](connection-pool.md)

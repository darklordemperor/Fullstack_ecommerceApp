# Can adding API replicas overload MongoDB?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Storage and performance

A pool reuses connections across requests.

```mermaid
flowchart TD
    A["Process starts"] --> B["Mongo client pool"]
    B --> C["Server selection"]
```

## Follow the implementation

Each client has its own limits, default minimum five and maximum 100. Adding processes increases potential connections to each server.

[config.go · L191–198](../../backend/internal/platform/config/config.go#L191-L198)

```go
MongoMaxPool:           getEnvUint("MONGO_MAX_POOL_SIZE", 100),
MongoMinPool:           getEnvUint("MONGO_MIN_POOL_SIZE", 5),
MongoSlowCommand:       time.Duration(getEnvInt("MONGO_SLOW_COMMAND_MS", 100)) * time.Millisecond,
AppRole:                strings.ToLower(getEnv("APP_ROLE", "all")),
MongoCompressors:       mongoCompressors(getEnvList("MONGO_COMPRESSORS", []string{"snappy"})),
MongoMaxConnIdle:       time.Duration(getEnvInt("MONGO_MAX_CONN_IDLE_SECONDS", 300)) * time.Second,
MongoMaxConnecting:     getEnvUint("MONGO_MAX_CONNECTING", 4),
MongoOperationTimeout:  time.Duration(getEnvInt("MONGO_OPERATION_TIMEOUT_SECONDS", 30)) * time.Second,
```

## Outcome and limits

The five-second server selection limit differs from the 30-second operation timeout and the HTTP deadline. Raising pool limits cannot remove a slow query.

[mongo.go · L78–85](../../backend/internal/adapter/mongodb/db/mongo.go#L78-L85)

```go
	ApplyURI(uri).
	SetRegistry(mongoRegistry()).
	SetBSONOptions(&options.BSONOptions{UseJSONStructTags: true}).
	SetMaxPoolSize(maxPool).
	SetMinPoolSize(minPool).
	SetServerSelectionTimeout(5 * time.Second).
	SetRetryWrites(true)
for _, option := range extra {
```

## Check it

Compare the constructor with the configuration values. Count API and worker processes separately when estimating capacity.

[Read the local tests](../../backend/internal/platform/config/config_test.go) for the scope of the assertions.

Related · [Why can checkout get a busy response?](load-shedding.md)

---

Previous · [What stops two starting replicas applying the same upgrade?](migrations.md)

Next · [Why might a large basket be slower than a product list?](batch-reads.md)

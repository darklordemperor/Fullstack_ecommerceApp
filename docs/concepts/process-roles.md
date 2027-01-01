# Can the site answer requests while background work stops?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Service boundaries

A customer can finish shopping while the displayed sales count falls behind.

```mermaid
flowchart TD
    A["APP_ROLE"] --> B["API or worker or both"]
    B --> C["Selected jobs"]
```

## Follow the implementation

One Go program supports different deployments. The default all role handles requests and jobs together.

[app.go · L87–89](../../backend/internal/app/app.go#L87-L89)

```go
handler, workers := forRole(cfg.AppRole, application)
slog.Info("process role", "role", cfg.AppRole, "workers", len(workers))
runServer(handler, mongoDB, cfg, application.Close, workers...)
```

## Outcome and limits

The api role keeps process-local jobs. The worker role runs both lists but exposes only operational endpoints. Running only api replicas loses background sweeps even when probes pass.

[app.go · L247–255](../../backend/internal/app/app.go#L247-L255)

```go
all := append(append([]func(context.Context){}, application.Workers...), application.BackgroundWorkers...)
switch role {
case "api":
	return application.Handler, application.Workers
case "worker":
	return operationalOnly(application.Handler), all
default:
	return application.Handler, all
}
```

## Check it

[Verification source · role_test.go](../../backend/internal/app/role_test.go)

Compare the role switch with the scale overlay. Look for a worker before diagnosing a growing projection backlog.

Related · [Why is the sold count behind a paid order?](sales-projection.md)

---

Previous · [How does a cart get a database and a payment service?](wiring.md)

Next · [Why does a running server refuse traffic?](readiness.md)

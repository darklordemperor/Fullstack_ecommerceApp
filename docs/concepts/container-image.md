# Does the runtime carry the compiler?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Deployment and recovery

The API image first builds a static Linux executable.

```mermaid
flowchart TD
    A["Go build stage"] --> B["Copy server"]
    B --> C["Unprivileged runtime"]
```

## Follow the implementation

A second Alpine stage runs the compiled program as appuser. Source and build tools belong to the builder.

[Dockerfile · L14–21](../../backend/Dockerfile#L14-L21)

```dockerfile
# Static, stripped binary: CGO off so it needs no libc at runtime; -trimpath
# for reproducible paths; -s -w to drop the debug/symbol tables.
RUN --mount=type=cache,target=/go/pkg/mod \
    --mount=type=cache,target=/root/.cache/go-build \
    CGO_ENABLED=0 GOOS=linux go build -trimpath -ldflags="-s -w" -o /app/server ./cmd/api

# ---- runtime stage ----
FROM alpine:3.25 AS runtime
```

## Outcome and limits

The local upload directory needs persistent storage across replacement. Losing media can break images even if MongoDB still contains references.

[Dockerfile · L31–37](../../backend/Dockerfile#L31-L37)

```dockerfile
WORKDIR /app
# Local media storage (MEDIA_STORAGE=local, development only) writes here;
# mount a volume to keep uploads across container restarts.
VOLUME ["/app/data/media"]
COPY --from=builder /app/server /app/server
USER appuser
EXPOSE 8080
```

## Check it

Compare the binary output and COPY paths. Check the media_data volume in Compose. This inspection does not build or scan an image.

Related · [Which checks run when dependencies stay unchanged?](security-scans.md)

---

Previous · [Why does the host database URL fail in a container?](compose.md)

Next · [Can a proxy retry a busy checkout?](load-balancing.md)

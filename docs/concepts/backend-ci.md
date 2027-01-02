# Does a passing unit suite cover real database behavior?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Verification and delivery

A reviewer needs to distinguish ordinary Go tests from replica-set evidence.

```mermaid
flowchart TD
    A["Race and coverage tests"] --> B["Disposable services"]
    B --> C["Tagged packages"]
```

## Follow the implementation

CI collects coverage with race detection, then starts dedicated integration services.

[backend.yml · L41–46](../../.github/workflows/backend.yml#L41-L46)

```yaml
- name: Test (race + coverage)
  working-directory: backend
  run: go test -race -covermode=atomic -coverprofile=coverage.out ./...
- name: Start integration MongoDB
  working-directory: backend
  run: docker compose -f testdata/docker-compose.integration.yml up -d --wait
```

## Outcome and limits

The tagged command names specific packages. Tests elsewhere behind the integration tag may require additional commands. A local go test ./... result cannot replace this stage.

[backend.yml · L47–54](../../.github/workflows/backend.yml#L47-L54)

```yaml
- name: Test production router with MongoDB
  working-directory: backend
  env:
    MONGO_TEST_URI: mongodb://localhost:27019/?replicaSet=rs0&directConnection=true
    MEDIA_TEST_S3_ENDPOINT: localhost:19095
    RATE_LIMIT_TEST_REDIS_URL: redis://localhost:16380/0
  run: go test -tags=integration -count=1 ./internal/app ./internal/adapter/mongodb/... ./internal/adapter/redisratelimit
- name: Stop integration MongoDB
```

## Check it

[Verification source · test-integration.ps1](../../backend/scripts/test-integration.ps1)

Compare the package list with backend/scripts/test-integration.ps1. Check the fixture ports before using the disposable runner.

Related · [Can stock disappear without an order?](transactions.md)

---

Previous · [What must a checkout client send?](api-contract.md)

Next · [Does a green widget test demonstrate native checkout?](flutter-ci.md)

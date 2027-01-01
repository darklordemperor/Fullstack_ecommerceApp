# Why does the host database URL fail in a container?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Deployment and recovery

A developer running the API on the host connects through port 27018.

```mermaid
flowchart TD
    A["Host port or service DNS"] --> B["Mongo replica set"]
    B --> C["API transactions"]
```

## Follow the implementation

Inside Compose the database is mongo on port 27017. The rs0 replica set enables multi-document transactions.

[docker-compose.yml · L10–18](../../docker-compose.yml#L10-L18)

```yaml
mongo:
  logging: *logging
  image: mongo:7.0.50
  container_name: ecommerce_mongo
  ports:
    - "27018:27017"
  volumes:
    - mongo_data:/data/db
  command: ["mongod", "--replSet", "rs0", "--bind_ip_all"]
```

## Outcome and limits

Compose loads backend/.env for the API. Explicit environment entries override values from that file. In particular the trace endpoint expression can set an empty value. A host process must receive its environment separately.

[docker-compose.yml · L39–47](../../docker-compose.yml#L39-L47)

```yaml
build: ./backend
container_name: ecommerce_backend
ports:
  - "8080:8080"
env_file: ./backend/.env
environment:
  # Leave empty for ordinary local runs. Set this to
  # http://jaeger:4318/v1/traces when starting the monitoring profile.
  OTEL_EXPORTER_OTLP_TRACES_ENDPOINT: ${OTEL_EXPORTER_OTLP_TRACES_ENDPOINT:-}
```

## Check it

Run `docker compose config --quiet` at the root with the local env file present. This checks the model without displaying resolved secrets or connecting to MongoDB.

Related · [Why is a trace ID missing in Jaeger?](trace-sampling.md)

---

Previous · [Why might Stripe receive no request during an outage?](circuit-breaker.md)

Next · [Does the runtime carry the compiler?](container-image.md)

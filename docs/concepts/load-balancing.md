# Can a proxy retry a busy checkout?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Deployment and recovery

The scale overlay defaults to two API replicas behind nginx and separates background work.

```mermaid
flowchart TD
    A["nginx"] --> B["API replica"]
    B --> C["Response or limited failover"]
```

## Follow the implementation

Redis coordinates chat and limits. The proxy allows up to two upstream tries under specified failures.

[docker-compose.scale.yml · L24–30](../../docker-compose.scale.yml#L24-L30)

```yaml
ports: !reset []
environment:
  APP_ROLE: api
  RATE_LIMIT_REDIS_URL: redis://redis:6379/0
  CHAT_EVENTS_REDIS_URL: redis://redis:6379/0
deploy:
  replicas: ${API_REPLICAS:-2}
```

## Outcome and limits

An application 503 is deliberately excluded. Do not assume a sent purchase POST can be transparently replayed. The sales report gets a separate 35-second read timeout.

[nginx.conf · L53–63](../../loadbalancer/nginx.conf#L53-L63)

```nginx
# but only for requests that are safe to repeat.
# Not http_503: the API answers that itself when it is busy or Stripe is
# down. nginx would count it as a failed replica and soon refuse all.
proxy_next_upstream error timeout http_502;
proxy_next_upstream_tries 2;
# How long a customer waits on a replica that is gone or hangs. The
# read limit must stay above REQUEST_TIMEOUT_SECONDS (15): the API
# answers by then unless it hangs, and a shorter limit would cut off
# requests that are only slow.
proxy_connect_timeout 3s;
proxy_read_timeout 20s;
```

## Check it

[Verification source · test.sh](../../loadbalancer/test.sh)

Compare the ordinary 20-second read timeout with the sales location. Check the overlay with `docker compose -f docker-compose.yml -f docker-compose.scale.yml config --quiet` at the root.

Related · [Why does a sixth chat window stop updating?](stream-limits.md)

---

Previous · [Does the runtime carry the compiler?](container-image.md)

Next · [How do we distinguish an archive from a usable backup?](backups.md)

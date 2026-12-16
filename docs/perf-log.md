# Backend performance log

Before-and-after measurements for the backend and database optimization
tasks (2026-12-16 plan: baseline, server limits, load shedding, query
metrics, email queue, outbound resilience, query tuning, caching, MongoDB
client tuning, Docker, re-measure). Each task's entry in
[task-log.md](task-log.md) says what changed; this file holds the numbers.

## How a run is made

`backend/scripts/perf-run.ps1 -Label <name> [-Baseline <name>]` starts the
disposable load stack (`testdata/docker-compose.load.yml`, mock payments,
limits lifted), seeds 50,000 products and later 200,000 orders by cloning
documents the API created (`backend/loadtest/seed-volume.js`; disposable
database only), then runs three k6 scenarios for one minute each:

- **checkout**: `loadtest/checkout.js` as before (40 browse requests per
  second, 15 checkout users, a 40-customer race for limited stock);
- **stress**: the same at 200 browse requests per second;
- **reads**: `loadtest/reads.js` at 30 requests per second: catalog first
  and deep pages, category, search, product detail, customer orders, seller
  products, admin products/orders (first and deep pages) and the sales
  report.

During the reads MongoDB's profiler records queries over 50 ms; container
CPU and memory are sampled every 5 seconds. `loadtest/summarize.mjs`
writes the section below, with percentage changes against the named
baseline. Raw k6 exports and the compact `<label>-run.json` live in
`backend/loadtest/results/perf/`.

Numbers come from one Windows workstation running Docker Desktop: compare
runs with each other, not with production.

## Runs

### baseline

Recorded 2026-12-16T09:50:38.412Z.

**checkout**: 14851 requests, 244.7/s, 0.00% failed, 52.7 MB received; overall median 38.6 ms, p95 253 ms, p99 1454 ms.

| Request | median ms | p95 ms | p99 ms | max ms |
|---|---|---|---|---|
| buy-now | 861 | 1509 | 1610 | 1667 |
| cart-add | 7.3 | 24.9 | 51.1 | 247 |
| catalog | 70.9 | 116 | 333 | 582 |
| checkout | 27.2 | 113 | 270 | 955 |
| confirm-payment | 64.0 | 1608 | 3761 | 12542 |
| login | 447 | 581 | 635 | 647 |
| product | 2.2 | 10.5 | 70.7 | 240 |
| register | 487 | 729 | 755 | 756 |
| search | 69.6 | 113 | 250 | 544 |

**stress**: 14571 requests, 231.8/s, 0.54% failed, 94.7 MB received; overall median 1718 ms, p95 2346 ms, p99 2856 ms.

| Request | median ms | p95 ms | p99 ms | max ms |
|---|---|---|---|---|
| buy-now | 15003 | 15498 | 15508 | 15515 |
| cart-add | 2125 | 2452 | 2568 | 2728 |
| catalog | 1984 | 2489 | 2798 | 3103 |
| checkout | 8892 | 15403 | 15558 | 15567 |
| confirm-payment | 1701 | 15540 | 15630 | 15662 |
| login | 1323 | 1425 | 1445 | 1453 |
| product | 1288 | 1649 | 1880 | 2113 |
| register | 1417 | 1479 | 1480 | 1480 |
| search | 1807 | 2225 | 2567 | 3092 |

**reads**: 1805 requests, 28.3/s, 0.00% failed, 27.7 MB received; overall median 41.7 ms, p95 128 ms, p99 4796 ms.

| Request | median ms | p95 ms | p99 ms | max ms |
|---|---|---|---|---|
| admin-orders-deep | 121 | 159 | 179 | 196 |
| admin-orders-p1 | 92.7 | 129 | 151 | 175 |
| admin-products-deep | 100 | 132 | 140 | 144 |
| admin-products-p1 | 56.1 | 81.9 | 94.4 | 98.1 |
| admin-sales | 4471 | 5538 | 5668 | 5684 |
| catalog-category | 25.3 | 35.0 | 45.4 | 68.3 |
| catalog-deep | 87.0 | 152 | 175 | 176 |
| catalog-p1 | 54.4 | 79.4 | 102 | 123 |
| my-orders | 2.5 | 3.7 | 6.3 | 7.1 |
| product | 2.3 | 3.4 | 6.5 | 11.6 |
| search | 49.1 | 68.4 | 82.2 | 90.6 |
| search-newest | 24.0 | 30.5 | 36.4 | 37.1 |
| seller-products | 19.9 | 37.2 | 46.6 | 46.7 |

**Slow queries** (MongoDB profiler, over 50 ms during the read run): 491.

| Collection | operation | count | max ms | plan |
|---|---|---|---|---|
| orders | command | 228 | 2706 | IXSCAN { payment_status: 1, created_at: -1, _id: -1 } |
| orders | command | 123 | 157 | COLLSCAN |
| products | query | 118 | 126 | COLLSCAN |
| products | command | 16 | 72 | IXSCAN { _fts: "text", _ftsx: 1 } |
| products | command | 5 | 61 | COLLSCAN |
| products | query | 1 | 54 | IXSCAN { category: 1, created_at: -1 } |

**Containers** (peak sampled during the runs):

| Container | CPU % | memory |
|---|---|---|
| mongo-load | 1144.59% | 1020MiB |
| backend-load | 308.19% | 17.32MiB |

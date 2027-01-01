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

### task-1-server-limits

Recorded 2026-12-16T10:10:32.741Z.

**checkout**: 13779 requests, 225.6/s, 0.00% failed, 13.7 MB received (-74%); overall median 44.1 ms, p95 277 ms (+10%), p99 1745 ms.

| Request | median ms | p95 ms | p99 ms | max ms |
|---|---|---|---|---|
| buy-now | 516 | 870 (-42%) | 926 (-42%) | 927 |
| cart-add | 7.5 | 29.8 (+20%) | 55.2 (+8%) | 223 |
| catalog | 74.1 | 275 (+137%) | 370 (+11%) | 506 |
| checkout | 27.4 | 141 (+25%) | 265 (-2%) | 1222 |
| confirm-payment | 66.2 | 2112 (+31%) | 4864 (+29%) | 9761 |
| login | 223 | 400 (-31%) | 453 (-29%) | 486 |
| product | 2.6 | 18.4 (+75%) | 38.3 (-46%) | 243 |
| register | 243 | 525 (-28%) | 587 (-22%) | 590 |
| search | 71.8 | 204 (+80%) | 287 (+15%) | 418 |

**stress**: 10994 requests, 173.9/s, 0.71% failed, 15.3 MB received (-84%); overall median 2292 ms, p95 3407 ms (+45%), p99 4097 ms.

| Request | median ms | p95 ms | p99 ms | max ms |
|---|---|---|---|---|
| buy-now | 15480 | 15555 (+0%) | 15608 (+1%) | 15616 |
| cart-add | 2616 | 3472 (+42%) | 3540 (+38%) | 3552 |
| catalog | 2665 | 3552 (+43%) | 3838 (+37%) | 4418 |
| checkout | 11501 | 15844 (+3%) | 15927 (+2%) | 15983 |
| confirm-payment | 1041 | 15570 (+0%) | 15666 (+0%) | 15707 |
| login | 1748 | 2076 (+46%) | 2132 (+48%) | 2152 |
| product | 1650 | 2344 (+42%) | 2510 (+34%) | 2791 |
| register | 1550 | 1675 (+13%) | 1698 (+15%) | 1706 |
| search | 2516 | 3289 (+48%) | 3648 (+42%) | 4767 |

**reads**: 1805 requests, 26.9/s, 0.00% failed, 3.5 MB received (-87%); overall median 87.8 ms, p95 380 ms (+197%), p99 10772 ms.

| Request | median ms | p95 ms | p99 ms | max ms |
|---|---|---|---|---|
| admin-orders-deep | 262 | 480 (+202%) | 629 (+252%) | 805 |
| admin-orders-p1 | 189 | 414 (+220%) | 474 (+213%) | 518 |
| admin-products-deep | 212 | 412 (+213%) | 443 (+216%) | 454 |
| admin-products-p1 | 132 | 255 (+211%) | 294 (+211%) | 333 |
| admin-sales | 9812 | 12471 (+125%) | 13445 (+137%) | 13679 |
| catalog-category | 64.2 | 145 (+315%) | 202 (+345%) | 208 |
| catalog-deep | 187 | 368 (+143%) | 478 (+173%) | 527 |
| catalog-p1 | 129 | 253 (+218%) | 338 (+232%) | 462 |
| my-orders | 5.2 | 20.1 (+435%) | 35.3 (+460%) | 46.9 |
| product | 5.0 | 19.1 (+468%) | 30.7 (+375%) | 36.6 |
| search | 117 | 238 (+247%) | 315 (+283%) | 410 |
| search-newest | 64.6 | 125 (+310%) | 139 (+281%) | 153 |
| seller-products | 55.0 | 105 (+182%) | 123 (+164%) | 130 |

**Slow queries** (MongoDB profiler, over 50 ms during the read run): 702 (+43%).

| Collection | operation | count | max ms | plan |
|---|---|---|---|---|
| products | query | 183 | 454 | COLLSCAN |
| products | command | 150 | 193 | COLLSCAN |
| orders | command | 130 | 8140 | IXSCAN { payment_status: 1, created_at: -1, _id: -1 } |
| products | command | 106 | 318 | IXSCAN { _fts: "text", _ftsx: 1 } |
| orders | command | 51 | 639 | COLLSCAN |
| products | query | 45 | 172 | IXSCAN { category: 1, created_at: -1 } |
| products | command | 16 | 92 | COUNT_SCAN { seller_id: 1 } |
| orders | query | 14 | 110 | IXSCAN { created_at: -1, _id: -1 } |
| products | query | 7 | 91 | IXSCAN { _fts: "text", _ftsx: 1 } |

**Containers** (peak sampled during the runs):

| Container | CPU % | memory |
|---|---|---|
| mongo-load | 1092.71% | 1.878GiB |
| backend-load | 123.43% | 25.85MiB |

### task-2-load-shedding

Recorded 2026-12-16T10:16:10.222Z.

**checkout**: 10360 requests, 169.7/s, 0.00% failed, 11.7 MB received (-14%); overall median 89.6 ms, p95 454 ms (+64%), p99 2270 ms.

| Request | median ms | p95 ms | p99 ms | max ms |
|---|---|---|---|---|
| buy-now | 1203 | 1679 (+93%) | 1696 (+83%) | 1699 |
| cart-add | 17.6 | 66.8 (+124%) | 116 (+111%) | 228 |
| catalog | 125 | 397 (+44%) | 564 (+52%) | 818 |
| checkout | 68.7 | 353 (+151%) | 569 (+115%) | 961 |
| confirm-payment | 185 | 3794 (+80%) | 7339 (+51%) | 13855 |
| login | 531 | 803 (+101%) | 858 (+89%) | 907 |
| product | 6.3 | 36.5 (+98%) | 78.9 (+106%) | 216 |
| register | 384 | 684 (+30%) | 829 (+41%) | 901 |
| search | 123 | 327 (+60%) | 452 (+57%) | 686 |

**stress**: 35934 requests, 569.1/s, 77.53% failed, 22.4 MB received (+46%); overall median 204 ms, p95 2200 ms (-35%), p99 2833 ms.

| Request | median ms | p95 ms | p99 ms | max ms |
|---|---|---|---|---|
| buy-now | 0.0 | 0.0 (-100%) | 0.0 (-100%) | 0.0 |
| cart-add | 203 | 1765 (-49%) | 2151 (-39%) | 2448 |
| catalog | 205 | 2561 (-28%) | 3010 (-22%) | 3966 |
| checkout | 204 | 15453 (-2%) | 15586 (-2%) | 15825 |
| confirm-payment | 202 | 15436 (-1%) | 15592 (-0%) | 15624 |
| login | 330 | 479 (-77%) | 494 (-77%) | 497 |
| product | 203 | 1097 (-53%) | 1356 (-46%) | 1745 |
| register | 204 | 618 (-63%) | 1014 (-40%) | 1024 |
| search | 203 | 2073 (-37%) | 2651 (-27%) | 4097 |

**reads**: 1805 requests, 28.2/s, 0.00% failed, 3.5 MB received (-1%); overall median 54.7 ms, p95 209 ms (-45%), p99 5682 ms.

| Request | median ms | p95 ms | p99 ms | max ms |
|---|---|---|---|---|
| admin-orders-deep | 156 | 283 (-41%) | 313 (-50%) | 332 |
| admin-orders-p1 | 122 | 274 (-34%) | 341 (-28%) | 358 |
| admin-products-deep | 128 | 232 (-44%) | 271 (-39%) | 280 |
| admin-products-p1 | 73.7 | 152 (-40%) | 211 (-28%) | 226 |
| admin-sales | 5445 | 8691 (-30%) | 9007 (-33%) | 9074 |
| catalog-category | 33.3 | 80.8 (-44%) | 129 (-36%) | 137 |
| catalog-deep | 121 | 224 (-39%) | 314 (-34%) | 345 |
| catalog-p1 | 70.4 | 146 (-42%) | 176 (-48%) | 204 |
| my-orders | 3.0 | 8.3 (-59%) | 11.9 (-66%) | 14.6 |
| product | 2.7 | 9.7 (-49%) | 15.4 (-50%) | 39.8 |
| search | 63.2 | 140 (-41%) | 203 (-36%) | 258 |
| search-newest | 29.9 | 65.2 (-48%) | 83.6 (-40%) | 97.4 |
| seller-products | 27.6 | 53.6 (-49%) | 58.8 (-52%) | 60.6 |

**Slow queries** (MongoDB profiler, over 50 ms during the read run): 688 (-2%).

| Collection | operation | count | max ms | plan |
|---|---|---|---|---|
| orders | command | 220 | 5055 | IXSCAN { payment_status: 1, created_at: -1, _id: -1 } |
| products | query | 201 | 268 | COLLSCAN |
| orders | command | 107 | 342 | COLLSCAN |
| products | command | 83 | 187 | IXSCAN { _fts: "text", _ftsx: 1 } |
| products | command | 55 | 110 | COLLSCAN |
| products | query | 15 | 108 | IXSCAN { category: 1, created_at: -1 } |
| orders | query | 6 | 76 | IXSCAN { created_at: -1, _id: -1 } |
| products | command | 1 | 50 | COUNT_SCAN { seller_id: 1 } |

**Containers** (peak sampled during the runs):

| Container | CPU % | memory |
|---|---|---|
| mongo-load | 1030.84% | 1.527GiB |
| backend-load | 281.82% | 27.29MiB |

### task-3-query-metrics

Recorded 2026-12-16T10:25:08.677Z.

**checkout**: 15284 requests, 250.9/s, 0.00% failed, 14.5 MB received (+23%); overall median 31.1 ms, p95 241 ms (-47%), p99 1369 ms.

| Request | median ms | p95 ms | p99 ms | max ms |
|---|---|---|---|---|
| buy-now | 515 | 804 (-52%) | 844 (-50%) | 869 |
| cart-add | 6.7 | 17.4 (-74%) | 45.0 (-61%) | 153 |
| catalog | 66.8 | 178 (-55%) | 387 (-31%) | 550 |
| checkout | 24.0 | 99.0 (-72%) | 201 (-65%) | 1520 |
| confirm-payment | 56.1 | 1552 (-59%) | 4040 (-45%) | 10744 |
| login | 306 | 448 (-44%) | 462 (-46%) | 465 |
| product | 2.2 | 12.5 (-66%) | 36.3 (-54%) | 284 |
| register | 253 | 419 (-39%) | 464 (-44%) | 509 |
| search | 66.8 | 142 (-57%) | 267 (-41%) | 413 |

**stress**: 35921 requests, 576.6/s, 69.59% failed, 25.4 MB received (+13%); overall median 203 ms, p95 1719 ms (-22%), p99 2049 ms.

| Request | median ms | p95 ms | p99 ms | max ms |
|---|---|---|---|---|
| buy-now | 0.0 | 0.0 | 0.0 | 0.0 |
| cart-add | 202 | 1298 (-26%) | 1434 (-33%) | 1523 |
| catalog | 204 | 1901 (-26%) | 2135 (-29%) | 2641 |
| checkout | 202 | 15207 (-2%) | 15566 (-0%) | 15639 |
| confirm-payment | 505 | 15504 (+0%) | 15553 (-0%) | 15571 |
| login | 143 | 170 (-65%) | 175 (-65%) | 176 |
| product | 202 | 847 (-23%) | 955 (-30%) | 1165 |
| register | 205 | 206 (-67%) | 258 (-75%) | 258 |
| search | 202 | 1564 (-25%) | 1960 (-26%) | 2770 |

**reads**: 1803 requests, 27.7/s, 1.66% failed, 3.5 MB received (+2%); overall median 101 ms, p95 651 ms (+211%), p99 15001 ms.

| Request | median ms | p95 ms | p99 ms | max ms |
|---|---|---|---|---|
| admin-orders-deep | 358 | 699 (+147%) | 1148 (+267%) | 1402 |
| admin-orders-p1 | 240 | 839 (+207%) | 1211 (+255%) | 1544 |
| admin-products-deep | 271 | 681 (+193%) | 882 (+225%) | 931 |
| admin-products-p1 | 150 | 380 (+150%) | 490 (+133%) | 640 |
| admin-sales | 14997 | 15008 (+73%) | 15014 (+67%) | 15018 |
| catalog-category | 77.4 | 210 (+161%) | 273 (+111%) | 687 |
| catalog-deep | 376 | 635 (+183%) | 888 (+182%) | 1074 |
| catalog-p1 | 161 | 422 (+190%) | 703 (+299%) | 907 |
| my-orders | 7.3 | 47.9 (+481%) | 103 (+768%) | 131 |
| product | 6.1 | 37.7 (+287%) | 73.5 (+376%) | 115 |
| search | 155 | 396 (+183%) | 589 (+190%) | 1066 |
| search-newest | 75.3 | 165 (+154%) | 226 (+170%) | 270 |
| seller-products | 93.1 | 244 (+355%) | 464 (+690%) | 518 |

**Slow queries** (MongoDB profiler, over 50 ms during the read run): 706 (+3%).

| Collection | operation | count | max ms | plan |
|---|---|---|---|---|
| products | query | 185 | 900 | COLLSCAN |
| products | command | 151 | 335 | COLLSCAN |
| products | command | 122 | 602 | IXSCAN { _fts: "text", _ftsx: 1 } |
| orders | command | 121 | 8632 | IXSCAN { payment_status: 1, created_at: -1, _id: -1 } |
| orders | command | 47 | 706 | COLLSCAN |
| products | query | 42 | 184 | IXSCAN { category: 1, created_at: -1 } |
| products | command | 18 | 345 | COUNT_SCAN { seller_id: 1 } |
| orders | query | 16 | 162 | IXSCAN { created_at: -1, _id: -1 } |
| products | query | 2 | 62 | IXSCAN { _fts: "text", _ftsx: 1 } |
| flash_sales | query | 1 | 52 | IXSCAN { product_id: 1, starts_at: 1, ends_at: 1 } |
| products | command | 1 | 63 | COUNT_SCAN { category: 1, created_at: -1 } |

**MongoDB commands** (the API's own timing over all three runs, most total time first):

| Command | collection | count | mean ms | total s |
|---|---|---|---|---|
| aggregate | products | 19287 | 197.5 | 3809.5 |
| find | products | 21761 | 112.8 | 2453.9 |
| aggregate | orders | 608 | 1313.9 | 798.9 |
| find | flash_sales | 27394 | 10.2 | 279.5 |
| find | users | 20552 | 4.8 | 98.1 |
| abortTransaction | — | 13380 | 7.1 | 95.2 |
| commitTransaction | — | 8084 | 5.4 | 43.7 |
| update | products | 18747 | 1.3 | 23.9 |
| update | carts | 5449 | 3.9 | 21.3 |
| update | orders | 16052 | 1.1 | 17.8 |

**Containers** (peak sampled during the runs):

| Container | CPU % | memory |
|---|---|---|
| mongo-load | 1354.01% | 1.549GiB |
| backend-load | 294.18% | 22.27MiB |

### task-4-email-queue

Not a load-test change: the load stack uses the `log` email provider, which
never waits. Measured instead on the E2E fixture with real SMTP to Mailpit
(local, about 2-3 ms per message): the fixture's API (queue on) against a
second container of the same image with `EMAIL_QUEUE_SIZE=0`, 20 password
resets for fresh accounts and 20 for unknown emails each, run twice.

| Password reset | inline email (before) | queued email (after) |
|---|---|---|
| existing account, median | 10.1 / 9.5 ms | 7.6 / 7.3 ms |
| existing account, p90 | 19.4 / 12.6 ms | 13.1 / 11.9 ms |
| unknown email, median | 3.9 / 4.0 ms | 4.0 / 3.9 ms |
| gap existing − unknown, median | about 6 ms | about 3.5 ms |

With a real provider over TLS (100 ms or more per message) the saving and
the gap the queue removes grow by that much; the unit test shows Send
returning in under 20 ms against a 300 ms mail server. The remaining
3.5 ms gap is the database work of storing the new code.

### task-5-outbound-resilience

Not a load-test change (the load stack uses mock payments and no push).
Worst case for one request while Stripe does not answer, from the
configured limits:

| | before | after |
|---|---|---|
| one Stripe attempt | SDK default 80 s | 5 s |
| attempts per call | 3 (two retries) | 2 (one retry) |
| a checkout while Stripe hangs | held to the 15 s request deadline (Stripe call and MongoDB transaction still open) | about 10 s, then fails |
| after 5 such failures, for 30 s | every checkout waits again | 503 `payment_provider_unavailable` at once, Stripe not called |
| FCM push call | no timeout | 10 s; after 5 failures not called for 30 s |

Unit tests drive both breakers with failing fakes and count that no call
reaches the provider while open.

### task-6-query-tuning

Recorded 2026-12-16T11:13:26.593Z.

**checkout**: 16870 requests, 276.6/s, 0.00% failed, 15.2 MB received (+5%); overall median 12.6 ms, p95 165 ms (-31%), p99 1263 ms.

| Request | median ms | p95 ms | p99 ms | max ms |
|---|---|---|---|---|
| buy-now | 497 | 800 (-0%) | 857 (+2%) | 868 |
| cart-add | 5.8 | 11.2 (-36%) | 19.6 (-57%) | 292 |
| catalog | 2.8 | 6.0 (-97%) | 46.7 (-88%) | 191 |
| checkout | 18.4 | 70.1 (-29%) | 162 (-19%) | 1094 |
| confirm-payment | 40.9 | 1347 (-13%) | 3656 (-10%) | 7615 |
| login | 282 | 405 (-10%) | 448 (-3%) | 485 |
| product | 1.9 | 4.0 (-68%) | 15.9 (-56%) | 118 |
| register | 246 | 421 (+0%) | 502 (+8%) | 509 |
| search | 61.2 | 80.3 (-44%) | 155 (-42%) | 302 |

**stress**: 35554 requests, 570.9/s, 37.67% failed, 36.3 MB received (+43%); overall median 444 ms, p95 1322 ms (-23%), p99 1680 ms.

| Request | median ms | p95 ms | p99 ms | max ms |
|---|---|---|---|---|
| buy-now | 2179 | 2621 | 2660 | 2670 |
| cart-add | 209 | 994 (-23%) | 1156 (-19%) | 1235 |
| catalog | 446 | 661 (-65%) | 771 (-64%) | 1073 |
| checkout | 404 | 10644 (-30%) | 15409 (-1%) | 15469 |
| confirm-payment | 5976 | 15415 (-1%) | 15566 (+0%) | 15677 |
| login | 192 | 513 (+202%) | 515 (+195%) | 516 |
| product | 404 | 641 (-24%) | 754 (-21%) | 1017 |
| register | 212 | 316 (+53%) | 572 (+122%) | 586 |
| search | 802 | 1548 (-1%) | 1790 (-9%) | 2288 |

**reads**: 1804 requests, 29.6/s, 0.00% failed, 3.4 MB received (-3%); overall median 5.5 ms, p95 75.7 ms (-88%), p99 2021 ms.

| Request | median ms | p95 ms | p99 ms | max ms |
|---|---|---|---|---|
| admin-orders-deep | 32.4 | 47.0 (-93%) | 78.3 (-93%) | 103 |
| admin-orders-p1 | 5.4 | 8.1 (-99%) | 9.4 (-99%) | 9.8 |
| admin-products-deep | 8.4 | 11.8 (-98%) | 14.1 (-98%) | 15.0 |
| admin-products-p1 | 4.8 | 6.9 (-98%) | 8.6 (-98%) | 9.0 |
| admin-sales | 1681 | 2693 (-82%) | 2934 (-80%) | 2954 |
| catalog-category | 6.7 | 9.4 (-96%) | 11.4 (-96%) | 16.8 |
| catalog-deep | 6.7 | 9.1 (-99%) | 9.7 (-99%) | 10.2 |
| catalog-p1 | 3.1 | 4.3 (-99%) | 7.2 (-99%) | 9.9 |
| my-orders | 2.9 | 4.3 (-91%) | 5.9 (-94%) | 6.1 |
| product | 2.6 | 3.5 (-91%) | 5.3 (-93%) | 12.4 |
| search | 49.9 | 81.1 (-80%) | 105 (-82%) | 117 |
| search-newest | 25.3 | 45.5 (-72%) | 71.7 (-68%) | 84.7 |
| seller-products | 21.6 | 30.1 (-88%) | 41.7 (-91%) | 56.6 |

**Slow queries** (MongoDB profiler, over 50 ms during the read run): 311 (-56%).

| Collection | operation | count | max ms | plan |
|---|---|---|---|---|
| orders | command | 284 | 2428 | IXSCAN { payment_status: 1, paid_at: 1, created_at: 1 }, IXSCAN { payment_status: 1, paid_at: 1, created_at: 1 } |
| products | command | 26 | 95 | IXSCAN { _fts: "text", _ftsx: 1 } |
| orders | query | 1 | 89 | IXSCAN { created_at: -1, _id: -1 } |

**MongoDB commands** (the API's own timing over all three runs, most total time first):

| Command | collection | count | mean ms | total s |
|---|---|---|---|---|
| aggregate | products | 19607 | 244.4 | 4791.3 |
| find | flash_sales | 39901 | 14.0 | 558.3 |
| find | products | 30401 | 12.6 | 382.3 |
| count | products | 10974 | 18.2 | 199.4 |
| find | users | 26642 | 6.9 | 183.6 |
| aggregate | orders | 527 | 248.9 | 131.2 |
| abortTransaction | — | 14789 | 6.5 | 95.6 |
| commitTransaction | — | 9706 | 4.3 | 41.9 |
| update | products | 21230 | 1.4 | 29.6 |
| update | orders | 18340 | 1.1 | 19.8 |

**Containers** (peak sampled during the runs):

| Container | CPU % | memory |
|---|---|---|
| mongo-load | 1066.88% | 905.8MiB |
| backend-load | 170.17% | 21.99MiB |

### task-7-caching

Recorded 2026-12-16T11:24:02.960Z.

**checkout**: 18357 requests, 301.3/s, 0.00% failed, 16.4 MB received (+8%); overall median 5.4 ms, p95 137 ms (-17%), p99 1221 ms.

| Request | median ms | p95 ms | p99 ms | max ms |
|---|---|---|---|---|
| buy-now | 268 | 417 (-48%) | 453 (-47%) | 475 |
| cart-add | 5.2 | 8.1 (-28%) | 19.0 (-3%) | 305 |
| catalog | 0.8 | 2.0 (-67%) | 12.6 (-73%) | 96.2 |
| checkout | 15.0 | 55.8 (-20%) | 120 (-26%) | 599 |
| confirm-payment | 29.0 | 1222 (-9%) | 3309 (-10%) | 8530 |
| login | 218 | 284 (-30%) | 301 (-33%) | 311 |
| product | 0.4 | 0.9 (-78%) | 2.1 (-87%) | 55.6 |
| register | 292 | 376 (-11%) | 433 (-14%) | 435 |
| search | 0.7 | 2.1 (-97%) | 50.9 (-67%) | 200 |

**stress**: 46090 requests, 745.1/s, 0.00% failed, 57.7 MB received (+59%); overall median 0.6 ms, p95 42.5 ms (-97%), p99 363 ms.

| Request | median ms | p95 ms | p99 ms | max ms |
|---|---|---|---|---|
| buy-now | 428 | 685 (-74%) | 823 (-69%) | 850 |
| cart-add | 5.3 | 8.4 (-99%) | 14.0 (-99%) | 75.7 |
| catalog | 0.7 | 1.4 (-100%) | 6.5 (-99%) | 442 |
| checkout | 16.1 | 64.0 (-99%) | 128 (-99%) | 649 |
| confirm-payment | 41.0 | 1313 (-91%) | 3312 (-79%) | 10851 |
| login | 228 | 352 (-31%) | 442 (-14%) | 527 |
| product | 0.4 | 0.8 (-100%) | 5.0 (-99%) | 353 |
| register | 301 | 580 (+83%) | 626 (+9%) | 654 |
| search | 0.6 | 1.5 (-100%) | 40.8 (-98%) | 508 |

**reads**: 1805 requests, 30.0/s, 0.00% failed, 3.5 MB received (+1%); overall median 0.9 ms, p95 31.7 ms (-58%), p99 1884 ms.

| Request | median ms | p95 ms | p99 ms | max ms |
|---|---|---|---|---|
| admin-orders-deep | 29.1 | 39.1 (-17%) | 47.3 (-40%) | 54.5 |
| admin-orders-p1 | 5.1 | 7.7 (-5%) | 9.7 (+3%) | 11.0 |
| admin-products-deep | 7.8 | 10.0 (-15%) | 10.3 (-27%) | 10.5 |
| admin-products-p1 | 4.5 | 6.2 (-10%) | 9.6 (+12%) | 13.3 |
| admin-sales | 1743 | 2047 (-24%) | 2097 (-29%) | 2124 |
| catalog-category | 0.8 | 5.3 (-43%) | 7.4 (-36%) | 7.9 |
| catalog-deep | 0.8 | 6.7 (-26%) | 8.9 (-9%) | 10.2 |
| catalog-p1 | 0.8 | 1.5 (-65%) | 2.9 (-59%) | 4.8 |
| my-orders | 2.7 | 3.5 (-17%) | 4.3 (-28%) | 4.4 |
| product | 0.7 | 2.4 (-33%) | 3.1 (-41%) | 3.8 |
| search | 0.8 | 5.1 (-94%) | 57.7 (-45%) | 69.7 |
| search-newest | 0.8 | 21.7 (-52%) | 31.0 (-57%) | 34.0 |
| seller-products | 19.9 | 25.4 (-16%) | 27.2 (-35%) | 28.0 |

**Slow queries** (MongoDB profiler, over 50 ms during the read run): 217 (-30%).

| Collection | operation | count | max ms | plan |
|---|---|---|---|---|
| orders | command | 216 | 1671 | IXSCAN { payment_status: 1, paid_at: 1, created_at: 1 }, IXSCAN { payment_status: 1, paid_at: 1, created_at: 1 } |
| products | command | 1 | 54 | IXSCAN { _fts: "text", _ftsx: 1 } |

**MongoDB commands** (the API's own timing over all three runs, most total time first):

| Command | collection | count | mean ms | total s |
|---|---|---|---|---|
| abortTransaction | — | 28990 | 3.6 | 103.3 |
| aggregate | orders | 507 | 190.7 | 96.7 |
| commitTransaction | — | 21074 | 3.5 | 73.0 |
| find | checkout_requests | 21130 | 1.3 | 28.3 |
| update | carts | 13946 | 1.9 | 26.7 |
| update | products | 43038 | 0.6 | 26.5 |
| update | orders | 38062 | 0.7 | 25.7 |
| update | inventory_movements | 38059 | 0.5 | 20.8 |
| find | stock_reservations | 31036 | 0.6 | 19.5 |
| update | checkout_requests | 38059 | 0.5 | 18.6 |

**Containers** (peak sampled during the runs):

| Container | CPU % | memory |
|---|---|---|
| mongo-load | 333.84% | 1.025GiB |
| backend-load | 159.36% | 36.05MiB |

### task-8-mongo-client

Recorded 2026-12-16T16:18:58.926Z.

**checkout**: 16464 requests, 270.2/s, 0.00% failed, 15.5 MB received (-6%); overall median 5.4 ms, p95 129 ms (-6%), p99 1406 ms.

| Request | median ms | p95 ms | p99 ms | max ms |
|---|---|---|---|---|
| buy-now | 248 | 500 (+20%) | 516 (+14%) | 525 |
| cart-add | 5.7 | 8.6 (+7%) | 12.5 (-34%) | 179 |
| catalog | 0.7 | 1.2 (-39%) | 6.2 (-51%) | 58.2 |
| checkout | 17.6 | 60.9 (+9%) | 130 (+8%) | 2276 |
| confirm-payment | 28.4 | 1615 (+32%) | 4283 (+29%) | 8244 |
| login | 186 | 231 (-19%) | 286 (-5%) | 292 |
| product | 0.4 | 0.8 (-2%) | 2.5 (+19%) | 102 |
| register | 226 | 342 (-9%) | 384 (-11%) | 416 |
| search | 0.6 | 1.3 (-38%) | 33.5 (-34%) | 110 |

**stress**: 44196 requests, 717.8/s, 0.00% failed, 56.8 MB received (-1%); overall median 0.6 ms, p95 40.5 ms (-5%), p99 345 ms.

| Request | median ms | p95 ms | p99 ms | max ms |
|---|---|---|---|---|
| buy-now | 344 | 712 (+4%) | 771 (-6%) | 799 |
| cart-add | 6.0 | 11.7 (+38%) | 22.4 (+61%) | 127 |
| catalog | 0.7 | 1.5 (+8%) | 15.6 (+141%) | 186 |
| checkout | 20.1 | 70.2 (+10%) | 179 (+40%) | 1348 |
| confirm-payment | 44.9 | 1496 (+14%) | 4520 (+36%) | 12156 |
| login | 279 | 419 (+19%) | 508 (+15%) | 555 |
| product | 0.4 | 1.0 (+22%) | 6.0 (+20%) | 153 |
| register | 240 | 593 (+2%) | 619 (-1%) | 642 |
| search | 0.6 | 1.6 (+4%) | 43.1 (+6%) | 391 |

**reads**: 1805 requests, 29.5/s, 0.00% failed, 3.4 MB received (-1%); overall median 1.0 ms, p95 38.7 ms (+22%), p99 1917 ms.

| Request | median ms | p95 ms | p99 ms | max ms |
|---|---|---|---|---|
| admin-orders-deep | 32.1 | 63.7 (+63%) | 77.0 (+63%) | 86.5 |
| admin-orders-p1 | 5.1 | 7.2 (-7%) | 9.0 (-7%) | 11.1 |
| admin-products-deep | 8.6 | 12.5 (+25%) | 27.9 (+170%) | 38.3 |
| admin-products-p1 | 5.0 | 8.1 (+31%) | 11.6 (+20%) | 16.0 |
| admin-sales | 1642 | 3161 (+54%) | 3366 (+61%) | 3393 |
| catalog-category | 0.9 | 6.0 (+13%) | 8.7 (+18%) | 13.5 |
| catalog-deep | 0.9 | 7.8 (+16%) | 8.4 (-6%) | 8.6 |
| catalog-p1 | 0.9 | 1.5 (-3%) | 3.7 (+25%) | 6.5 |
| my-orders | 3.0 | 4.3 (+20%) | 5.0 (+18%) | 7.6 |
| product | 0.8 | 3.1 (+32%) | 4.4 (+41%) | 13.2 |
| search | 0.9 | 37.1 (+628%) | 69.1 (+20%) | 117 |
| search-newest | 0.9 | 21.8 (+1%) | 33.2 (+7%) | 45.6 |
| seller-products | 22.1 | 32.7 (+29%) | 37.6 (+38%) | 38.4 |

**Slow queries** (MongoDB profiler, over 50 ms during the read run): 252 (+16%).

| Collection | operation | count | max ms | plan |
|---|---|---|---|---|
| orders | command | 244 | 2714 | IXSCAN { payment_status: 1, paid_at: 1, created_at: 1 }, IXSCAN { payment_status: 1, paid_at: 1, created_at: 1 } |
| orders | query | 5 | 79 | IXSCAN { created_at: -1, _id: -1 } |
| products | command | 3 | 92 | IXSCAN { _fts: "text", _ftsx: 1 } |

**MongoDB commands** (the API's own timing over all three runs, most total time first):

| Command | collection | count | mean ms | total s |
|---|---|---|---|---|
| aggregate | orders | 524 | 219.9 | 115.2 |
| abortTransaction | — | 24608 | 3.8 | 93.0 |
| commitTransaction | — | 17252 | 3.5 | 60.9 |
| update | products | 36108 | 0.7 | 26.1 |
| update | orders | 31981 | 0.8 | 25.0 |
| find | checkout_requests | 17308 | 1.3 | 23.2 |
| update | carts | 11398 | 2.0 | 22.6 |
| update | inventory_movements | 31978 | 0.7 | 20.9 |
| find | stock_reservations | 26229 | 0.7 | 19.3 |
| update | checkout_requests | 31978 | 0.6 | 18.6 |

**Containers** (peak sampled during the runs):

| Container | CPU % | memory |
|---|---|---|
| mongo-load | 463.14% | 1.03GiB |
| backend-load | 259.13% | 357.6MiB |

The full run above used zstd, the first default tried. To choose the
default, three shorter runs (30 s per scenario, same seed volume) changed
only `MONGO_COMPRESSORS`, read from the server's `network.compression`
counters:

| Compressor | server → API (logical → wire) | API → server | API peak memory | checkout p95 | stress p95 | reads p95 |
|---|---|---|---|---|---|---|
| none | 334.7 MB total, uncompressed | 123.4 MB total | 37.6 MiB | 156 ms | 48.2 ms | 33.6 ms |
| snappy | 100.7 → 72.0 MB (−28%) | 103.1 → 88.5 MB (−14%) | 34.3 MiB | 158 ms | 44.7 ms | 31.9 ms |
| zstd | 98.5 → 60.0 MB (−39%) | 100.8 → 74.4 MB (−26%) | 187 MiB (358 MiB in the full run) | 204 ms | 58.0 ms | 29.1 ms |

(The "none" totals include the seed scripts' traffic, which is never
compressed; the compressor rows count only the API's connections.) On one
host the latency differences are within run-to-run noise. zstd saves the
most bytes but holds large buffers per pooled connection, so the default
is snappy, which saves fewer bytes at no memory cost. Use zstd when bandwidth
between the API and MongoDB is the constraint, and none when they share a
host.

### task-9-docker

Not a load-test change. Image builds of `backend/` on this desktop (Docker
Desktop, BuildKit; a throwaway file or a one-line Go edit busts the
`COPY . .` layer):

| Build | before (no cache mounts) | after (module + build cache mounts) |
|---|---|---|
| cold (no build cache at all) | 83 s | 97 s (fills the cache mounts) |
| after a source change | 36 s | 9 s |
| after a one-line Go edit | 36 s (same full compile) | 6 s |

Scale-out check (`docker-compose.yml` + `docker-compose.scale.yml`, a
throwaway project): two `APP_ROLE=api` replicas, one worker, Redis and the
nginx load balancer all came up healthy. 40 catalog requests through the
balancer split 20/20 between the replicas. The worker ran its 8 workers,
answered 404 for `/api/v1/products` and 200 for `/readyz`. Idle memory was
8 MiB per API replica (limit 512 MiB, `GOMEMLIMIT` 400MiB), 8 MiB for the
worker, 105 MiB for MongoDB (limit 2 GiB). The first two attempts failed,
which found two start-up races (see task-log 9).

### task-10 final before/after

Three runs each, interleaved (baseline, final, baseline, final, baseline,
final) so that machine drift hits both sides. Both sides are built from
clean commits in their own worktrees and use today's harness (same seed
volume, k6 scenarios and summariser):

- **before** = `f3835f7` (the harness commit, before any optimisation);
- **after** = `1c9bc3a` (tasks 1-9; your uncommitted sales-report changes
  are not in it).

Each cell lists the three runs' p95; the change compares the medians. This
desktop swings 50-200% from run to run: the third pair ran on a slower
machine (both sides' third runs are the slowest), which the medians absorb.
Every row moved in the same direction in all three pairs, and the gaps are
far larger than the spread between runs.

**checkout**: before 263 / 267 / 226 req/s, 0.00 / 0.00 / 0.00% failed; after 308 / 302 / 283 req/s, 0.00 / 0.00 / 0.00% failed.

| Request | p95 before (runs) | p95 after (runs) | median change | median before → after |
|---|---|---|---|---|
| buy-now | 1217 / 626 / 1187 | 460 / 446 / 545 | -61% | 1187 → 460 ms |
| cart-add | 15.9 / 16.0 / 32.0 | 7.78 / 7.88 / 10.2 | -51% | 16.0 → 7.88 ms |
| catalog | 155 / 94.6 / 199 | 1.95 / 1.88 / 2.48 | -99% | 155 → 1.95 ms |
| checkout | 94.6 / 90.8 / 158 | 53.7 / 53.8 / 65.1 | -43% | 94.6 → 53.8 ms |
| confirm-payment | 1515 / 1404 / 1896 | 1125 / 1253 / 1240 | -18% | 1515 → 1240 ms |
| login | 627 / 517 / 419 | 223 / 254 / 363 | -51% | 517 → 254 ms |
| product | 9.12 / 6.91 / 16.0 | 0.77 / 0.74 / 1.06 | -92% | 9.12 → 0.77 ms |
| register | 651 / 674 / 525 | 329 / 387 / 516 | -41% | 651 → 387 ms |
| search | 132 / 90.7 / 158 | 1.82 / 2.03 / 2.47 | -98% | 132 → 2.03 ms |

**stress**: before 224 / 219 / 165 req/s, 0.59 / 0.58 / 0.80% failed; after 754 / 755 / 733 req/s, 0.00 / 0.00 / 0.00% failed.

| Request | p95 before (runs) | p95 after (runs) | median change | median before → after |
|---|---|---|---|---|
| buy-now | 15005 / 15521 / 15780 | 658 / 728 / 736 | -95% | 15521 → 728 ms |
| cart-add | 2538 / 2647 / 4515 | 8.15 / 7.71 / 11.7 | -100% | 2647 → 8.15 ms |
| catalog | 2644 / 2668 / 4193 | 1.20 / 1.32 / 1.91 | -100% | 2668 → 1.32 ms |
| checkout | 15489 / 15572 / 15880 | 58.6 / 57.6 / 73.0 | -100% | 15572 → 58.6 ms |
| confirm-payment | 15598 / 15655 / 15785 | 1246 / 1261 / 1328 | -92% | 15655 → 1261 ms |
| login | 1504 / 1418 / 2570 | 343 / 396 / 300 | -77% | 1504 → 343 ms |
| product | 1663 / 1788 / 2655 | 0.69 / 0.70 / 1.25 | -100% | 1788 → 0.70 ms |
| register | 1514 / 1451 / 2288 | 488 / 583 / 479 | -68% | 1514 → 488 ms |
| search | 2400 / 2466 / 3825 | 1.20 / 1.30 / 2.05 | -100% | 2466 → 1.30 ms |

**reads**: before 30.0 / 29.1 / 29.0 req/s, 0.00 / 0.00 / 0.00% failed; after 30.0 / 29.9 / 29.7 req/s, 0.00 / 0.00 / 0.00% failed.

| Request | p95 before (runs) | p95 after (runs) | median change | median before → after |
|---|---|---|---|---|
| admin-orders-deep | 186 / 179 / 290 | 44.9 / 27.3 / 57.8 | -76% | 186 → 44.9 ms |
| admin-orders-p1 | 175 / 130 / 251 | 6.96 / 8.47 / 8.47 | -95% | 175 → 8.47 ms |
| admin-products-deep | 191 / 167 / 249 | 10.3 / 9.89 / 17.7 | -95% | 191 → 10.3 ms |
| admin-products-p1 | 96.4 / 80.7 / 152 | 7.55 / 8.00 / 11.5 | -92% | 96.4 → 8.00 ms |
| admin-sales | 4883 / 3498 / 4837 | 474 / 404 / 889 | -90% | 4837 → 474 ms |
| catalog-category | 45.0 / 50.0 / 78.8 | 5.00 / 5.35 / 7.19 | -89% | 50.0 → 5.35 ms |
| catalog-deep | 178 / 155 / 290 | 5.72 / 6.38 / 8.16 | -96% | 178 → 6.38 ms |
| catalog-p1 | 110 / 91.3 / 135 | 1.80 / 1.97 / 2.14 | -98% | 110 → 1.97 ms |
| my-orders | 4.90 / 3.78 / 12.4 | 4.27 / 3.93 / 4.17 | -15% | 4.90 → 4.17 ms |
| product | 6.45 / 3.55 / 7.38 | 2.84 / 2.55 / 3.00 | -56% | 6.45 → 2.84 ms |
| search | 98.2 / 71.9 / 126 | 2.30 / 1.88 / 24.2 | -98% | 98.2 → 2.30 ms |
| search-newest | 59.4 / 34.6 / 54.8 | 20.3 / 20.2 / 22.5 | -63% | 54.8 → 20.3 ms |
| seller-products | 51.9 / 37.3 / 62.4 | 26.4 / 25.2 / 36.1 | -49% | 51.9 → 26.4 ms |

**Slow queries** (over 50 ms during the reads): before 570 / 460 / 685, after 169 / 174 / 174.

| Container (peak) | before CPU | after CPU | before memory | after memory |
|---|---|---|---|---|
| mongo-load | 1242.46% / 1127.17% / 1166.83% | 288.21% / 296.74% / 324.17% | 512.7MiB / 1.128GiB / 1.054GiB | 461.1MiB / 465.6MiB / 464.4MiB |
| backend-load | 242.84% / 284.65% / 117.92% | 158.89% / 179.07% / 172.72% | 71.84MiB / 16.75MiB / 17.82MiB | 39.36MiB / 35.58MiB / 41.55MiB |

**What drove it** (from tasks 1-9): the newest-first catalog and admin
lists stopped collection-scanning, and unfiltered totals stopped counting
every document (task 6). Repeated public reads and the per-request
flash-sale lookup came off MongoDB (task 7, 99.4% cache hits in the load
test, which repeats a small set of URLs and so flatters the cache).
Overload became fast 503s instead of 15 s timeouts (task 2). With MongoDB
off the browse path, its peak CPU went from about 1,150% to about 300%,
and the stress mix's throughput rose from 165-224 to 733-755 requests/s
with no failures. Unchanged or still slow: `my-orders` (already indexed),
`confirm-payment` (the mock provider's webhook path and checkout
contention: about 29,000 aborted transactions per run), and the sales
report at about 0.4-0.9 s p95 (each aggregate still reads the window's
~17,000 orders; your uncommitted per-shop returns lookup took it to about
1.7 s median in the working-tree runs).

## 2026-12-23 — Payment contention

Three 30 s `checkout.js` runs per version on one fresh load stack, nothing
else running: 15 customers without pauses, all buying the same product, plus
40 racing for a limited one. Runs in order, p95 in ms:

| | before | sales counted by a worker | and checkouts take turns |
|---|---|---|---|
| confirm-payment | 2968 / 1975 / 2443 | 53 / 45 / 79 | 30 / 51 / 53 |
| checkout | 196 / 121 / 279 | 760 / 657 / 898 | 343 / 558 / 706 |
| buy-now (race) | 1612 / 950 / 857 | 975 / 726 / 1034 | 275 / 515 / 629 |
| units paid, three runs | 2691 | 6005 | 5683 |
| aborted transactions | 15492 | 18780 | 80 |

Checkout itself is slower than before in this test (median about 34 → 150
ms): the 15 customers used to wait at payment and now meet at checkout, twice
as often. One product is limited to roughly 70 checkouts a second per API
process; different products do not wait for each other. Not measured: several
API instances, whose checkouts can still collide.

## 2026-12-23 — Checkout turns end at the commit

`checkout.js`, 15 customers without pauses buying one product and 40 racing
for a limited one. Old and new version on one database, alternating, six runs
of 14-18 s each, on a PC in use (so the numbers are high and only comparable
with each other). Median of the six runs, ms:

| | before | now |
|---|---|---|
| checkout, median | 415 | 233 |
| checkout, p95 | 1745 | 514 |
| buy-now (race), p95 | 2162 | 708 |
| confirm-payment, p95 | 164 | 221 |
| orders paid, all six runs | 2558 | 3564 |

A commit took 16 ms, 14 of them waiting for the disk, and the next customer
waited for that too. Payment confirmation is a little slower because more of
them arrive.

Three API instances on the previous version: 706 aborted transactions in 25 s
against 23 with one, but 902 orders against 762 and checkout p95 863 against
930 ms. Collisions between instances cost retries, not sales; stock was exact
in every run. A shared queue across instances is not worth its complexity yet.

## 2026-12-23 — Sales report, and search left alone

One API and one database with 200,071 orders (16,511 paid in the last 30
days), 50,003 products; seven requests each, on a PC in use. Median, ms:

| | before (no returns) | now (4,000 returns) |
|---|---|---|
| sales report, 30 days | 2096 | 607 |
| sales report, 1 year | 21182, and some failed at the 30 s limit | 1999 |

The "returns by shop" part looked for a return of every paid order. It now
starts from the returns. The seven parts run together, and top products are
grouped once instead of twice.

Uncached search by relevance, before any change: "Lamp" 43-47 ms, "Lamp desk"
81-96 ms, a word that is in every product 311-337 ms. Tried and dropped:
counting while the page is read, and sorting only ids and scores. Neither was
measurably faster. About 250 of the 280 ms of the worst query is scoring all
50,000 matches; avoiding that needs a search engine or scores for only some
of the matches.

## 2026-12-26: Payloads and screens, before

Sizes per answer (`TestResponseSizesStayWithinTheirLimits`: 20 products with
1,000-character descriptions, 4 photos and 4 variants; raw / gzip bytes). The
test fails when an answer outgrows its limit.

| Answer | Raw | Gzip |
|---|---|---|
| Catalog, search, shop products (20) | 54,283 | 17,697 |
| Wishlist (15) | 40,633 | 13,407 |
| Similar products (10) | 27,158 | 9,057 |
| Recommendations (5) | 13,591 | 4,791 |
| One product | 2,741 | 1,373 |
| Cart (3) | 1,258 | 451 |
| Notifications | 5,482 | 687 |
| Orders (10) | 12,941 | 1,559 |
| Admin orders | 7,674 | 754 |

The Android app (`integration_test/page_speed_test.dart`, profile build, API
36 emulator, three runs, products with 1,600 px photos):

| | Run 1 | Run 2 | Run 3 |
|---|---|---|---|
| Start until products show | 2,115 ms | 1,631 ms | 649 ms |
| Requests / bytes at start | 10 / 30 KB | 10 / 49 KB | 10 / 49 KB |
| Photos in memory after scrolling | 102 MB | 102 MB | 102 MB |
| Slow frames while scrolling (of ~740) | 167 | 46 | 65 |
| Product page | 850 ms | 819 ms | 911 ms |
| Requests / bytes for it | 9 / 17 KB | 9 / 17 KB | 9 / 17 KB |

102 MB is where Flutter's image cache starts dropping photos. Start times
vary too much between runs on an emulator to compare small differences;
requests, bytes and memory do not.

## 2026-12-26: Payloads and screens, after

The same tests after the ten changes. `view=card` lists are what the app asks
for; the full answers are still there for older apps.

| Answer | Before (raw / gzip) | After (raw / gzip) |
|---|---|---|
| Catalog (20) | 54,283 / 17,697 | 6,682 / 963 |
| Wishlist (15) | 40,633 | 4,943 |
| Similar products (10) | 27,158 | 3,349 |
| Recommendations (5) | 13,591 | 1,680 |
| Orders (10) | 12,941 / 1,559 | 5,483 / 924 |
| Tab bar numbers | cart and notifications, 6,740 | 80 |
| An answer that did not change | whole | 304, no body |

| Android, three runs | Before | After |
|---|---|---|
| Start until products show | 649-2,115 ms | 89-97 ms (kept answer) |
| Requests / bytes at start | 10 / 30-49 KB | 9 / 5 KB |
| Photos in memory after scrolling | 102 MB | 12.8 MB |
| Product page: photo, name and price | with the product | 44-57 ms |
| Product page: ready to buy | 819-911 ms | 126-145 ms |
| Requests / bytes for it | 9 / 17 KB | 6 / 2.7 KB |
| Slow frames while scrolling (of ~745) | 46-167 | 37-96 |

- The start shows the catalog as last seen while the new one loads; the very
  first start of an installation has none and was not measured.
- Almost all of the product page's second was a new connection: Dio closes
  idle ones after 3 seconds, the server after 120. The app now keeps them for
  30 (`kept_connections_io.dart`). On this emulator a new connection takes
  about 980 ms; on a phone it takes a few round trips.
- Slow frames vary as much between runs as between before and after: no
  improvement can be claimed there. They are in the GPU part, on an emulator.
- The Angular dashboard loads 280 KB of script instead of 455 KB, and makes 3
  requests at sign-in instead of 9.

## 2027-01-01: Checkouts with bundles and points

`backend/scripts/offers-load-test.ps1`: one API and one database on a PC in use, 10
customers at once. Each puts the same kind of cart (six products of one shop) in an
order and cancels it, for 18 seconds per stage. A customer has 300 lots of points, 100
of them open, and a checkout spends 60 points from 20 lots. Median / 95th percentile in
ms, two runs each, no failed request:

| | Before, run 1 | Before, run 2 | After, run 1 | After, run 2 |
|---|---|---|---|---|
| Checkout, no offers | 23 / 38 | 23 / 40 | 26 / 41 | 24 / 36 |
| Checkout, two bundles | 29 / 59 | 23 / 36 | 25 / 39 | 24 / 39 |
| Checkout, bundles and points | 41 / 66 | 40 / 66 | 30 / 46 | 32 / 51 |
| Cancel, no offers | 15 / 33 | 15 / 39 | 17 / 35 | 15 / 29 |
| Cancel, two bundles | 19 / 49 | 15 / 30 | 16 / 34 | 15 / 36 |
| Cancel, bundles and points | 39 / 66 | 38 / 55 | 21 / 38 | 22 / 41 |

- Every lot of points was written by itself, and read by itself when given back. They
  now go in one command. What is left is the lock on the customer's points, the spend
  and its line in the history.
- Bundles cost no more than the difference between two runs: one read by index.

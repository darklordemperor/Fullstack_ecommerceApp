// k6 load test of the shopping path against a disposable stack:
// catalog browsing, cart -> checkout -> mock payment confirmation, and a burst
// of customers racing for a limited-stock product.
//
// Run it with backend/scripts/load-test.ps1, which starts the stack in
// testdata/docker-compose.load.yml (mock payments, limits off) and removes it
// afterwards. Never point it at a shared or production API: it registers
// customers and creates products and orders.
//
// Environment: BASE_URL (default http://localhost:18090; several with commas
// share the customers between them), DURATION (1m),
// BROWSE_RATE (requests per second, 40), CHECKOUT_VUS (15), RACERS (40),
// LIMITED_STOCK (25).
import { check, fail } from 'k6';
import exec from 'k6/execution';
import http from './http-gzip.js';
import { Counter } from 'k6/metrics';

// Several API instances: each virtual user stays on one of them.
const INSTANCES = (__ENV.BASE_URL || 'http://localhost:18090').split(',');
const API = `${INSTANCES[__VU % INSTANCES.length]}/api/v1`;
const DURATION = __ENV.DURATION || '1m';
const BROWSE_RATE = Number(__ENV.BROWSE_RATE || 40);
const CHECKOUT_VUS = Number(__ENV.CHECKOUT_VUS || 15);
const RACERS = Number(__ENV.RACERS || 40);
const LIMITED_STOCK = Number(__ENV.LIMITED_STOCK || 25);
// Browse VU ceiling: raise it with the rate (the stress run uses 400).
const BROWSE_MAX_VUS = Number(__ENV.BROWSE_MAX_VUS || 80);
const PRIVACY_POLICY_VERSION = __ENV.PRIVACY_POLICY_VERSION || '2026-12-25.2';
const SELLER = { email: 'seller@example.com', password: 'abc12345' };
const CUSTOMER_PASSWORD = 'LoadTest12345';
const RUN = Date.now().toString(36);

const paidOrders = new Counter('paid_orders');
const limitedPurchases = new Counter('limited_purchases');
const limitedSoldOut = new Counter('limited_sold_out');

// Sold-out answers are an expected result of the race, not a failure.
const raceStatuses = http.expectedStatuses({ min: 200, max: 299 }, 400, 409);

export const options = {
  setupTimeout: '2m',
  scenarios: {
    browse: {
      executor: 'constant-arrival-rate',
      exec: 'browse',
      rate: BROWSE_RATE,
      timeUnit: '1s',
      duration: DURATION,
      preAllocatedVUs: 20,
      maxVUs: BROWSE_MAX_VUS,
    },
    checkout: {
      executor: 'constant-vus',
      exec: 'checkout',
      vus: CHECKOUT_VUS,
      duration: DURATION,
    },
    race: {
      executor: 'per-vu-iterations',
      exec: 'race',
      vus: RACERS,
      iterations: 1,
      startTime: '10s',
      maxDuration: '1m',
    },
  },
  summaryTrendStats: ['avg', 'med', 'p(95)', 'p(99)', 'max'],
  thresholds: {
    // Lenient per-name thresholds: they make k6 export each request type's
    // own latency for the perf log (scripts/perf-run.ps1).
    ...Object.fromEntries(
      ['login', 'register', 'catalog', 'search', 'product', 'cart-add', 'confirm-payment']
        .map((name) => [`http_req_duration{name:${name}}`, ['p(99)<30000']]),
    ),
    'http_req_failed{scenario:browse}': ['rate<0.01'],
    'http_req_failed{scenario:checkout}': ['rate<0.01'],
    'http_req_failed{scenario:race}': ['rate<0.01'],
    'http_req_duration{scenario:browse}': ['p(95)<500'],
    'http_req_duration{name:checkout}': ['p(95)<1500'],
    'http_req_duration{name:buy-now}': ['p(95)<1500'],
    'checks{check:stock never oversold}': ['rate==1'],
    'checks{check:stock accounted for}': ['rate==1'],
    checks: ['rate>0.99'],
  },
};

function json(body) {
  return { headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body) };
}

function authed(token, extra = {}) {
  return {
    headers: {
      'Content-Type': 'application/json',
      Authorization: `Bearer ${token}`,
      ...extra,
    },
  };
}

function login(email, password) {
  const response = http.post(`${API}/auth/login`, JSON.stringify({ email, password }), {
    ...json({}),
    tags: { name: 'login' },
  });
  if (response.status !== 200) fail(`login ${email}: ${response.status} ${response.body}`);
  return response.json('data.token');
}

function idempotencyKey() {
  return `load-${RUN}-${exec.vu.idInTest}-${exec.vu.iterationInScenario}-${Math.random()
    .toString(36)
    .slice(2, 10)}`;
}

// Each VU registers its own customer on its first iteration, so carts and
// pending checkouts never collide between VUs.
let customerToken = '';
function customer() {
  if (customerToken) return customerToken;
  const email = `load-${RUN}-${exec.vu.idInTest}@example.test`;
  const registered = http.post(
    `${API}/auth/register`,
    JSON.stringify({
      name: 'Load',
      lastname: `Customer ${exec.vu.idInTest}`,
      age: 30,
      gender: 'Other',
      email,
      address: '99 Sukhumvit Road, Bangkok 10110',
      password: CUSTOMER_PASSWORD,
      confirm_password: CUSTOMER_PASSWORD,
      accept_privacy_policy: true,
      privacy_policy_version: PRIVACY_POLICY_VERSION,
    }),
    { headers: { 'Content-Type': 'application/json' }, tags: { name: 'register' } },
  );
  if (registered.status !== 201) fail(`register: ${registered.status} ${registered.body}`);
  customerToken = login(email, CUSTOMER_PASSWORD);
  return customerToken;
}

function createProduct(token, name, stock) {
  const response = http.post(
    `${API}/products`,
    JSON.stringify({
      name,
      description: 'Load test fixture',
      price: 100,
      stock,
      category: 'Load test',
      images: ['https://example.test/load.png'],
    }),
    authed(token),
  );
  if (response.status !== 201) fail(`create ${name}: ${response.status} ${response.body}`);
  return response.json('data.id');
}

export function setup() {
  const seller = login(SELLER.email, SELLER.password);
  return {
    seller,
    lamp: createProduct(seller, `Load Lamp ${RUN}`, 1000000),
    limited: createProduct(seller, `Limited Drop ${RUN}`, LIMITED_STOCK),
  };
}

export function browse(data) {
  const list = http.get(`${API}/products?page=1&limit=20`, { tags: { name: 'catalog' } });
  check(list, { 'catalog 200': (r) => r.status === 200 });
  const search = http.get(`${API}/products?search=Lamp&sort=relevance`, {
    tags: { name: 'search' },
  });
  check(search, { 'search 200': (r) => r.status === 200 });
  const detail = http.get(`${API}/products/${data.lamp}`, { tags: { name: 'product' } });
  check(detail, { 'product 200': (r) => r.status === 200 });
}

function confirmPayment(token, checkoutResponse) {
  const reference = checkoutResponse.json('data.payment.reference');
  const confirmed = http.post(
    `${API}/payments/mock/confirm`,
    JSON.stringify({ reference }),
    { ...authed(token), tags: { name: 'confirm-payment' } },
  );
  if (check(confirmed, { 'payment confirmed': (r) => r.status === 200 })) paidOrders.add(1);
}

export function checkout(data) {
  const token = customer();
  const added = http.post(
    `${API}/cart/add`,
    JSON.stringify({ product_id: data.lamp, quantity: 1 }),
    { ...authed(token), tags: { name: 'cart-add' } },
  );
  if (!check(added, { 'added to cart': (r) => r.status === 200 })) return;
  const prepared = http.post(`${API}/cart/checkout`, '{}', {
    ...authed(token, { 'Idempotency-Key': idempotencyKey() }),
    tags: { name: 'checkout' },
  });
  if (!check(prepared, { 'checkout prepared': (r) => r.status === 200 })) return;
  confirmPayment(token, prepared);
}

export function race(data) {
  const token = customer();
  const bought = http.post(
    `${API}/cart/buy-now`,
    JSON.stringify({ product_id: data.limited, quantity: 1 }),
    {
      ...authed(token, { 'Idempotency-Key': idempotencyKey() }),
      tags: { name: 'buy-now' },
      responseCallback: raceStatuses,
    },
  );
  if (bought.status === 200) {
    limitedPurchases.add(1);
    confirmPayment(token, bought);
    return;
  }
  limitedSoldOut.add(1);
  check(bought, {
    'sold out is a stock error': (r) => /stock/i.test(r.json('error') || ''),
  });
}

// The limited product's stock plus the units sold must equal what it started
// with: no unit is sold twice and none is lost while reservations race.
export function teardown(data) {
  const product = http.get(`${API}/products/${data.limited}`);
  const stock = product.json('data.stock');
  // The race's orders are older than the checkout scenario's, so read every
  // page of the seller's orders (newest first).
  let sold = 0;
  for (let page = 1; page <= 1000; page += 1) {
    const orders = http.get(`${API}/seller/orders?page=${page}&limit=100`, {
      ...authed(data.seller),
      tags: { name: 'teardown-orders' },
    });
    if (orders.status !== 200) fail(`seller orders page ${page}: ${orders.status}`);
    const items = orders.json('data') || [];
    for (const order of items) {
      if (order.payment_status !== 'paid') continue;
      for (const item of order.items || []) {
        if (item.product_id === data.limited) sold += item.quantity;
      }
    }
    if (!orders.json('meta.has_next')) break;
  }
  console.log(`limited product: started ${LIMITED_STOCK}, sold ${sold}, left ${stock}`);
  check(
    { stock, sold },
    {
      'stock never oversold': (r) => r.stock >= 0 && r.sold <= LIMITED_STOCK,
      'stock accounted for': (r) => r.stock + r.sold === LIMITED_STOCK,
    },
  );
}

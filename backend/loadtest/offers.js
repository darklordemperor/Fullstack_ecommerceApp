// k6 test of what bundles and loyalty points cost a checkout. The same cart of
// six products is ordered and cancelled again in three stages, one after the
// other: without offers, with two bundles, with two bundles and points. The
// customers hold many small lots of points, as regular buyers do, and
// cancelling gives the points back, so every checkout spends the same.
//
// Run it with backend/scripts/offers-load-test.ps1, which starts a disposable
// stack, runs this once with PREPARE=1, adds the points and runs it again.
// Never point it at a shared or production API.
//
// Environment: BASE_URL, VUS (customers at once, 10), STAGE (seconds per
// stage, 18), POINTS (spent per checkout, 60), PRIVACY_POLICY_VERSION.
import { check, fail } from 'k6';
import exec from 'k6/execution';
import http from './http-gzip.js';

const API = `${__ENV.BASE_URL || 'http://localhost:18090'}/api/v1`;
const VUS = Number(__ENV.VUS || 10);
const STAGE = Number(__ENV.STAGE || 18);
const POINTS = Number(__ENV.POINTS || 60);
const PREPARE = __ENV.PREPARE === '1';
const PASSWORD = 'LoadTest12345';
const BUNDLES = 20;
const STAGES = ['plain', 'bundles', 'points'];
const REQUESTS = ['checkout', 'cancel'];

export const options = PREPARE
  ? { setupTimeout: '2m', vus: 1, iterations: 1 }
  : {
      setupTimeout: '1m',
      scenarios: Object.fromEntries(
        STAGES.map((stage, i) => [
          stage,
          {
            executor: 'constant-vus',
            vus: VUS,
            duration: `${STAGE}s`,
            startTime: `${i * (STAGE + 2)}s`,
            gracefulStop: '2s',
            exec: 'order',
          },
        ]),
      ),
      summaryTrendStats: ['count', 'med', 'p(95)', 'p(99)', 'max'],
      thresholds: {
        checks: ['rate==1'],
        ...Object.fromEntries(
          STAGES.flatMap((stage) =>
            REQUESTS.map((name) => [
              `http_req_duration{scenario:${stage},name:${name}}`,
              [name === 'checkout' ? 'p(95)<1500' : 'p(95)<3000'],
            ]),
          ),
        ),
      },
    };

function send(method, path, token, body, name, headers = {}) {
  const auth = token ? { Authorization: `Bearer ${token}` } : {};
  const params = {
    headers: { 'Content-Type': 'application/json', ...auth, ...headers },
    tags: { name: name || 'other' },
  };
  if (method === 'GET') return http.get(`${API}${path}`, params);
  return http.post(`${API}${path}`, body ? JSON.stringify(body) : null, params);
}

function must(response, status, what) {
  if (response.status !== status) fail(`${what}: ${response.status} ${response.body}`);
  return response.json('data');
}

const email = (i) => `offers-${i}@example.test`;
const login = (address, password) =>
  must(send('POST', '/auth/login', '', { email: address, password }), 200, 'login').token;

function prepare() {
  const seller = login('seller@example.com', 'abc12345');
  const product = (name) =>
    must(
      send('POST', '/products', seller, {
        name,
        description: 'Load test fixture',
        price: 100,
        stock: 1000000,
        category: 'Load test',
        images: [],
      }),
      201,
      name,
    ).id;
  for (let i = 0; i < BUNDLES; i += 1) {
    const ids = [0, 1, 2].map((part) => product(`Bundled ${i}-${part}`));
    const bundle = { name: `Set ${i}`, product_ids: ids, discount_percent: 10 };
    must(send('POST', '/seller/bundles', seller, bundle), 201, 'bundle');
    for (const part of [0, 1, 2]) product(`Separate ${i}-${part}`);
  }
  for (let i = 0; i < VUS; i += 1) {
    must(
      send('POST', '/auth/register', '', {
        name: 'Load',
        lastname: `Customer ${i}`,
        age: 30,
        gender: 'Other',
        email: email(i),
        address: '99 Sukhumvit Road, Bangkok 10110',
        password: PASSWORD,
        confirm_password: PASSWORD,
        accept_privacy_policy: true,
        privacy_policy_version: __ENV.PRIVACY_POLICY_VERSION || '2027-01-01',
      }),
      201,
      'register',
    );
  }
}

export function setup() {
  if (PREPARE) return prepare();
  const sets = { Bundled: {}, Separate: {} };
  for (const kind of Object.keys(sets)) {
    for (let page = 1; page <= (BUNDLES * 3) / 20; page += 1) {
      const path = `/products?search=${kind}&page=${page}&limit=20&view=card`;
      for (const product of must(send('GET', path, ''), 200, 'products').items) {
        const set = product.name.split(' ')[1].split('-')[0];
        (sets[kind][set] = sets[kind][set] || []).push(product.id);
      }
    }
    if (Object.values(sets[kind]).flat().length !== BUNDLES * 3) fail(`${kind} products are missing`);
  }
  const customers = [];
  for (let i = 0; i < VUS; i += 1) customers.push(login(email(i), PASSWORD));
  return { sets, customers };
}

export function order(data) {
  if (PREPARE) return;
  const stage = exec.scenario.name;
  const customer = (exec.vu.idInTest - 1) % VUS;
  const token = data.customers[customer];
  const sets = data.sets[stage === 'plain' ? 'Separate' : 'Bundled'];
  // Two sets that other customers buy too; the cart is filled anew each time.
  const first = (customer + exec.vu.iterationInScenario) % BUNDLES;
  for (const set of [first, (first + 7) % BUNDLES]) {
    for (const id of sets[set]) {
      must(send('POST', '/cart/add', token, { product_id: id, quantity: 1 }), 200, 'cart add');
    }
  }
  const body = stage === 'points' ? { points: POINTS } : {};
  const key = `offers-${stage}-${customer}-${Date.now()}-${exec.vu.iterationInScenario}`;
  const placed = send('POST', '/cart/checkout', token, body, 'checkout', { 'Idempotency-Key': key });
  if (!check(placed, { 'checkout prepared': (r) => r.status === 200 })) {
    fail(`checkout: ${placed.status} ${placed.body}`);
  }
  const id = placed.json('data.order_ids.0');
  const cancelled = send('POST', `/orders/${id}/cancel`, token, null, 'cancel');
  check(cancelled, { 'order cancelled': (r) => r.status === 200 });
}

export default order;

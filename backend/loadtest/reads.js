// k6 read scenario against the DISPOSABLE load stack after seed-volume.js
// has grown the catalog and order history: the list, search and report reads
// whose cost grows with data (paging, counting, aggregation). Every request is
// tagged with a name, and each name has a threshold so k6 exports its own
// latency numbers for the before/after log.
//
// Environment: BASE_URL (default http://localhost:18090), DURATION (1m),
// READ_RATE (requests per second, 30), DEEP_PAGE (page number used for the
// deep-page reads, 400).
import { check, fail } from 'k6';
import http from './http-gzip.js';

const API = `${__ENV.BASE_URL || 'http://localhost:18090'}/api/v1`;
const DURATION = __ENV.DURATION || '1m';
const READ_RATE = Number(__ENV.READ_RATE || 30);
const DEEP_PAGE = Number(__ENV.DEEP_PAGE || 400);
const PASSWORD = 'abc12345';

// Reads, weighted roughly by how often clients make them.
const READS = [
  { name: 'catalog-p1', weight: 6, path: () => '/products?page=1&limit=20' },
  { name: 'catalog-deep', weight: 1, path: () => `/products?page=${DEEP_PAGE}&limit=20` },
  { name: 'catalog-category', weight: 3, path: () => '/products?page=1&limit=20&category=Fashion' },
  { name: 'search', weight: 4, path: () => '/products?search=Lamp&sort=relevance&page=1&limit=20' },
  { name: 'search-newest', weight: 2, path: () => '/products?search=Coffee&sort=newest&page=1&limit=20' },
  { name: 'product', weight: 6, path: (data) => `/products/${data.productIds[Math.floor(Math.random() * data.productIds.length)]}` },
  { name: 'my-orders', weight: 2, as: 'customer', path: () => '/orders?page=1&limit=20' },
  { name: 'seller-products', weight: 1, as: 'seller', path: () => '/seller/products?page=1&limit=20' },
  { name: 'admin-products-p1', weight: 1, as: 'admin', path: () => '/admin/products?page=1&limit=100' },
  { name: 'admin-products-deep', weight: 1, as: 'admin', path: () => `/admin/products?page=${Math.floor(DEEP_PAGE / 5)}&limit=100` },
  { name: 'admin-orders-p1', weight: 1, as: 'admin', path: () => '/admin/orders?page=1&limit=100' },
  { name: 'admin-orders-deep', weight: 1, as: 'admin', path: () => `/admin/orders?page=${DEEP_PAGE}&limit=100` },
  { name: 'admin-sales', weight: 1, as: 'admin', path: () => '/admin/sales' },
];
const WEIGHTED = READS.flatMap((read) => Array(read.weight).fill(read));

const thresholds = { http_req_failed: ['rate<0.01'], checks: ['rate>0.99'] };
for (const read of READS) {
  // Lenient on purpose: they exist so k6 exports each name's numbers.
  thresholds[`http_req_duration{name:${read.name}}`] = ['p(99)<30000'];
}

export const options = {
  setupTimeout: '2m',
  summaryTrendStats: ['avg', 'med', 'p(95)', 'p(99)', 'max'],
  scenarios: {
    reads: {
      executor: 'constant-arrival-rate',
      rate: READ_RATE,
      timeUnit: '1s',
      duration: DURATION,
      preAllocatedVUs: 30,
      maxVUs: 200,
    },
  },
  thresholds,
};

function login(email) {
  const response = http.post(`${API}/auth/login`, JSON.stringify({ email, password: PASSWORD }), {
    headers: { 'Content-Type': 'application/json' },
    tags: { name: 'login' },
  });
  if (response.status !== 200) fail(`login ${email}: ${response.status}`);
  const body = response.json();
  return (body.data || body).token;
}

export function setup() {
  const tokens = {
    customer: login('test@example.com'),
    seller: login('seller@example.com'),
    admin: login('admin@example.com'),
  };
  const list = http.get(`${API}/products?page=1&limit=100`);
  // The catalog answers data: {items, meta} (older lists answer an array).
  const payload = list.json().data || [];
  const items = (Array.isArray(payload) ? payload : payload.items || []).map((product) => product.id);
  if (!items.length) fail('no products to read');
  return { tokens, productIds: items };
}

export default function (data) {
  const read = WEIGHTED[Math.floor(Math.random() * WEIGHTED.length)];
  const params = { tags: { name: read.name } };
  if (read.as) params.headers = { Authorization: `Bearer ${data.tokens[read.as]}` };
  const response = http.get(`${API}${read.path(data)}`, params);
  check(response, { [`${read.name} 200`]: (r) => r.status === 200 });
}

// Failure drill on the disposable stack (monitoring/stack.sh up first): breaks
// things on purpose and checks that the monitoring leads to the cause.
//
//   node monitoring/drill.mjs
//
// Takes about three minutes, mostly the alert's own waiting time. It pauses
// and resumes containers of the project ecommerce-observability only.
import { execFileSync } from 'node:child_process';

const project = 'ecommerce-observability';
const api = 'http://127.0.0.1:18100';
const grafana = 'http://127.0.0.1:18101';
const mailbox = 'http://127.0.0.1:18105';
const login = { authorization: `Basic ${Buffer.from('admin:observability').toString('base64')}` };

const docker = (action, name) => execFileSync('docker', [action, `${project}-${name}`], { stdio: 'ignore' });
/** Resumes what this drill, or an interrupted earlier one, left paused. */
function resumeAll() {
  const paused = execFileSync('docker', ['ps', '-q', '--filter', 'status=paused',
    '--filter', `label=com.docker.compose.project=${project}`], { encoding: 'utf8' }).split(/\s+/).filter(Boolean);
  for (const id of paused) execFileSync('docker', ['unpause', id], { stdio: 'ignore' });
  return paused.length;
}
const sleep = (seconds) => new Promise((resolve) => setTimeout(resolve, seconds * 1000));

async function json(url, options) {
  const response = await fetch(url, options);
  if (!response.ok) throw new Error(`${response.status} from ${url}`);
  return response.json();
}
const source = (uid, path, params = {}) =>
  json(`${grafana}/api/datasources/proxy/uid/${uid}${path}?${new URLSearchParams(params)}`, { headers: login });

async function metric(query) {
  const { data } = await source('prometheus', '/api/v1/query', { query });
  return data.result.length ? Number(data.result[0].value[1]) : undefined;
}
async function logs(query) {
  const { data } = await source('loki', '/loki/api/v1/query_range', { query, limit: '50' });
  return data.result.flatMap((stream) => stream.values.map(([, line]) => line));
}
async function spans(traceId) {
  const response = await fetch(`${grafana}/api/datasources/proxy/uid/jaeger/api/traces/${traceId}`, { headers: login });
  if (!response.ok) return [];
  return ((await response.json()).data ?? []).flatMap((trace) => trace.spans);
}
const failed = (span) => span.tags.some((tag) => tag.key === 'error' && tag.value === true);

let problems = 0;
/** Retries check until it returns something truthy, then prints it. */
async function step(name, seconds, check) {
  const began = Date.now();
  let last = '';
  while (Date.now() - began < seconds * 1000) {
    try {
      const found = await check();
      if (found) {
        console.log(`ok    ${name} (${Math.round((Date.now() - began) / 1000)} s)${found === true ? '' : `: ${found}`}`);
        return;
      }
    } catch (error) {
      last = error.message;
    }
    await sleep(3);
  }
  problems += 1;
  console.log(`FAIL  ${name} after ${seconds} s ${last}`);
}

for (const signal of ['SIGINT', 'SIGTERM']) process.on(signal, () => { resumeAll(); process.exit(1); });
if (resumeAll()) console.log('Resumed containers an interrupted drill left paused');

console.log('1. Working stack');
await step('the API is ready', 60, async () => (await fetch(`${api}/readyz`)).ok);
await step('all three processes are scraped', 60, async () => (await metric('sum(up{job="ecommerce-backend"})')) === 3);
await step('every worker polls', 60, async () => (await metric('count(count by (worker) (worker_last_poll_unixtime))')) === 5);

const post = async (path, body, headers = {}) => {
  const response = await fetch(`${api}/api/v1${path}`, {
    method: 'POST', headers: { 'content-type': 'application/json', ...headers }, body: JSON.stringify(body),
  });
  if (!response.ok) throw new Error(`${path}: ${response.status} ${await response.text()}`);
  return (await response.json()).data;
};
const paidBefore = (await metric('sum(payments_total{result="paid"})')) ?? 0;
let signedIn;
await step('a demo customer buys and pays', 1, async () => {
  // The demo account of SEED_DEMO_DATA, which production refuses to start with.
  const { token } = await post('/auth/login', { email: 'test@example.com', password: 'abc12345' });
  signedIn = { authorization: `Bearer ${token}` };
  const { items: products } = (await json(`${api}/api/v1/products?limit=50`)).data;
  const product = products.find((candidate) => candidate.stock > 1 && !candidate.variants?.length);
  const bought = await post('/cart/buy-now', { product_id: product.id, quantity: 1 },
    { ...signedIn, 'idempotency-key': `drill-${Date.now()}-checkout` });
  await post('/payments/mock/confirm', { reference: bought.payment.reference }, signedIn);
  return product.name;
});
await step('the payment is counted', 60, async () => (await metric('sum(payments_total{result="paid"})')) > paidBefore);

const forgot = await fetch(`${api}/api/v1/auth/password/forgot`, {
  method: 'POST',
  headers: { 'content-type': 'application/json' },
  body: JSON.stringify({ email: 'test@example.com' }),
});
const mailTrace = forgot.headers.get('x-trace-id');
await step('an email sent after its request is in the request\'s trace', 30, async () =>
  (await spans(mailTrace)).some((span) => span.operationName === 'smtp send'));

console.log('2. MongoDB hangs');
docker('pause', 'mongo-1');
let traceId;
try {
  const [response, cart] = await Promise.all([
    fetch(`${api}/api/v1/products?search=drill-${Date.now()}`),
    fetch(`${api}/api/v1/cart`, { headers: signedIn }),
  ]);
  traceId = response.headers.get('x-trace-id');
  await step('the request fails with a reference to quote', 1, () => response.status >= 500 && `${response.status}, trace ${traceId}`);
  await step('a signed-in customer gets a server error too, not "account not allowed"', 1, () => cart.status >= 500 && `${cart.status}`);
} finally {
  docker('unpause', 'mongo-1');
}
await step('that reference finds the error line in Loki', 40, async () => {
  const lines = (await logs(`{service="backend", level="ERROR"} | trace_id="${traceId}"`)).map((line) => JSON.parse(line));
  return lines.length > 0 && `${lines[0].route} ${lines[0].errors ?? lines[0].msg}`.slice(0, 160);
});
await step('its trace names the failing dependency', 40, async () => {
  const culprit = (await spans(traceId)).find((span) => span.operationName.startsWith('mongodb') && failed(span));
  return culprit && `${culprit.operationName}, ${Math.round(culprit.duration / 1e6)} s`;
});
await step('the API recovers by itself', 40, async () => (await fetch(`${api}/readyz`)).ok);

console.log('3. One API replica hangs');
docker('pause', 'backend-2');
try {
  // Several at once, so that some reach the frozen replica. Each has to be
  // answered within the load balancer's 20 s for it plus the other's answer.
  await step('every customer is served within 25 s', 1, async () => {
    const waits = await Promise.all([1, 2, 3, 4, 5, 6].map(async (limit) => {
      const began = Date.now();
      const response = await fetch(`${api}/api/v1/products?limit=${limit}`, { signal: AbortSignal.timeout(25_000) });
      if (!response.ok) throw new Error(`${response.status} after ${Date.now() - began} ms`);
      return (Date.now() - began) / 1000;
    }));
    return `slowest ${Math.max(...waits).toFixed(1)} s, ${waits.filter((wait) => wait > 5).length} of ${waits.length} met the frozen replica`;
  });
  await step('the alert reaches the team\'s mailbox', 240, async () => {
    const { messages } = await json(`${mailbox}/api/v1/messages`);
    const mail = messages.find((message) => message.Subject.includes('EcommerceInstanceUnreachable'));
    return mail && mail.Subject;
  });
} finally {
  docker('unpause', 'backend-2');
}

console.log('4. No personal data in what was stored');
await step('logs hold no whole address of a demo user', 5, async () =>
  (await logs('{service=~"backend|worker"} |~ "(test|seller|admin)@example.com"')).length === 0);

console.log(problems ? `${problems} step(s) failed` : 'Drill passed');
process.exitCode = problems ? 1 : 0;

// Makes the eight alerts on payments, providers, email, workers, load,
// MongoDB and monitoring fire on a running stack, each through a real fault,
// and waits for their emails:
//
//   bash monitoring/stack.sh up -d --build --wait
//   node monitoring/alert-drill.mjs
//   bash monitoring/stack.sh down --volumes
//
// Takes about 20 minutes: the alerts' own waiting times, most run together.
// It leaves the stack broken, so remove it afterwards.
import { execFileSync } from 'node:child_process';
import { createHmac } from 'node:crypto';

const project = 'ecommerce-observability';
const api = 'http://127.0.0.1:18100/api/v1';
const root = new URL('..', import.meta.url);
const sleep = (seconds) => new Promise((resolve) => setTimeout(resolve, seconds * 1000));
const docker = (...args) => execFileSync('docker', args, { stdio: 'ignore' });

async function call(method, path, body, headers = {}) {
  const response = await fetch(api + path, {
    method, headers: { 'content-type': 'application/json', ...headers },
    body: typeof body === 'string' ? body : body && JSON.stringify(body),
  });
  return { status: response.status, body: await response.text() };
}
async function post(path, body, headers) {
  const answer = await call('POST', path, body, headers);
  if (answer.status >= 300) throw new Error(`${path}: ${answer.status} ${answer.body}`);
  return JSON.parse(answer.body).data;
}
// The drill's own requests are refused too while the API is overloaded.
async function insist(...request) {
  for (;;) {
    const answer = await call(...request);
    if (answer.status !== 503) return answer;
    await sleep(1);
  }
}
const forgot = (name) => insist('POST', '/auth/password/forgot', { email: `${name}@example.com` });

// The demo account of SEED_DEMO_DATA, which production refuses to start with.
const { token } = await post('/auth/login', { email: 'test@example.com', password: 'abc12345' });
const signedIn = { authorization: `Bearer ${token}` };
const products = JSON.parse((await call('GET', '/products?limit=50')).body).data.items;
const product = products.find((candidate) => candidate.stock > 5 && !candidate.variants?.length && !candidate.flash_sale);
const unpaid = [];
for (let i = 0; i < 4; i += 1) {
  unpaid.push(await post('/cart/buy-now', { product_id: product.id, quantity: 1 },
    { ...signedIn, 'idempotency-key': `alert-drill-${Date.now()}-${i}` }));
}
console.log('4 unpaid orders made; now Stripe and the mail server become unreachable');
execFileSync('bash', ['monitoring/stack.sh', 'up', '-d', '--wait', 'backend', 'worker'],
  { cwd: root, stdio: 'ignore', env: { ...process.env, STACK_FAULTS: '1' } });
docker('stop', `${project}-alloy-1`);
await sleep(40); // Prometheus sees the new containers' counters at 0 first

// EcommerceSlowDatabase and EcommerceRequestsRefused: every read takes 0.7 s
// while more customers come than the API may serve at once. A frozen database
// is no substitute: the driver then sends no commands, so none is slow.
const slowReads = (on) => docker('exec', `${project}-mongo-1`, 'mongosh', '--quiet', '--eval',
  `db.adminCommand({configureFailPoint: 'failCommand', mode: ${on ? "'alwaysOn'" : "'off'"}, data: {failCommands: ['find', 'aggregate'], blockConnection: true, blockTimeMS: 700}}).ok`);
slowReads(true);
let shopping = true;
const customers = Array.from({ length: 24 }, async (_, i) => {
  while (shopping) {
    await call('GET', `/products?search=drill-${i}-${Date.now()}`).catch(() => {});
    await sleep(2);
  }
});

// EcommercePaymentNotApplied: a correctly signed event with a wrong amount.
const event = JSON.stringify({
  id: `evt_alert_drill_${Date.now()}`, object: 'event', type: 'payment_intent.succeeded', api_version: '2026-05-27.dahlia',
  data: { object: { id: unpaid[0].payment.reference, object: 'payment_intent', amount: 1, currency: 'thb' } },
});
const time = Math.floor(Date.now() / 1000);
const signature = createHmac('sha256', 'whsec_alert_drill_only').update(`${time}.${event}`).digest('hex');
const webhook = await insist('POST', '/payments/stripe/webhook', event, { 'stripe-signature': `t=${time},v1=${signature}` });
console.log(`payment event with a wrong amount answered ${webhook.status}`);

// EcommerceEmailsNotDelivered: two rounds, a code is sent once a minute.
for (const round of [1, 2]) {
  for (const name of ['test', 'seller', 'admin']) await forgot(name);
  if (round === 1) await sleep(65);
}
// The expiry worker must cancel each unpaid payment at Stripe first, so it
// fails on all four every 15 s: EcommerceWorkerItemsFailing, and
// EcommerceProviderFailing after five of them.

const waiting = new Set(['EcommercePaymentNotApplied', 'EcommerceProviderFailing', 'EcommerceEmailsNotDelivered',
  'EcommerceWorkerStalled', 'EcommerceWorkerItemsFailing', 'EcommerceRequestsRefused', 'EcommerceSlowDatabase', 'EcommerceMonitoringDown']);
const began = Date.now();
async function mailed(expected, minutes) {
  const until = Date.now() + minutes * 60_000;
  while (expected.some((alert) => waiting.has(alert)) && Date.now() < until) {
    const { messages } = await (await fetch('http://127.0.0.1:18105/api/v1/messages?limit=200')).json();
    for (const alert of [...waiting]) {
      const mail = messages.find((message) => message.Subject.startsWith('[FIRING') && message.Subject.includes(alert));
      if (!mail) continue;
      waiting.delete(alert);
      console.log(`ok    ${alert}, mailed after ${Math.round((Date.now() - began) / 1000)} s`);
    }
    await sleep(10);
  }
}
await mailed([...waiting].filter((alert) => alert !== 'EcommerceWorkerStalled'), 15);
slowReads(false);

console.log('now MongoDB hangs, so the workers stop getting their work');
docker('pause', `${project}-mongo-1`);
await mailed(['EcommerceWorkerStalled'], 12);
shopping = false;
docker('unpause', `${project}-mongo-1`);
await Promise.all(customers);
for (const alert of waiting) console.log(`FAIL  ${alert} never reached the mailbox`);
console.log(waiting.size ? `${waiting.size} alert(s) missing` : 'All eight alerts fired');
process.exitCode = waiting.size ? 1 : 0;

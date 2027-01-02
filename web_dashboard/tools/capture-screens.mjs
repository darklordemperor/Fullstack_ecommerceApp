// Rebuilds the UI screenshot catalogue: brings up the disposable seeded
// stack (testdata/docker-compose.screens.yml), builds and serves the Flutter
// web app, reuses or starts the Angular dashboard, captures every entry in
// SCREENS, and writes PNGs, manifest.json and catalogue.pdf.
//
//   npm run screens [-- --keep] [-- --skip-flutter-build] [-- --only=f10,f57]
//
// --keep leaves the fixture running; --skip-flutter-build reuses
// frontend/build/web-screens; --only captures just the screens whose ids
// start with those prefixes (plus the screens they continue from) and
// leaves manifest.json and catalogue.pdf alone.
// Output: SCREENS_OUT_DIR or test-results/screens.
import { spawn, spawnSync } from 'node:child_process';
import { createReadStream, existsSync, mkdirSync, rmSync, statSync, writeFileSync } from 'node:fs';
import { createServer } from 'node:http';
import { dirname, extname, join, resolve, sep } from 'node:path';
import { fileURLToPath } from 'node:url';

import { chromium } from '@playwright/test';

import { SCREENS, buildBookHtml, selectScreens } from './screens-catalogue.mjs';

const dashboardRoot = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const repoRoot = resolve(dashboardRoot, '..');
const frontendRoot = join(repoRoot, 'frontend');
const fixture = join(repoRoot, 'testdata', 'docker-compose.screens.yml');
const flutterBuild = join(frontendRoot, 'build', 'web-screens');
const outDir = resolve(process.env.SCREENS_OUT_DIR ?? join(dashboardRoot, 'test-results', 'screens'));

const API = 'http://127.0.0.1:18081/api/v1';
const FLUTTER_PORT = 18082;
const FLUTTER = `http://127.0.0.1:${FLUTTER_PORT}`;
const DASHBOARD = 'http://127.0.0.1:14200';
const PASSWORD = 'abc12345';
const ACCOUNTS = { customer: 'test@example.com', seller: 'seller@example.com', admin: 'admin@example.com' };
const PHONE = { width: 412, height: 915 };
const DESKTOP = { width: 1440, height: 900 };

const args = new Set(process.argv.slice(2));
const onlyArg = [...args].find((arg) => arg.startsWith('--only='));
const selected = selectScreens(SCREENS, onlyArg?.slice('--only='.length));
const partial = selected.length !== SCREENS.length;
const keepFixture = args.has('--keep');
const skipFlutterBuild = args.has('--skip-flutter-build');
const isWindows = process.platform === 'win32';
const log = (...parts) => console.log('[screens]', ...parts);

function run(command, commandArgs, cwd) {
  log('$', command, commandArgs.join(' '));
  const result = spawnSync(command, commandArgs, { cwd, stdio: 'inherit', shell: isWindows });
  if (result.status !== 0) throw new Error(`${command} ${commandArgs[0]} failed with exit code ${result.status}`);
}

async function reachable(url) {
  try {
    const response = await fetch(url, { signal: AbortSignal.timeout(2000) });
    return response.status < 500;
  } catch {
    return false;
  }
}

async function waitFor(url, what, timeoutMs = 180_000) {
  const deadline = Date.now() + timeoutMs;
  while (Date.now() < deadline) {
    if (await reachable(url)) return;
    await new Promise((done) => setTimeout(done, 1000));
  }
  throw new Error(`${what} did not answer at ${url} within ${timeoutMs / 1000}s`);
}

const MIME = {
  '.html': 'text/html', '.js': 'text/javascript', '.mjs': 'text/javascript', '.json': 'application/json',
  '.png': 'image/png', '.wasm': 'application/wasm', '.css': 'text/css', '.otf': 'font/otf', '.ttf': 'font/ttf',
};

/** Serves the Flutter build, falling back to index.html for path-strategy URLs. */
function serveFlutter(root) {
  const base = resolve(root);
  const server = createServer((request, response) => {
    let file = resolve(base, `.${decodeURIComponent(new URL(request.url, FLUTTER).pathname)}`);
    if (!(file === base || file.startsWith(base + sep)) || !existsSync(file) || statSync(file).isDirectory()) {
      file = join(base, 'index.html');
    }
    response.writeHead(200, { 'Content-Type': MIME[extname(file)] ?? 'application/octet-stream' });
    createReadStream(file).pipe(response);
  });
  return new Promise((done) => server.listen(FLUTTER_PORT, '127.0.0.1', () => done(server)));
}

function killTree(child) {
  if (!child?.pid) return;
  if (isWindows) spawnSync('taskkill', ['/pid', String(child.pid), '/T', '/F'], { stdio: 'ignore' });
  else {
    try {
      process.kill(-child.pid, 'SIGTERM');
    } catch {
      child.kill('SIGTERM');
    }
  }
}

async function api(path, token, init = {}) {
  const response = await fetch(API + path, {
    ...init,
    headers: { 'Content-Type': 'application/json', ...(token ? { Authorization: `Bearer ${token}` } : {}) },
  });
  const body = await response.json();
  if (!response.ok) throw new Error(`${init.method ?? 'GET'} ${path} -> ${response.status} ${JSON.stringify(body)}`);
  return body.data;
}

/** Two banners on the home page, with a few views for the admin's totals. */
async function addBanners(customerToken, productId) {
  const admin = await api('/auth/login', null, {
    method: 'POST',
    body: JSON.stringify({ email: ACCOUNTS.admin, password: PASSWORD }),
  });
  const list = await api('/admin/banners', admin.token);
  if (list.items.length > 0) return;
  const { items } = await api('/admin/banners', admin.token, {
    method: 'PUT',
    body: JSON.stringify({
      version: list.version,
      items: [
        {
          title_en: 'Listen without the noise', title_th: 'ฟังเพลงไร้เสียงรบกวน',
          text_en: 'Headphones for the train, the office and the plane', text_th: 'หูฟังสำหรับรถไฟฟ้า ออฟฟิศ และเครื่องบิน',
          link_type: 'product', link_value: productId,
        },
        {
          title_en: 'New in electronics', title_th: 'เครื่องใช้ไฟฟ้ามาใหม่',
          link_type: 'category', link_value: 'Electronics',
        },
      ],
    }),
  });
  const shown = items.map((item) => item.id);
  for (const views of [{ shown }, { shown: shown.slice(0, 1) }, { tapped: shown.slice(0, 1) }]) {
    await api('/banners/views', customerToken, { method: 'POST', body: JSON.stringify(views) });
  }
}

/** Ids of the seeded demo store the screens navigate to. */
async function demoIds() {
  const login = await api('/auth/login', null, {
    method: 'POST',
    body: JSON.stringify({ email: ACCOUNTS.customer, password: PASSWORD }),
  });
  const products = (await api('/products?limit=50')).items;
  const product = (prefix) => {
    const match = products.find((item) => item.name.startsWith(prefix));
    if (!match) throw new Error(`seeded product "${prefix}" is missing; is SEED_DEMO_CATALOG on?`);
    return match;
  };
  await addBanners(login.token, product('Wireless').id);
  const orders = await api('/orders', login.token);
  const order = (status) => {
    const match = orders.find((item) => item.status === status);
    if (!match) throw new Error(`no seeded ${status} order`);
    return match.id;
  };
  return {
    seller: product('Wireless').seller_id,
    product: {
      headphones: product('Wireless').id,
      tee: product('Cotton').id,
      serum: product('Vitamin C').id,
      sneakers: product('Running Sneakers').id,
    },
    order: { delivered: order('delivered'), shipped: order('shipped'), unpaid: order('pending_payment') },
    wishlist: (await api('/users/me/wishlist-share', login.token, { method: 'PUT' })).code,
    chat: (await api('/conversations', login.token))[0]?.id ?? 'missing-seeded-chat',
  };
}

// ---- Flutter (CanvasKit; driven through its semantics tree) ----

async function settle(page, ms = 2500) {
  await page.waitForLoadState('networkidle').catch(() => {});
  await page.waitForTimeout(ms);
}

async function goFlutter(page, path) {
  await page.goto(FLUTTER + path);
  await page.waitForSelector('flt-semantics-placeholder, flt-semantics', { state: 'attached', timeout: 60_000 });
  await page.evaluate(() => document.querySelector('flt-semantics-placeholder')?.click());
  await settle(page, 3000);
}

async function typeInto(page, label, text) {
  const field = page.locator(`input[aria-label="${label}"], textarea[aria-label="${label}"]`).first();
  await field.click();
  // Flutter attaches its text editing a moment after focus; typing earlier drops keys.
  await page.waitForTimeout(500);
  await page.keyboard.type(text, { delay: 40 });
  await page.waitForTimeout(300);
}

async function tapFlutter(page, name, exact = false) {
  for (const role of ['button', 'tab', 'checkbox', 'radio', 'link', 'menuitem']) {
    const target = page.getByRole(role, { name, exact });
    if (await target.count()) {
      await target.first().click({ timeout: 10_000 });
      return;
    }
  }
  await page.locator('flt-semantics').filter({ hasText: name }).last().click({ timeout: 10_000 });
}

async function loginFlutter(page, email) {
  await goFlutter(page, '/login');
  await typeInto(page, 'Email', email);
  await typeInto(page, 'Password', PASSWORD);
  await tapFlutter(page, 'Login', true);
  await settle(page, 4000);
  if (new URL(page.url()).pathname === '/login') throw new Error(`Flutter sign-in failed for ${email}`);
}

async function flutterAction(page, action) {
  if ('scroll' in action) {
    // Flutter caps how far one wheel event moves a list, so long scrolls go in steps.
    await page.mouse.move(PHONE.width / 2, PHONE.height / 2);
    for (let left = action.scroll; left > 0; left -= 1500) {
      await page.mouse.wheel(0, Math.min(left, 1500));
      await page.waitForTimeout(400);
    }
    await page.waitForTimeout(800);
  } else if ('tap' in action) {
    await tapFlutter(page, action.tap, action.exact);
    await settle(page, 1500);
  } else if ('tab' in action) {
    await page.getByRole('tab', { name: action.tab }).first().click({ timeout: 10_000 });
    await settle(page, 2000);
  } else if ('type' in action) {
    await typeInto(page, action.type, action.text);
  } else if ('press' in action) {
    await page.keyboard.press(action.press);
    await settle(page, 2000);
  } else if ('check' in action) {
    await page.getByRole('checkbox').nth(action.check).click({ timeout: 10_000 });
    await page.waitForTimeout(1200);
  } else {
    throw new Error(`unknown Flutter action ${JSON.stringify(action)}`);
  }
}

// ---- Angular dashboard ----

async function loginDashboard(page, email) {
  await page.goto(DASHBOARD);
  await page.waitForLoadState('networkidle');
  if (!email) return;
  await page.fill('input[type=email]', email);
  await page.fill('input[type=password]', PASSWORD);
  await page.click('button[type=submit]');
  await page.waitForLoadState('networkidle');
  await page.waitForTimeout(1500);
}

async function dashboardAction(page, action) {
  if ('section' in action) {
    await page.locator('button:visible').filter({ hasText: new RegExp(`^\\s*${action.section}`) }).first().click();
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(1200);
  } else if ('search' in action) {
    await page.getByRole('searchbox').or(page.locator('input[type=search]')).first().fill(action.search);
    await page.waitForTimeout(1500);
  } else if ('viewport' in action) {
    const [width, height] = action.viewport;
    await page.setViewportSize({ width, height });
    await page.waitForTimeout(800);
  } else {
    throw new Error(`unknown dashboard action ${JSON.stringify(action)}`);
  }
}

// ---- Capture ----

async function capture(browser, ids) {
  const manifest = [];
  const failures = [];
  let session = null; // { key, page }

  const sessionFor = async (screen) => {
    const key = `${screen.app}:${screen.as}`;
    if (session?.key === key) return session.page;
    await session?.page.context().close();
    const viewport = screen.app === 'flutter' ? PHONE : DESKTOP;
    const context = await browser.newContext({ viewport, deviceScaleFactor: screen.app === 'flutter' ? 2 : 1.5 });
    const page = await context.newPage();
    if (screen.app === 'dashboard') {
      await page.addInitScript((url) => {
        Object.defineProperty(window, '__APP_CONFIG__', { value: { apiBaseUrl: url }, configurable: true });
      }, API);
      await loginDashboard(page, ACCOUNTS[screen.as]);
    } else if (screen.as !== 'guest') {
      await loginFlutter(page, ACCOUNTS[screen.as]);
    }
    session = { key, page, lang: 'en', theme: 'light' };
    return page;
  };

  for (const screen of selected) {
    try {
      const page = await sessionFor(screen);
      if (screen.app === 'flutter') {
        const lang = screen.lang ?? 'en';
        if (lang !== session.lang) {
          // shared_preferences on the web keeps JSON values under a "flutter." prefix.
          await page.evaluate((code) => localStorage.setItem('flutter.app_language_code', JSON.stringify(code)), lang);
          session.lang = lang;
        }
        const theme = screen.theme ?? 'light';
        if (theme !== session.theme) {
          await page.evaluate((mode) => localStorage.setItem('flutter.app_theme_mode', JSON.stringify(mode)), theme);
          session.theme = theme;
        }
        if (screen.path) await goFlutter(page, screen.path(ids));
        for (const action of screen.actions ?? []) await flutterAction(page, action);
        await page.screenshot({ path: join(outDir, `${screen.id}.png`) });
      } else {
        for (const action of screen.actions ?? []) await dashboardAction(page, action);
        await page.screenshot({ path: join(outDir, `${screen.id}.png`), fullPage: screen.fullPage ?? true });
        if (screen.actions?.some((action) => 'viewport' in action)) await page.setViewportSize(DESKTOP);
      }
      manifest.push({
        file: screen.id,
        section: screen.section,
        title: screen.title,
        url: new URL(page.url()).pathname + new URL(page.url()).search,
        wide: screen.app === 'dashboard',
      });
      log('captured', screen.id);
    } catch (error) {
      failures.push(`${screen.id}: ${error.message.split('\n')[0]}`);
      log('FAILED', screen.id, error.message.split('\n')[0]);
      // Start the next screen from a fresh session.
      await session?.page.context().close().catch(() => {});
      session = null;
    }
  }
  await session?.page.context().close();
  return { manifest, failures };
}

async function writeBook(browser, manifest) {
  const commit = spawnSync('git', ['rev-parse', '--short', 'HEAD'], { cwd: repoRoot, encoding: 'utf8' }).stdout.trim();
  const html = buildBookHtml(manifest, {
    title: 'Fullstack eCommerce Marketplace',
    subtitle: 'ShopApp (Flutter, EN/TH) · ShopAdmin (Angular) · Go/Gin API + MongoDB',
    rows: [
      ['Captured', `${new Date().toISOString().slice(0, 10)} at commit <code>${commit}</code>`],
      ['Backend', 'testdata/docker-compose.screens.yml: MongoDB + Go API on :18081, mock payments, <code>SEED_DEMO_CATALOG=true</code>'],
      ['Flutter app', `Web build of <code>env/dev.json</code> served on :${FLUTTER_PORT}, phone viewport 412×915 @2x`],
      ['Angular dashboard', '<code>npm run start:e2e</code> on :14200, desktop viewport 1440×900 (one mobile view)'],
      ['Accounts', 'Seeded demo users: test@example.com (customer), seller@example.com (seller), admin@example.com (admin)'],
    ],
    note: 'Rebuilt by `npm run screens` in web_dashboard/. Flutter screens are the web build of the mobile app at phone size; the red DEV ribbon marks a development build.',
    image: (entry) => `http://book.local/img/${entry.file}.png`,
  });
  writeFileSync(join(outDir, 'catalogue.html'), html);
  const page = await browser.newPage();
  await page.route('http://book.local/**', (route) => {
    const path = new URL(route.request().url()).pathname;
    if (path.startsWith('/img/')) return route.fulfill({ path: join(outDir, path.slice(5)), contentType: 'image/png' });
    return route.fulfill({ body: html, contentType: 'text/html; charset=utf-8' });
  });
  await page.goto('http://book.local/');
  // JPEG keeps the PDF around 10 MB instead of several times that.
  await page.evaluate(async () => {
    for (const image of document.querySelectorAll('img[data-src]')) {
      const source = new Image();
      source.src = image.dataset.src;
      await source.decode();
      const scale = Math.min(1, 1400 / source.naturalWidth);
      const canvas = document.createElement('canvas');
      canvas.width = Math.round(source.naturalWidth * scale);
      canvas.height = Math.round(source.naturalHeight * scale);
      canvas.getContext('2d').drawImage(source, 0, 0, canvas.width, canvas.height);
      image.src = canvas.toDataURL('image/jpeg', 0.86);
      await image.decode();
    }
    document.querySelectorAll('section').forEach((section, index) => {
      if (index) section.insertAdjacentHTML('beforeend', `<div class="pn">${index + 1}</div>`);
    });
  });
  await page.pdf({ path: join(outDir, 'catalogue.pdf'), format: 'A4', printBackground: true, preferCSSPageSize: true });
  await page.close();
}

async function main() {
  mkdirSync(outDir, { recursive: true });
  const book = partial ? [] : ['manifest.json', 'catalogue.pdf', 'catalogue.html'];
  if (!selected.length) throw new Error(`--only matched no screen: ${onlyArg}`);
  for (const name of [...selected.map((screen) => `${screen.id}.png`), ...book]) {
    rmSync(join(outDir, name), { force: true });
  }

  let flutterServer;
  let angular;
  let browser;
  let failed = false;
  try {
    run('docker', ['compose', '-p', 'ecommerce-screens', '-f', fixture, 'up', '-d', '--build', '--wait'], repoRoot);
    await waitFor(`${API.replace('/api/v1', '')}/readyz`, 'screens API');

    if (!skipFlutterBuild || !existsSync(join(flutterBuild, 'index.html'))) {
      run('flutter', [
        'build', 'web', '--dart-define-from-file=env/dev.json',
        `--dart-define=API_BASE_URL=${API}`, '--output', flutterBuild,
      ], frontendRoot);
    }
    flutterServer = await serveFlutter(flutterBuild);

    if (selected.some((screen) => screen.app === 'dashboard') && !(await reachable(DASHBOARD))) {
      log('starting the Angular dashboard on :14200');
      angular = spawn('npm', ['run', 'start:e2e'], {
        cwd: dashboardRoot, shell: isWindows, detached: !isWindows, stdio: 'ignore',
      });
      await waitFor(DASHBOARD, 'Angular dashboard');
    }

    const ids = await demoIds();
    browser = await chromium.launch();
    const { manifest, failures } = await capture(browser, ids);
    if (partial) {
      log('partial run (--only): manifest.json and catalogue.pdf left as they were');
    } else {
      writeFileSync(join(outDir, 'manifest.json'), JSON.stringify(manifest, null, 1));
      await writeBook(browser, manifest);
    }
    log(`${manifest.length} of ${selected.length} screens -> ${outDir}`);
    if (failures.length) {
      failed = true;
      console.error(`[screens] ${failures.length} screen(s) failed:\n  ${failures.join('\n  ')}`);
    }
  } finally {
    await browser?.close();
    flutterServer?.close();
    killTree(angular);
    if (keepFixture) log('fixture left running (--keep); stop it with: docker compose -p ecommerce-screens down --volumes');
    else run('docker', ['compose', '-p', 'ecommerce-screens', '-f', fixture, 'down', '--volumes'], repoRoot);
  }
  if (failed) process.exitCode = 1;
}

main().catch((error) => {
  console.error('[screens]', error.message);
  process.exitCode = 1;
});

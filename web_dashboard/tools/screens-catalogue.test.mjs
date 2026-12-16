import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { test } from 'node:test';
import { fileURLToPath } from 'node:url';

import {
  SCREENS,
  UNCAPTURED_ROUTES,
  buildBookHtml,
  selectScreens,
  flutterRoutes,
  uncoveredRoutes,
} from './screens-catalogue.mjs';

const repoRoot = resolve(dirname(fileURLToPath(import.meta.url)), '..', '..');
const routesSource = readFileSync(
  join(repoRoot, 'frontend', 'lib', 'core', 'router', 'marketplace_routes.dart'),
  'utf8',
);

test('every Flutter page has a screenshot or a recorded reason', () => {
  const routes = flutterRoutes(routesSource);
  assert.ok(routes.length >= 25, `parsed only ${routes.length} routes`);
  assert.deepEqual(uncoveredRoutes(routes), [], 'add these pages to SCREENS in screens-catalogue.mjs');
  for (const route of Object.keys(UNCAPTURED_ROUTES)) {
    assert.ok(routes.includes(route), `${route} is excused but no longer a route`);
  }
});

test('route parsing resolves constants and nested routes', () => {
  const source = `
@TypedGoRoute<LoginRoute>(path: loginPath)
class LoginRoute {}
const loginPath = '/login';
@TypedGoRoute<OrdersRoute>(
  path: '/orders',
  routes: [
    TypedGoRoute<OrderDetailRoute>(path: ':id'),
  ],
)
class OrdersRoute {}`;
  assert.deepEqual(flutterRoutes(source), ['/login', '/orders', '/orders/:id']);
  const shell = `
@TypedStatefulShellRoute<MainShellRoute>(
  branches: [
    TypedStatefulShellBranch<HomeBranch>(
      routes: [TypedGoRoute<HomeRoute>(path: homePath)],
    ),
    TypedStatefulShellBranch<CartBranch>(
      routes: [TypedGoRoute<CartRoute>(path: '/cart')],
    ),
  ],
)
class MainShellRoute {}
const homePath = '/home';`;
  assert.deepEqual(flutterRoutes(shell), ['/home', '/cart']);
  assert.deepEqual(uncoveredRoutes(['/login', '/new-page'], [{ app: 'flutter', route: '/login' }], {}), ['/new-page']);
});

test('screens have unique ids and a starting page', () => {
  const ids = SCREENS.map((screen) => screen.id);
  assert.equal(new Set(ids).size, ids.length, 'duplicate screen id');
  for (const [index, screen] of SCREENS.entries()) {
    const previous = SCREENS[index - 1];
    const continues = !screen.path && screen.app === 'flutter';
    if (continues) {
      assert.ok(previous && previous.as === screen.as && previous.app === screen.app,
        `${screen.id} continues from a screen of another user or app`);
    }
  }
});

test('the book has one figure per screen and escapes titles', () => {
  const manifest = [
    { file: 'a', section: 'Flutter', title: 'Cart <script>', url: '/cart' },
    { file: 'b', section: 'Flutter', title: 'Orders', url: '/orders' },
    { file: 'c', section: 'Flutter', title: 'Profile', url: '/profile' },
    { file: 'd', section: 'Dashboard', title: 'Users', url: '/', wide: true },
  ];
  const html = buildBookHtml(manifest, { title: 'T', subtitle: 'S', image: (e) => `img/${e.file}.png` });
  assert.equal(html.match(/<figure>/g).length, 4);
  // Two phone screens per page, one dashboard screen per page, plus the cover.
  assert.equal(html.match(/<section/g).length, 1 + 2 + 1);
  assert.ok(html.includes('Cart &lt;script&gt;'));
  assert.ok(!html.includes('<script>'));
  assert.ok(html.includes('3 screens') && html.includes('1 screen<'));
});

test('--only picks screens by id prefix and keeps the screens they continue from', () => {
  const screens = [
    { id: 'a1', path: () => '/a' },
    { id: 'a2' },
    { id: 'a3' },
    { id: 'b1', path: () => '/b' },
  ];
  const ids = (only) => selectScreens(screens, only).map((screen) => screen.id);
  assert.deepEqual(ids(undefined), ['a1', 'a2', 'a3', 'b1']);
  assert.deepEqual(ids('b'), ['b1']);
  assert.deepEqual(ids('a3'), ['a1', 'a2', 'a3']);
  assert.deepEqual(ids('a2, b1'), ['a1', 'a2', 'b1']);
  assert.deepEqual(ids('zz'), []);
});

test('the dark-mode section covers every tab of the floating tab bar', () => {
  const dark = SCREENS.filter((screen) => screen.theme === 'dark');
  for (const route of ['/home', '/wishlist', '/cart', '/notifications', '/profile']) {
    assert.ok(dark.some((screen) => screen.route === route), `no dark screenshot of ${route}`);
  }
  assert.ok(dark.every((screen) => screen.path), 'dark screens open their page directly');
});

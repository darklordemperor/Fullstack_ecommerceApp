import { expect, test, type Page, type Route } from '@playwright/test';

const admin = {
  id: 'admin-1',
  name: 'Admin',
  lastname: 'Manager',
  age: 30,
  email: 'admin@example.com',
  role: ['admin', 'admin_manager'],
  banned: false,
  seller_status: 'none',
};

const buyer = {
  id: 'buyer-1',
  name: 'Buyer',
  lastname: 'Example',
  age: 27,
  email: 'buyer@example.com',
  role: ['customer'],
  banned: false,
  seller_status: 'none',
};

const emptyPage = {
  items: [],
  meta: { page: 1, limit: 20, total: 0, total_pages: 0 },
};

const operationsSummary = {
  orders: {
    total: 1,
    paid_gmv_satang: 125_000,
    discount_satang: 5_000,
    awaiting_payment: 0,
    awaiting_shipment: 1,
    statuses: { paid: 1 },
    payment_statuses: { paid: 1 },
  },
  coupons: {
    total: 0,
    active: 0,
    platform: 0,
    seller: 0,
    redeemed_uses: 0,
    reserved_uses: 0,
    budget_satang: 0,
    redeemed_budget_satang: 0,
    reserved_budget_satang: 0,
  },
  queues: { notification_outbox: { pending: 0, failed: 0 } },
  review_queue: {
    open_support_tickets: 0,
    urgent_tickets: 0,
    pending_refunds: 0,
  },
  generated_at: '2026-11-05T00:00:00Z',
};

const order = {
  id: 'order-e2e-1',
  customer_id: buyer.id,
  customer_name: `${buyer.name} ${buyer.lastname}`,
  seller_id: 'seller-1',
  seller_name: 'Test Shop',
  item_count: 1,
  subtotal_satang: 130_000,
  discount_satang: 5_000,
  seller_discount_satang: 0,
  platform_discount_satang: 5_000,
  coupon_applications: [],
  total_satang: 125_000,
  status: 'paid',
  payment_status: 'paid',
  payment_provider: 'mock',
  payment_reference: 'mock-payment-e2e',
  delivery_address: 'Bangkok',
  shipping_method: 'standard',
  shipping_cost_satang: 0,
  created_at: '2026-11-05T00:00:00Z',
  updated_at: '2026-11-05T00:01:00Z',
};

async function installApi(page: Page): Promise<{
  banPayload: () => unknown;
  filteredOrderRequest: () => URL | undefined;
}> {
  let buyerBanned = false;
  let capturedBanPayload: unknown;
  let capturedFilteredOrderRequest: URL | undefined;

  await page.route('**/api/v1/**', async (route: Route) => {
    const request = route.request();
    const url = new URL(request.url());
    const path = url.pathname.replace(/^.*\/api\/v1/, '');
    const method = request.method();

    if (path === '/auth/login' && method === 'POST') {
      await route.fulfill({
        json: {
          data: {
            token: 'e2e-admin-token',
            refresh_token: 'e2e-refresh-token',
            user: admin,
          },
          message: 'login successful',
        },
      });
      return;
    }

    expect(request.headers()['authorization']).toBe('Bearer e2e-admin-token');

    if (path === '/admin/users' && method === 'GET') {
      await route.fulfill({
        json: { data: [admin, { ...buyer, banned: buyerBanned }] },
      });
      return;
    }
    if (path === `/admin/users/${buyer.id}/ban` && method === 'PUT') {
      capturedBanPayload = request.postDataJSON();
      buyerBanned = true;
      await route.fulfill({ json: { data: { ...buyer, banned: true } } });
      return;
    }
    if (path === '/admin/products' && method === 'GET') {
      await route.fulfill({ json: { data: [] } });
      return;
    }
    if (
      path === '/admin/operations/reservations' ||
      path === '/admin/coupons' ||
      path === '/admin/support/tickets' ||
      path === '/admin/refund-requests' ||
      path === '/admin/audit-logs'
    ) {
      await route.fulfill({ json: { data: emptyPage } });
      return;
    }
    if (path === '/admin/operations/summary') {
      await route.fulfill({ json: { data: operationsSummary } });
      return;
    }
    if (path === '/admin/operations/orders') {
      if (url.searchParams.get('payment_status') === 'paid') {
        capturedFilteredOrderRequest = url;
      }
      await route.fulfill({
        json: {
          data: {
            items: [order],
            meta: { page: 1, limit: 20, total: 1, total_pages: 1 },
          },
        },
      });
      return;
    }

    await route.fulfill({ status: 404, json: { message: `Unmocked ${method} ${path}` } });
  });

  return {
    banPayload: () => capturedBanPayload,
    filteredOrderRequest: () => capturedFilteredOrderRequest,
  };
}

test('admin can sign in, manage a user, filter orders, and sign out', async ({ page }) => {
  await page.goto('/');
  await page.evaluate(() => localStorage.clear());
  await page.reload();
  const api = await installApi(page);

  await page.getByLabel('Email').fill(admin.email);
  await page.getByLabel('Password').fill('abc12345');
  await page.getByRole('button', { name: 'Sign in to dashboard' }).click();

  await expect(page.getByRole('heading', { name: 'Admin Dashboard' })).toBeVisible();
  const buyerRow = page.getByRole('row').filter({ hasText: buyer.email });
  await expect(buyerRow).toBeVisible();
  await buyerRow.getByRole('button', { name: 'Ban', exact: true }).click();
  await expect(buyerRow.getByText('Banned', { exact: true })).toBeVisible();
  expect(api.banPayload()).toEqual({ banned: true });

  await page.getByRole('button', { name: /Orders & payments/ }).click();
  await expect(page.getByText(order.id, { exact: true })).toBeVisible();
  await page
    .getByRole('combobox')
    .filter({ has: page.locator('option[value="paid"]') })
    .first()
    .selectOption('paid');
  await page.getByRole('button', { name: 'Apply filters' }).click();
  await expect
    .poll(() => api.filteredOrderRequest()?.searchParams.get('payment_status'))
    .toBe('paid');

  await page.getByRole('button', { name: 'Logout' }).click();
  await expect(page.getByRole('button', { name: 'Sign in to dashboard' })).toBeVisible();
});

for (const viewport of [
  { width: 320, height: 640 },
  { width: 390, height: 844 },
  { width: 768, height: 1024 },
  { width: 1024, height: 768 },
  { width: 1440, height: 900 },
]) {
  test('dashboard remains usable at ' + viewport.width + 'px', async ({ page }) => {
    await page.setViewportSize(viewport);
    await installApi(page);
    await page.goto('/');
    await page.getByLabel('Email', { exact: true }).fill('admin@example.com');
    await page.getByLabel('Password', { exact: true }).fill('abc12345');
    await page.getByRole('button', { name: 'Sign in to dashboard' }).click();
    await expect(page.getByRole('heading', { name: 'Admin Dashboard' })).toBeVisible();
    await expect(page.getByText('Total users', { exact: true })).toBeVisible();
    const navigation = page.getByRole('navigation', { name: 'Dashboard sections' });
    if (viewport.width < 1024) {
      await expect(navigation).toBeVisible();
      const bounds = await navigation.boundingBox();
      expect(bounds!.y + bounds!.height).toBeLessThan(viewport.height);
      await navigation.getByRole('button', { name: 'Products', exact: true }).click();
      await navigation.getByRole('button', { name: 'Users', exact: true }).click();
    }
    await expect(page.getByLabel('First name', { exact: true })).toBeVisible();
    await expect(page.getByLabel('Temporary password', { exact: true })).toBeVisible();
    await expect(page.getByLabel('Search users, products and sellers')).toBeVisible();
    await expect(page.getByRole('button', { name: 'Logout', exact: true })).toBeVisible();
    const overflow = await page.evaluate(
      () => document.documentElement.scrollWidth > window.innerWidth,
    );
    expect(overflow).toBe(false);
  });
}

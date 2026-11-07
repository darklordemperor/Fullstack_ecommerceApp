import { expect, test, type APIRequestContext, type Page } from '@playwright/test';

const apiBaseUrl =
  process.env['PLAYWRIGHT_API_BASE_URL'] ?? 'http://127.0.0.1:18080/api/v1';
const adminEmail = 'admin@example.com';
const customerEmail = 'test@example.com';
const password = 'abc12345';

interface LoginEnvelope {
  readonly data: { readonly token: string };
}

interface UserRecord {
  readonly id: string;
  readonly email: string;
  readonly banned: boolean;
}

interface UsersEnvelope {
  readonly data: readonly UserRecord[];
}

async function adminToken(request: APIRequestContext): Promise<string> {
  const response = await request.post(`${apiBaseUrl}/auth/login`, {
    data: { email: adminEmail, password },
  });
  expect(response.ok()).toBeTruthy();
  return ((await response.json()) as LoginEnvelope).data.token;
}

async function customerFromApi(
  request: APIRequestContext,
  token: string,
): Promise<UserRecord> {
  const response = await request.get(`${apiBaseUrl}/admin/users`, {
    headers: { Authorization: `Bearer ${token}` },
  });
  expect(response.ok()).toBeTruthy();
  const customer = ((await response.json()) as UsersEnvelope).data.find(
    (user) => user.email === customerEmail,
  );
  expect(customer).toBeDefined();
  return customer!;
}

async function setCustomerBanned(
  request: APIRequestContext,
  token: string,
  userId: string,
  banned: boolean,
): Promise<void> {
  const response = await request.put(`${apiBaseUrl}/admin/users/${userId}/ban`, {
    headers: { Authorization: `Bearer ${token}` },
    data: { banned },
  });
  expect(response.ok()).toBeTruthy();
}

async function configureRealApi(page: Page): Promise<void> {
  await page.addInitScript((url: string) => {
    Object.defineProperty(window, '__APP_CONFIG__', {
      configurable: true,
      value: { apiBaseUrl: url },
    });
  }, apiBaseUrl);
}

test.describe('real backend', () => {
  test.skip(
    process.env['E2E_REAL_BACKEND'] !== '1',
    'Set E2E_REAL_BACKEND=1 and start testdata/docker-compose.e2e.yml.',
  );

  test('admin signs in and ban state is persisted by the API', async ({ page, request }) => {
    await configureRealApi(page);
    const token = await adminToken(request);
    let customerId = '';

    try {
      await page.goto('/');
      await page.evaluate(() => localStorage.clear());
      await page.reload();

      await page.getByLabel('Email').fill(adminEmail);
      await page.getByLabel('Password').fill(password);
      await page.getByRole('button', { name: 'Sign in to dashboard' }).click();

      await expect(page.getByRole('heading', { name: 'Admin Dashboard' })).toBeVisible();
      const customerRow = page.getByRole('row').filter({ hasText: customerEmail });
      await expect(customerRow).toBeVisible();

      const initialCustomer = await customerFromApi(request, token);
      customerId = initialCustomer.id;
      expect(customerId).not.toBe('');

      if (initialCustomer.banned) {
        await setCustomerBanned(request, token, customerId, false);
        await page.reload();
        await expect(page.getByRole('row').filter({ hasText: customerEmail })).toBeVisible();
      }

      const activeCustomerRow = page.getByRole('row').filter({ hasText: customerEmail });
      await activeCustomerRow.getByRole('button', { name: 'Ban', exact: true }).click();
      await expect(activeCustomerRow.getByText('Banned', { exact: true })).toBeVisible();
      await expect.poll(async () => (await customerFromApi(request, token)).banned).toBe(true);

      await page.getByRole('button', { name: 'Logout' }).click();
      await expect(page.getByRole('button', { name: 'Sign in to dashboard' })).toBeVisible();
    } finally {
      if (customerId) {
        await setCustomerBanned(request, token, customerId, false);
        await expect.poll(async () => (await customerFromApi(request, token)).banned).toBe(false);
      }
    }
  });
});

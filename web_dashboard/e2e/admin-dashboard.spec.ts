import { expect } from '@playwright/test';

import { admin, buyer, installApi, order, test } from './mock-api';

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

test('admin reads sales for Bangkok days, switches range and exports CSV', async ({ page }) => {
  await page.setViewportSize({ width: 390, height: 844 });
  const api = await installApi(page);
  await page.goto('/');
  await page.getByLabel('Email', { exact: true }).fill(admin.email);
  await page.getByLabel('Password', { exact: true }).fill('abc12345');
  await page.getByRole('button', { name: 'Sign in to dashboard' }).click();

  const navigation = page.getByRole('navigation', { name: 'Dashboard sections' });
  await navigation.getByRole('button', { name: 'Sales', exact: true }).click();
  await expect(page.getByRole('heading', { name: 'Sales dashboard' })).toBeVisible();
  await expect.poll(() => api.salesRequests().length).toBe(1);
  const first = api.salesRequests()[0];
  const days = (url: URL) =>
    (Date.parse(url.searchParams.get('to')!) - Date.parse(url.searchParams.get('from')!)) /
      86_400_000 +
    1;
  expect(days(first)).toBe(30);
  // Today in Bangkok, whatever the browser's time zone.
  const bangkokToday = new Date(Date.now() + 7 * 3_600_000).toISOString().slice(0, 10);
  expect(first.searchParams.get('to')).toBe(bangkokToday);

  await expect(page.getByRole('img', { name: 'Daily GMV' })).toBeVisible();
  await expect(page.locator('#sales-gmv-summary')).toContainText('฿1,750.00 GMV');
  await expect(page.getByRole('row').filter({ hasText: 'Lamp Shop' }).first()).toBeVisible();

  await page.getByRole('button', { name: '7 days', exact: true }).click();
  await expect.poll(() => api.salesRequests().length).toBe(2);
  expect(days(api.salesRequests()[1])).toBe(7);
  await expect(page.getByRole('button', { name: '7 days', exact: true })).toHaveAttribute(
    'aria-pressed',
    'true',
  );

  const download = page.waitForEvent('download');
  await page.getByRole('button', { name: 'Export top lists CSV' }).click();
  const file = await download;
  expect(file.suggestedFilename()).toMatch(/^sales-top-\d{4}-\d{2}-\d{2}_\d{4}-\d{2}-\d{2}\.csv$/);
  const stream = await file.createReadStream();
  const chunks: Buffer[] = [];
  for await (const chunk of stream) chunks.push(chunk as Buffer);
  const csv = Buffer.concat(chunks).toString('utf8');
  expect(csv.charCodeAt(0)).toBe(0xfeff);
  expect(csv).toContain('"ร้านโคมไฟ, Lamp Shop"');
  expect(csv).toContain("'=Desk Lamp");

  // Returns by shop: the rate in the table and a CSV of the same list.
  const returns = page.getByRole('table').filter({ hasText: 'Return rate' });
  await expect(returns.getByRole('row').filter({ hasText: 'Lamp Shop' })).toContainText('25.0%');
  const returnsDownload = page.waitForEvent('download');
  await page.getByRole('button', { name: 'Export returns CSV' }).click();
  const returnsFile = await returnsDownload;
  expect(returnsFile.suggestedFilename()).toMatch(/^sales-returns-/);

  await expect(page.getByRole('row').filter({ hasText: 'Found it cheaper' })).toContainText('2');

  const overflow = await page.evaluate(
    () => document.documentElement.scrollWidth > window.innerWidth,
  );
  expect(overflow).toBe(false);
});

test('admin removes a reported review with the reported reason', async ({ page }) => {
  const api = await installApi(page);
  await page.goto('/');
  await page.getByLabel('Email', { exact: true }).fill(admin.email);
  await page.getByLabel('Password', { exact: true }).fill('abc12345');
  await page.getByRole('button', { name: 'Sign in to dashboard' }).click();
  await page.getByRole('button', { name: 'Operations' }).first().click();

  const panel = page.getByRole('article', { name: 'Reported content' });
  await expect(panel.getByText('2 reports: 2 × Personal information')).toBeVisible();
  await expect(panel.getByRole('combobox', { name: 'Reason' })).toHaveValue('personal_info');
  page.once('dialog', (dialog) => dialog.accept());
  await panel.getByRole('button', { name: 'Remove review' }).click();
  await expect(panel.getByText('The review was removed and its author notified.')).toBeVisible();
  await expect(panel.getByText('No reports here.')).toBeVisible();
  expect(api.moderationRequests()).toEqual(['DELETE /admin/reviews/review-1?reason=personal_info']);
});

test('admin sees flash sales, questions, returns and payouts', async ({ page }) => {
  await installApi(page);
  await page.goto('/');
  await page.getByLabel('Email', { exact: true }).fill(admin.email);
  await page.getByLabel('Password', { exact: true }).fill('abc12345');
  await page.getByRole('button', { name: 'Sign in to dashboard' }).click();
  await page.getByRole('button', { name: 'Operations' }).first().click();

  const panel = (name: string) => page.getByRole('article', { name, exact: true });
  await expect(panel('Flash sales')).toContainText('Desk Lamp');

  const questions = panel('Product questions');
  await expect(questions).toContainText('Does the lamp take a warm bulb?');
  await expect(questions).toContainText('Seller: Yes, any E27 bulb.');

  const returns = panel('Returns and exchanges');
  await expect(returns).toContainText('Order order-return-1 · ฿1,250.00');
  await expect(returns).toContainText('Lamp Shop · from Ada Buyer');
  await expect(returns).toContainText('Return parcel: Kerry KER-BACK-1');

  const payouts = panel('Seller payouts');
  await expect(payouts).toContainText('Available ฿1,250.50 · on hold ฿400.00');
  await expect(payouts).toContainText('Lamp Shop · ฿900.00');
  await expect(payouts).toContainText('Reference SCB-E2E-1');
});

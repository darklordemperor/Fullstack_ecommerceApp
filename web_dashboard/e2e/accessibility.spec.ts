import { expect, test, type Page } from '@playwright/test';

import { installApi } from './mock-api';

/**
 * Every interactive control needs an accessible name and every image a text
 * alternative, in light and dark mode. (Colour contrast is enforced by
 * tools/check-contrast.mjs.) The check reads the DOM: it accepts
 * aria-label(ledby), a <label>, visible text, title or an image's alt.
 */
async function unnamedControls(page: Page): Promise<string[]> {
  return page.evaluate(() => {
    const visible = (element: Element) => {
      const box = (element as HTMLElement).getBoundingClientRect();
      const style = getComputedStyle(element);
      return box.width > 0 && box.height > 0 && style.visibility !== 'hidden';
    };
    const nameOf = (element: Element): string => {
      const labelledBy = element.getAttribute('aria-labelledby');
      const fromIds = labelledBy
        ? labelledBy
            .split(/\s+/)
            .map((id) => document.getElementById(id)?.textContent ?? '')
            .join(' ')
        : '';
      const control = element as HTMLInputElement;
      const fromLabels = control.labels
        ? Array.from(control.labels)
            .map((label) => label.textContent ?? '')
            .join(' ')
        : '';
      const fromImages = Array.from(element.querySelectorAll('img[alt]'))
        .map((image) => image.getAttribute('alt') ?? '')
        .join(' ');
      return [
        element.getAttribute('aria-label') ?? '',
        fromIds,
        fromLabels,
        element.tagName === 'BUTTON' || element.tagName === 'A' ? (element.textContent ?? '') : '',
        fromImages,
        element.getAttribute('title') ?? '',
      ]
        .join(' ')
        .trim();
    };
    const problems: string[] = [];
    const controls = document.querySelectorAll(
      'button, a[href], input:not([type="hidden"]), select, textarea, [role="button"]',
    );
    for (const control of Array.from(controls)) {
      if (!visible(control) || nameOf(control)) continue;
      problems.push(control.outerHTML.slice(0, 160));
    }
    for (const image of Array.from(document.querySelectorAll('img'))) {
      if (visible(image) && !image.hasAttribute('alt')) {
        problems.push(image.outerHTML.slice(0, 160));
      }
    }
    return problems;
  });
}

for (const colorScheme of ['light', 'dark'] as const) {
  test(`login and dashboard controls are named (${colorScheme})`, async ({ page }) => {
    await page.emulateMedia({ colorScheme });
    await installApi(page);
    await page.goto('/');
    await expect(page.getByRole('button', { name: 'Sign in to dashboard' })).toBeVisible();
    expect(await unnamedControls(page), 'login').toEqual([]);

    await page.getByLabel('Email', { exact: true }).fill('admin@example.com');
    await page.getByLabel('Password', { exact: true }).fill('abc12345');
    await page.getByRole('button', { name: 'Sign in to dashboard' }).click();
    await expect(page.getByRole('heading', { name: 'Admin Dashboard' })).toBeVisible();
    for (const tab of ['Users', 'Products', /Orders & payments/, 'Sales', 'Operations']) {
      await page.getByRole('button', { name: tab }).first().click();
      expect(await unnamedControls(page), `dashboard tab ${String(tab)}`).toEqual([]);
    }
  });
}

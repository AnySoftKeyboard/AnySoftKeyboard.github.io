import { globSync } from 'node:fs';
import { expect, test } from '@playwright/test';

const routes = globSync('**/*.html', { cwd: '_site' })
  .map(file => '/' + file.replaceAll('\\', '/').replace(/index\.html$/, ''));

for (const route of routes) {
  test(`responsive, self-hosted content on ${route}`, async ({ page, baseURL }) => {
    const errors = [];
    await page.route('**/*', intercept => {
      const url = new URL(intercept.request().url());
      if (url.origin === new URL(baseURL).origin) return intercept.continue();
      errors.push(`Third-party request: ${url}`);
      return intercept.abort();
    });
    page.on('console', message => {
      if (message.type() === 'error') errors.push(message.text());
    });
    page.on('pageerror', error => errors.push(error.message));
    page.on('response', response => {
      if (response.status() >= 400) errors.push(response.url());
    });
    await page.setViewportSize({ width: 320, height: 700 });
    const response = await page.goto(route);
    expect(response.ok()).toBeTruthy();
    await page.evaluate(() => document.fonts.ready);
    expect(await page.evaluate(() => [...document.fonts].some(font =>
      font.family.includes('Plus Jakarta Sans') && font.status === 'loaded'
    ))).toBe(true);
    await expect(page.locator('main h1')).toBeVisible();
    const menu = page.locator('summary');
    await menu.focus();
    await page.keyboard.press('Enter');
    const download = page.locator('.menu-links a[href="/download/"]');
    await expect(download).toBeVisible();
    await page.keyboard.press('Enter');
    await expect(download).toBeHidden();

    for (const width of [320, 390, 768, 1024, 1440]) {
      await page.setViewportSize({ width, height: 844 });
      const overflow = await page.evaluate(() => document.documentElement.scrollWidth - innerWidth);
      expect(overflow, `overflow at ${width}px`).toBeLessThanOrEqual(0);
      await expect(menu).toBeVisible({ visible: width < 1024 });
    }
    expect(await page.evaluate(() => [...document.images].every(img => img.naturalWidth > 0))).toBeTruthy();
    expect(errors).toEqual([]);
  });
}

test('mobile menu and language index work without scripts', async ({ browser }) => {
  const page = await browser.newPage({ javaScriptEnabled: false, viewport: { width: 390, height: 844 } });
  await page.goto('/');
  await page.locator('summary').click();
  await page.locator('.menu-links a[href="/languages/"]').click();
  await page.getByRole('link', { name: 'U', exact: true }).click();
  await expect(page.locator('#letter-U')).toBeInViewport();
  await expect(page.getByRole('link', { name: 'Urdu on F-Droid' })).toHaveAttribute('href', /^https:\/\/f-droid\.org\//);
  await page.close();
});

test('language packs link to the verified editions', async ({ page }) => {
  await page.goto('/languages/');
  await expect(page.getByRole('link', { name: 'Hungarian on Google Play' }))
    .toHaveAttribute('href', 'https://play.google.com/store/apps/details?id=com.anysoftkeyboard.languagepack.hungarian_oss');
  await expect(page.getByRole('link', { name: 'Rusyn on Google Play' })).toHaveCount(0);
  await expect(page.getByRole('link', { name: 'Rusyn on F-Droid' })).toBeVisible();
});

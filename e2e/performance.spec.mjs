// Keeps the first visit from growing unnoticed. For times, see
// scripts/measure_page_load.mjs.
import { expect, test } from '@playwright/test';

test('the first visit downloads less than 3.6 MB', async ({ page }) => {
  await page.route((url) => url.hostname !== 'localhost', (route) => route.abort());
  await page.goto('/');
  await expect(page.getByRole('heading', { level: 1 })).toBeFocused();
  const files = await page.evaluate(() =>
    ['navigation', 'resource']
      .flatMap((type) => performance.getEntriesByType(type))
      .map(({ name, transferSize }) => ({ name, transferSize })),
  );
  const megabytes = files.reduce((sum, file) => sum + file.transferSize, 0) / 1e6;
  expect(files.length).toBeGreaterThan(10);
  expect(megabytes).toBeGreaterThan(2);
  expect(megabytes).toBeLessThan(3.6);
});

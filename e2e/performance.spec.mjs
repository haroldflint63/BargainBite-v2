// Keeps the first visit from growing unnoticed. For times, see
// scripts/measure_page_load.mjs.
import { expect, test } from '@playwright/test';

import { elsewhere } from './app.mjs';

// Safari needs a larger version of Flutter's drawing engine.
const most = { chromium: 3.6, webkit: 4.4 };

test('the first visit stays small', async ({ page, browserName }) => {
  await page.route(elsewhere, (route) => route.abort());
  await page.goto('/');
  await expect(page.getByRole('heading', { level: 1 })).toBeFocused();
  const files = await page.evaluate(() =>
    ['navigation', 'resource']
      .flatMap((type) => performance.getEntriesByType(type))
      .map(({ name, transferSize }) => ({ name, transferSize })),
  );
  // Photos of recipes follow after the page. Which ones, depends on the hour.
  const needed = files.filter(({ name }) => !name.includes('/assets/recipes/'));
  const megabytes = needed.reduce((sum, file) => sum + file.transferSize, 0) / 1e6;
  expect(files.length).toBeGreaterThan(10);
  expect(megabytes).toBeGreaterThan(2);
  expect(megabytes).toBeLessThan(most[browserName]);
});

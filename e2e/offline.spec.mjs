// Visits without a connection, and visits after a new release.
import { spawn } from 'node:child_process';
import { cpSync, mkdtempSync, readFileSync, rmSync, symlinkSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

import { test as base } from '@playwright/test';

import { elsewhere, expect, open, press } from './app.mjs';

const test = base.extend({
  /** The real page and worker, with a program that only says which release it is. */
  site: async ({}, use) => {
    const built = join(import.meta.dirname, '../bb_app/build/web');
    const folder = mkdtempSync(join(tmpdir(), 'bargainbyte-'));
    for (const part of ['assets', 'canvaskit']) symlinkSync(join(built, part), join(folder, part));
    cpSync(join(built, 'service_worker.js'), join(folder, 'service_worker.js'));
    const release = (name) => {
      const html = readFileSync(join(built, 'index.html'), 'utf8');
      writeFileSync(
        join(folder, 'index.html'),
        html.replace(/name="release" content="\w+"/, `name="release" content="${name}"`),
      );
      writeFileSync(
        join(folder, 'main.dart.js'),
        `document.title = '${name}'; dispatchEvent(new Event('flutter-first-frame'));`,
      );
    };
    release('one');
    const server = spawn(
      process.execPath,
      [join(import.meta.dirname, '../scripts/dev_server.mjs')],
      { env: { ...process.env, PORT: '0', WEB_DIR: folder } },
    );
    const address = await new Promise((resolve) => {
      server.stdout.once('data', (line) => resolve(`${line}`.trim()));
    });
    await use({ address, release });
    server.kill();
    rmSync(folder, { recursive: true });
  },
});

test.use({ serviceWorkers: 'allow' });

test.beforeEach(({ page }) => page.route(elsewhere, (route) => route.abort()));

/** The stores of the service worker, once they are complete. */
const stores = (page) =>
  page.evaluate(async () => {
    const { active } = await navigator.serviceWorker.ready;
    const names = await caches.keys();
    const complete = await caches.match('/');
    return active.state === 'activated' && complete ? names : 'not ready';
  });

/** What a visit leaves behind that ends before its store is complete. */
const endEarly = (page) =>
  page.evaluate(async () => {
    const [name] = await caches.keys();
    const store = await caches.open(name);
    await store.delete('/');
  });

test('after one visit, the app opens without a connection', async ({ page, context }) => {
  await open(page, '/');
  await expect.poll(() => stores(page)).toHaveLength(1);

  await context.setOffline(true);
  await open(page, '/plan');
  await expect(page.getByRole('heading', { level: 1 })).toHaveText('Meal plan');
  await open(page, '/map');
  // Routes need the campus file, which Home does not load.
  await press(page.getByRole('button', { name: /^The Arbor Grill, / }));
  await expect(page.getByRole('heading', { name: 'Walk from University Library' })).toBeVisible();
  await open(page, '/engineering');
  await expect(page.getByRole('heading', { level: 1 })).toHaveText('Under the hood');
});

test('the start page is stored after the files that the app starts with', async ({ page }) => {
  await page.goto('/', { waitUntil: 'commit' });
  const { needed, missing } = await page.evaluate(async () => {
    while (!(await caches.match('/'))) await new Promise((resolve) => setTimeout(resolve));
    const loaded = performance.getEntriesByType('resource').map(({ name }) => name);
    const needed = loaded.filter((url) => /canvaskit|FontManifest|fonts\//.test(url));
    const stored = await Promise.all(needed.map((url) => caches.match(url)));
    return { needed, missing: needed.filter((url, i) => !stored[i]) };
  });
  expect(needed.length).toBeGreaterThan(3);
  expect(missing).toEqual([]);
});

test('a new release shows on the next visit, also without a connection', async ({
  page,
  context,
  site,
}) => {
  await page.goto(site.address);
  await expect(page).toHaveTitle('one');
  await expect.poll(() => stores(page)).toEqual(['bargainbyte-one']);

  site.release('two');
  await page.goto(site.address);
  await expect(page).toHaveTitle('two');
  await expect.poll(() => stores(page)).toEqual(['bargainbyte-two']);

  await context.setOffline(true);
  await page.goto(site.address);
  await expect(page).toHaveTitle('two');
});

test('the next visit completes what a short one left', async ({ page, site }) => {
  await page.goto(site.address);
  await expect.poll(() => stores(page)).toEqual(['bargainbyte-one']);

  await endEarly(page);
  await page.goto(site.address);
  await expect.poll(() => stores(page)).toEqual(['bargainbyte-one']);

  // The files that are left must not be used for another release.
  await endEarly(page);
  site.release('two');
  await page.goto(site.address);
  await expect(page).toHaveTitle('two');
  await expect.poll(() => stores(page)).toEqual(['bargainbyte-two']);
});

test('a wrong address does not remove the store', async ({ page, site }) => {
  await page.goto(site.address);
  await expect.poll(() => stores(page)).toEqual(['bargainbyte-one']);

  const answer = await page.goto(`${site.address}/nothing.html`);
  expect(answer.status()).toBe(404);
  // The worker leaves the API alone, so this page changes nothing.
  await page.goto(`${site.address}/api/health`);
  expect(await page.evaluate(() => caches.keys())).toEqual(['bargainbyte-one']);
});

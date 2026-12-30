// Visits without a connection, and visits after a new release.
import { spawn } from 'node:child_process';
import { cpSync, mkdtempSync, readFileSync, rmSync, symlinkSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

import { test } from '@playwright/test';

import { expect, open } from './app.mjs';

test.use({ serviceWorkers: 'allow' });

test.beforeEach(({ page }) =>
  page.route((url) => url.hostname !== 'localhost', (route) => route.abort()),
);

/** The stores of the service worker, once the last visit has filled them. */
const stores = (page) =>
  page.evaluate(async () => {
    const { active } = await navigator.serviceWorker.ready;
    const names = await caches.keys();
    const full = (await caches.match('/')) && (await caches.match('main.dart.js'));
    return active.state === 'activated' && full ? names : 'not ready';
  });

test('after one visit, the app opens without a connection', async ({ page, context }) => {
  await open(page, '/');
  await expect.poll(() => stores(page)).toHaveLength(1);

  await context.setOffline(true);
  await open(page, '/plan');
  await expect(page.getByRole('heading', { level: 1 })).toHaveText('Meal plan');
  await open(page, '/map');
  // Routes need the campus file, which Home does not load.
  await page.getByRole('button', { name: /^The Arbor Grill, / }).click();
  await expect(page.getByRole('heading', { name: 'Walk from University Library' })).toBeVisible();
  await open(page, '/engineering');
  await expect(page.getByRole('heading', { level: 1 })).toHaveText('Under the hood');
});

test('a new release shows on the next visit, also without a connection', async ({ page, context }) => {
  const built = join(import.meta.dirname, '../bb_app/build/web');
  const site = mkdtempSync(join(tmpdir(), 'bargainbyte-'));
  for (const folder of ['assets', 'canvaskit']) symlinkSync(join(built, folder), join(site, folder));
  cpSync(join(built, 'service_worker.js'), join(site, 'service_worker.js'));
  /** The real page with a program that only says which release it is. */
  const release = (name) => {
    const html = readFileSync(join(built, 'index.html'), 'utf8');
    writeFileSync(
      join(site, 'index.html'),
      html.replace(/name="release" content="\w+"/, `name="release" content="${name}"`),
    );
    writeFileSync(
      join(site, 'main.dart.js'),
      `document.title = '${name}'; dispatchEvent(new Event('flutter-first-frame'));`,
    );
  };

  release('one');
  const server = spawn(process.execPath, [join(import.meta.dirname, '../scripts/dev_server.mjs')], {
    env: { ...process.env, PORT: '0', WEB_DIR: site },
  });
  try {
    const address = await new Promise((resolve) => {
      server.stdout.once('data', (line) => resolve(`${line}`.trim()));
    });
    await page.goto(address);
    await expect(page).toHaveTitle('one');
    await expect.poll(() => stores(page)).toEqual(['bargainbyte-one']);

    release('two');
    await page.goto(address);
    await expect(page).toHaveTitle('two');
    await expect.poll(() => stores(page)).toEqual(['bargainbyte-two']);

    await context.setOffline(true);
    await page.goto(address);
    await expect(page).toHaveTitle('two');
  } finally {
    server.kill();
    rmSync(site, { recursive: true });
  }
});

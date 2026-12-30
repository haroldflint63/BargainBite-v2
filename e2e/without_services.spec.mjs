// Every outside service is blocked in these tests. The app must say what is
// missing and keep working.
import { expect, notice, open, press, scrollTo, test, text, type } from './app.mjs';

test('weather, satellites and alerts are reported as missing', async ({ page }) => {
  await open(page, '/campus-intelligence');
  await expect(text(page, /Check weather\.gov for official alerts/)).toBeVisible();
  await expect(text(page, 'Sunlight data is not available right now.')).toBeVisible();
  await scrollTo(page.getByRole('img', { name: /^Map of plant life/ }));
});

test('the recipe search compares words, and says so', async ({ page }) => {
  await open(page, '/recipes');
  await type(page, 'Search by dish or ingredient', 'cold soup for a hot day');
  await expect(text(page, /^Search by meaning is not available right now/)).toBeVisible();
  await expect(page.getByRole('button', { name: /Gazpacho/ }).first()).toBeVisible();
});

test('walking routes work without a location', async ({ page }) => {
  await open(page, '/map');
  await page.getByRole('button', { name: 'Start routes from my location' }).click();
  await expect(notice(page, /^Your location is not available\./)).toBeVisible();
  await press(page.getByRole('button', { name: /^The Arbor Grill/ }).first());
  await expect(text(page, /^\d+ min/).first()).toBeVisible();
});

test('a location far from campus is not used', async ({ page, context }) => {
  await context.grantPermissions(['geolocation']);
  await context.setGeolocation({ latitude: 34.0522, longitude: -118.2437 });
  await open(page, '/map');
  await page.getByRole('button', { name: 'Start routes from my location' }).click();
  await expect(notice(page, /^You are not on campus right now\./)).toBeVisible();
});

test('the tour runs all its steps on the real code', async ({ page }) => {
  await open(page, '/demo');
  await press(page.getByRole('button', { name: 'Step through it myself' }));
  for (let step = 1; step <= 14; step++) {
    await expect(text(page, `Step ${step} of 14`)).toBeVisible();
    await expect(text(page, 'This step could not run.')).toBeHidden();
    if (step < 14) await press(page.getByRole('button', { name: 'Next' }));
  }
  await press(page.getByRole('button', { name: 'See all results' }));
  await expect(page).toHaveURL(/\/engineering$/);
});

test('the server says which services have a key', async ({ request, baseURL }) => {
  const health = await (await request.get('/api/health')).json();
  expect(health.status).toBe('ok');
  expect(Object.values(health.configured)).toEqual([false, false, false, false]);

  const ask = (headers) =>
    request.post('/api/ai/agent', { headers, data: { messages: [{ role: 'user', content: 'Hi' }] } });
  expect((await ask({ Origin: baseURL })).status()).toBe(503);
  expect((await ask({ Origin: 'https://example.com' })).status()).toBe(403);
});

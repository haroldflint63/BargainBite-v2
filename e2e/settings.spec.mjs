// What the profile keeps on this device.
import { expect, open, scrollTo, test } from './app.mjs';

const saved = (page) =>
  page.evaluate(() => JSON.parse(JSON.parse(localStorage.getItem('flutter.bargainbyte.v1'))));

test('the theme, the text size and the kitchen are kept', async ({ page }) => {
  await open(page, '/profile');
  await page.getByRole('switch', { name: 'Dark theme' }).click();
  await page.getByRole('button', { name: /^Text size/ }).click();
  await page.getByRole('menuitem', { name: '150%' }).or(page.getByRole('button', { name: '150%' })).click();
  await page.getByRole('button', { name: 'Air fryer' }).click();
  await expect.poll(() => saved(page)).toMatchObject({ dark: true, text_size: 1.5 });

  await page.reload();
  await expect(page.getByRole('switch', { name: 'Dark theme' })).toBeChecked();
  await expect(page.getByRole('button', { name: /^Text size 150%/ })).toBeVisible();
  await expect(page.getByRole('button', { name: 'Air fryer' })).toHaveAttribute('aria-pressed', 'true');
});

test('deleting everything leaves nothing behind', async ({ page }) => {
  await open(page, '/profile');
  await page.getByRole('button', { name: 'Vegan', exact: true }).click();
  await expect.poll(() => saved(page)).toMatchObject({ diet: 'vegan' });

  await (await scrollTo(page, page.getByRole('button', { name: 'Delete my data' }))).click();
  await page.getByRole('button', { name: 'Delete everything' }).click();
  await expect.poll(async () => (await saved(page))?.diet).not.toBe('vegan');

  await open(page, '/profile');
  await expect(page.getByRole('button', { name: 'Vegan', exact: true })).toHaveAttribute(
    'aria-pressed',
    'false',
  );
});

// What the profile keeps on this device.
import { expect, open, press, scrollTo, test } from './app.mjs';

const saved = (page) =>
  page.evaluate(() => JSON.parse(JSON.parse(localStorage.getItem('flutter.bargainbyte.v1'))));

test('the theme, the text size and the kitchen are kept', async ({ page }) => {
  await open(page, '/profile');
  await press(page.getByRole('switch', { name: 'Dark theme' }));
  await press(page.getByRole('button', { name: /^Text size/ }));
  await page.getByRole('menuitem', { name: '150%' }).or(page.getByRole('button', { name: '150%' })).click();
  const airFryer = page.getByRole('button', { name: 'Air fryer' });
  await press(airFryer);
  await expect.poll(() => saved(page)).toMatchObject({ dark: true, text_size: 1.5 });

  await page.reload();
  await expect(page.getByRole('switch', { name: 'Dark theme' })).toBeChecked();
  await expect(page.getByRole('button', { name: /^Text size 150%/ })).toBeVisible();
  await expect(await scrollTo(airFryer)).toHaveAttribute('aria-pressed', 'true');
});

test('deleting everything leaves nothing behind', async ({ page }) => {
  await open(page, '/profile');
  await press(page.getByRole('button', { name: 'Vegan', exact: true }));
  await expect.poll(() => saved(page)).toMatchObject({ diet: 'vegan' });

  await press(page.getByRole('button', { name: 'Delete my data' }));
  await page.getByRole('button', { name: 'Delete everything' }).click();
  await expect.poll(async () => (await saved(page))?.diet).not.toBe('vegan');

  await open(page, '/profile');
  await expect(page.getByRole('button', { name: 'Vegan', exact: true })).toHaveAttribute(
    'aria-pressed',
    'false',
  );
});

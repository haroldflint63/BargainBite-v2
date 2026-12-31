// Moving around without a mouse, and where a screen reader is after each move.
import { checkAccess, expect, open, press, test } from './app.mjs';

test('the first Tab offers to skip the menu', async ({ page, isMobile }) => {
  test.skip(isMobile, 'phones have no side menu');
  await open(page, '/recipes');
  await page.keyboard.press('Tab');
  await expect(page.getByRole('button', { name: 'Skip to content' })).toBeFocused();
  await page.keyboard.press('Enter');
  await expect(page.getByRole('heading', { level: 1 })).toBeFocused();
  await page.keyboard.press('Tab');
  await expect(page.getByRole('tab', { name: 'Discover' })).toBeFocused();
});

test('Ctrl+K goes to the question field', async ({ page, isMobile }) => {
  test.skip(isMobile, 'needs a keyboard');
  await open(page, '/');
  await page.keyboard.press('Control+k');
  await expect(page).toHaveURL(/\/ask$/);
  await expect(page.getByRole('textbox')).toBeFocused();
});

test('an opened page is read from its title', async ({ page }) => {
  await open(page, '/');
  await page.getByRole('navigation').getByRole('button', { name: 'Recipes' }).click();
  const title = page.getByRole('heading', { level: 1 });
  await expect(title).toHaveText('Recipes');
  await expect(title).toBeFocused();
  await expect(
    page.getByRole('navigation').getByRole('button', { name: 'Recipes' }),
  ).toHaveAttribute('aria-current', 'page');
});

test('Back returns to the recipe that was opened', async ({ page }) => {
  await open(page, '/recipes');
  const card = page.getByRole('button', { name: /^Overnight Protein Oats/ }).first();
  await press(card);
  await expect(page.getByRole('heading', { level: 1 })).toBeFocused();
  await expect(page).toHaveURL(/\/recipes\/r_overnight_oats$/);
  await page.goBack();
  await expect(card).toBeFocused();
});

const panels = [
  ['/plan', 'Add class', 'Add a class'],
  ['/savings', 'Log a meal', 'Log a meal'],
  ['/recipes/pantry', 'Add from a photo or barcode', 'Add food'],
  ['/recipes', 'Equipment', 'What can you use?'],
  ['/deals', /^Banana/, 'Banana'],
  ['/map', /layers/i, 'Map layers'],
  ['/recipes/r_overnight_oats', 'Ask about this recipe', 'Ask the AI chef'],
  ['/', 'Why recommended? Overnight Protein Oats', 'Why Overnight Protein Oats?'],
];

for (const [address, button, title] of panels) {
  test(`the panel "${title}" is named, passes axe and gives the focus back`, async ({ page }) => {
    await open(page, address);
    const opener = page.getByRole('button', { name: button }).first();
    await press(opener);
    const panel = page.getByRole('dialog', { name: title });
    await expect(panel).toBeVisible();
    // On its title, or in its first field.
    await expect(panel.locator(':focus')).toHaveCount(1);
    await checkAccess(page, { panel: true });

    await page.keyboard.press('Escape');
    await expect(panel).toBeHidden();
    await expect(opener).toBeFocused();
  });
}

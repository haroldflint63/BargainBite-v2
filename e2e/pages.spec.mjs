// Every address opens its own page, and axe finds nothing on it.
import { checkAccess, expect, open, test } from './app.mjs';

const pages = [
  ['/', 'BargainByte: food and budget planning for CSUN students', 'Good morning'],
  ['/deals', 'Deals | BargainByte', 'Deals'],
  ['/ask', 'Ask AI | BargainByte', 'Ask BargainByte'],
  ['/map', 'Map | BargainByte', 'Places to eat'],
  ['/plan', 'Meal plan | BargainByte', 'Meal plan'],
  ['/recipes', 'Recipes | BargainByte', 'Recipes'],
  ['/recipes/watch', 'Watch and cook | BargainByte', 'Recipes'],
  ['/recipes/pantry', 'My pantry | BargainByte', 'Recipes'],
  ['/recipes/budget', 'Budget meals | BargainByte', 'Recipes'],
  ['/recipes/saved', 'Saved | BargainByte', 'Recipes'],
  ['/recipes/chef', 'AI chef | BargainByte', 'Recipes'],
  ['/recipes/r_overnight_oats', 'Overnight Protein Oats | BargainByte', 'Overnight Protein Oats'],
  ['/savings', 'Savings | BargainByte', 'Savings'],
  ['/campus-intelligence', 'Campus Intelligence | BargainByte', 'Campus Intelligence'],
  ['/profile', 'Profile | BargainByte', 'Profile'],
  ['/demo', 'AI tour | BargainByte', 'Explore BargainByte AI'],
  ['/engineering', 'Under the hood | BargainByte', 'Under the hood'],
  ['/engineering/satellite-lab', 'Satellite lab | BargainByte', 'Satellite lab'],
];

for (const [address, title, heading] of pages) {
  test(`${address} opens and passes axe`, async ({ page }) => {
    await open(page, address);
    await expect(page).toHaveTitle(title);
    await expect(page.getByRole('heading', { level: 1 })).toHaveText([heading]);
    await checkAccess(page);
    // Still, now that everything has loaded.
    await expect(page.getByRole('heading', { level: 1 })).toBeFocused();
  });
}

test('an unknown address opens Home', async ({ page }) => {
  await open(page, '/no-such-page');
  await expect(page.getByRole('heading', { level: 1 })).toHaveText('Good morning');
});

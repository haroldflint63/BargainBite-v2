// Finding a recipe, opening it from a link, cooking it and shopping for it.
import { expect, open, press, scrollTo, test, text, type } from './app.mjs';

const oats = 'Overnight Protein Oats';

test('search and filters narrow the list, and Back returns to it', async ({ page }) => {
  await open(page, '/recipes');
  await expect(text(page, '100 recipes')).toBeVisible();

  await press(page.getByRole('button', { name: 'Under $2', exact: true }));
  await type(page, 'Search by dish or ingredient', 'oats');
  await expect(text(page, '100 recipes')).toBeHidden();
  // Matches show at once. They move when the ranking is there, half a second later.
  await expect(text(page, /only compared words/)).toBeVisible();

  await press(page.getByRole('button', { name: new RegExp(`^${oats}`) }).first());
  await expect(page).toHaveURL(/\/recipes\/r_overnight_oats$/);
  await expect(page.getByRole('heading', { level: 1 })).toHaveText(oats);

  await page.goBack();
  await expect(page).toHaveURL(/\/recipes$/);
  // The list is where it was, so on a phone the filters are further up.
  const filter = page.getByRole('button', { name: 'Under $2', exact: true });
  await expect(await scrollTo(filter, { above: true })).toHaveAttribute('aria-pressed', 'true');
});

test('a recipe can be saved, and stays saved', async ({ page }) => {
  await open(page, '/recipes/r_overnight_oats');
  await press(page.getByRole('button', { name: `Save ${oats}` }));
  await expect(page.getByRole('button', { name: `Remove ${oats} from saved recipes` })).toBeVisible();

  await open(page, '/recipes/saved');
  await expect(page.getByRole('button', { name: new RegExp(`^${oats}`) })).toBeVisible();
});

test('the cooking page goes through every step', async ({ page }) => {
  await open(page, '/recipes/r_overnight_oats');
  await press(page.getByRole('button', { name: 'Start cooking' }));
  await expect(page).toHaveURL(/\/recipes\/r_overnight_oats\/cook$/);
  await expect(page.getByRole('heading', { name: 'Gather your ingredients' })).toBeVisible();

  await press(page.getByRole('button', { name: 'Start step 1' }));
  for (let step = 1; step < 5; step++) {
    await expect(text(page, `Step ${step} of 5`)).toBeVisible();
    await press(page.getByRole('button', { name: 'Next step' }));
  }
  await expect(text(page, 'Step 5 of 5')).toBeVisible();
  await press(page.getByRole('button', { name: 'Finish' }));
  await expect(page.getByRole('heading', { name: 'Ready to eat' })).toBeVisible();
});

test('a budget plan keeps to the budget, and its grocery list is kept', async ({ page }) => {
  await open(page, '/recipes/budget');
  await press(page.getByRole('button', { name: 'Make a plan' }));
  const result = page.getByRole('heading', { name: /^\d+ meals for \$/ });
  await expect(result).toBeVisible();
  const [, meals, dollars] = (await result.textContent()).match(/^(\d+) meals for \$([\d.]+)$/);
  expect(Number(meals)).toBe(15);
  expect(Number(dollars)).toBeLessThanOrEqual(60);

  await press(page.getByRole('button', { name: 'Add to my grocery list' }));
  await page.goto('/recipes/pantry');
  await scrollTo(text(page, /^About \$[\d.]+ left to buy$/));
});

test('each recipe has its own page for search engines', async ({ request }) => {
  const html = await (await request.get('/recipes/r_overnight_oats')).text();
  expect(html).toContain(`<title>${oats} | BargainByte</title>`);
  expect(html).toContain('/recipes/r_overnight_oats"');
  const [, json] = html.match(/<script type="application\/ld\+json">(.*?)<\/script>/s);
  expect(JSON.parse(json)).toMatchObject({ '@type': 'Recipe', name: oats });

  const map = await (await request.get('/sitemap.xml')).text();
  expect(map.match(/\/recipes\/\w+<\/loc>/g)).toHaveLength(100);
});

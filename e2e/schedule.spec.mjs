// Adding a class by hand and through the assistant.
import { call, expect, imitateModel, open, scrollTo, test, text, type } from './app.mjs';

test('a class is added, survives a reload and can be removed', async ({ page }) => {
  await open(page, '/plan');
  await page.getByRole('button', { name: 'Add class' }).click();
  await type(page, 'Course number', 'COMP 490');
  await page.getByRole('button', { name: 'Fri', exact: true }).click();
  await page.getByRole('button', { name: 'Save class' }).click();

  const friday = page.getByRole('button', { name: /^Friday.*COMP 490/s });
  await scrollTo(page, friday);
  await page.reload();
  await scrollTo(page, friday);

  await friday.click();
  await page.getByRole('button', { name: 'Remove COMP 490' }).click();
  await page.getByRole('button', { name: 'Remove', exact: true }).click();
  await expect(friday).toBeHidden();
});

test('the assistant proposes a class, and only Confirm adds it', async ({ page }) => {
  const asked = await imitateModel(
    page,
    call('propose_add_class', {
      label: 'COMP 380',
      day: 'Tuesday',
      start_hour: 14,
      end_hour: 16,
      building: 'jacaranda',
    }),
    { content: 'Here is COMP 380 for Tuesday from 2 PM to 4 PM. Confirm to add it.' },
  );
  const confirm = page.getByRole('button', { name: 'Confirm' });
  const tuesday = page.getByRole('button', { name: /^Tuesday.*COMP 380/s });

  await open(page, '/ask');
  await page.getByRole('button', { name: /^Add COMP 380/ }).click();
  await expect(text(page, 'AI answer. Prices and numbers checked.')).toBeVisible();
  await expect(confirm).toBeVisible();
  expect(asked).toHaveLength(2);

  await open(page, '/plan');
  await scrollTo(page, page.getByRole('button', { name: /^Tuesday/ }));
  await expect(tuesday).toBeHidden();

  asked.length = 0;
  await open(page, '/ask');
  await page.getByRole('button', { name: /^Add COMP 380/ }).click();
  await confirm.click();
  await open(page, '/plan');
  await scrollTo(page, tuesday);
});

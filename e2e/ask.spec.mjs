// The assistant without a working AI service, and with questions that never
// reach it.
import { expect, imitateModel, open, press, test, text, type } from './app.mjs';

test('without the AI service, the app answers from its own data and says so', async ({ page }) => {
  await open(page, '/ask');
  await press(page.getByRole('button', { name: 'What should I eat right now?' }));
  await expect(text(page, /^From the app, not AI\./)).toBeVisible();
  await expect(page.getByRole('heading', { level: 1 })).toHaveText('Ask BargainByte');
  await expect(page.getByRole('heading', { level: 2 })).toHaveText('What should I eat right now?');
});

test('an emergency gets a fixed reply, and no AI service is asked', async ({ page }) => {
  const asked = [];
  page.on('request', (request) => {
    if (request.url().includes('/api/ai/')) asked.push(request.url());
  });
  await open(page, '/ask');
  await type(page, 'Ask about food or your week', 'my throat is closing after eating peanuts');
  await page.keyboard.press('Enter');
  await expect(text(page, 'Fixed reply, not AI.')).toBeVisible();
  await expect(text(page, /911/)).toBeVisible();
  expect(asked).toEqual([]);
});

test('a price that no tool gave is not shown', async ({ page }) => {
  const asked = await imitateModel(page, { content: 'Try the $1.23 lobster roll.' });
  await open(page, '/ask');
  await press(page.getByRole('button', { name: 'What can I eat for under $5?' }));
  await expect(text(page, /^From the app, not AI\./)).toBeVisible();
  await expect(text(page, /lobster/)).toBeHidden();
  // The answer, and one request to correct it.
  expect(asked).toHaveLength(2);
});

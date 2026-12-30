// What every browser test starts with: a fixed Monday morning, no other site,
// and a page that must not throw an error.
import { AxeBuilder } from '@axe-core/playwright';
import { test as base, expect } from '@playwright/test';

export { expect };

/** What the app logs about services that these tests keep away from it. */
const blocked = /^\[\w+\] |^ClientException: Failed to fetch|service worker/;

export const test = base.extend({
  page: async ({ page }, use) => {
    const errors = [];
    page.on('pageerror', (error) => errors.push(error.message));
    page.on('console', (message) => {
      // Flutter prints an error in a widget. It does not throw it. Chrome does
      // the same when the security policy in vercel.json blocks something.
      const wrong = /exception|Content Security Policy/i;
      if (wrong.test(message.text()) && !blocked.test(message.text())) {
        errors.push(message.text());
      }
    });
    await page.clock.setFixedTime(new Date('2026-09-14T10:00:00-07:00'));
    await page.route(
      (url) => url.hostname !== 'localhost',
      (route) => route.abort(),
    );
    // These ask the university and NOAA from the server.
    await page.route('**/api/campus/**', (route) => route.fulfill({ status: 503 }));
    await use(page);
    expect(errors, 'errors in the page').toEqual([]);
  },
});

/** Opens an address and waits until a screen reader is on its title. */
export async function open(page, address) {
  await page.goto(address);
  await expect(page.getByRole('heading', { level: 1 })).toBeFocused();
}

/** Types into a field like a person does. */
export async function type(page, field, text) {
  await page.getByRole('textbox', { name: field }).click();
  await page.keyboard.type(text);
}

/**
 * What the page says. Not all of [page], because an announcement for screen
 * readers repeats the text for a moment.
 */
export const text = (page, words) => page.getByRole('main').getByText(words);

/** The short message at the bottom of the window. */
export const notice = (page, words) => page.getByRole('group', { name: words });

/** Scrolls down until [target] shows. Flutter builds what is near the window. */
export async function scrollTo(page, target) {
  await expect(async () => {
    if (await target.isVisible()) return;
    const { width, height } = page.viewportSize();
    await page.mouse.move(width * 0.6, height / 2);
    await page.mouse.wheel(0, height / 2);
    await expect(target).toBeVisible({ timeout: 300 });
  }).toPass();
  return target;
}

/**
 * Plays the part of the AI service: it gives [messages] one after the other.
 * Returns the questions that reached it.
 */
export async function imitateModel(page, ...messages) {
  const asked = [];
  await page.route('**/api/ai/agent', (route) => {
    const message = messages[Math.min(asked.length, messages.length - 1)];
    asked.push(route.request().postDataJSON());
    return route.fulfill({
      json: { choices: [{ message: { role: 'assistant', ...message } }] },
    });
  });
  return asked;
}

/** A message in which the model calls one tool. */
export const call = (name, args) => ({
  content: '',
  tool_calls: [
    { id: 'call_1', type: 'function', function: { name, arguments: JSON.stringify(args) } },
  ],
});

/** Fails on anything that axe finds. */
export async function checkAccess(page, { panel = false } = {}) {
  const rules = {
    'meta-viewport': { enabled: false }, // Flutter's. Profile has a text size.
    region: { enabled: !panel }, // Flutter's backdrop is not in a landmark.
  };
  const { violations } = await new AxeBuilder({ page }).options({ rules }).analyze();
  expect(violations.map(({ id, nodes }) => `${id}: ${nodes[0].html}`)).toEqual([]);
}

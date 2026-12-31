// What every browser test starts with: a fixed Monday morning, no other site,
// and a page that must not throw an error.
import { AxeBuilder } from '@axe-core/playwright';
import { test as base, expect } from '@playwright/test';

export { expect };

/** What the app logs about services that these tests keep away from it. */
const blocked = /^\[\w+\] |^ClientException: (Failed to fetch|Load failed)|service worker/;

/** Another computer. A blob: address is a file that the page itself holds. */
export const elsewhere = (url) => url.hostname !== 'localhost' && url.protocol !== 'blob:';

/** What Flutter reads to know the system. Playwright's phones give the computer's. */
const systems = { phone: 'Linux armv81', iphone: 'iPhone' };

export const test = base.extend({
  page: async ({ page }, use, { project }) => {
    if (project.name in systems) {
      await page.addInitScript((system) => {
        Object.defineProperty(navigator, 'platform', { get: () => system });
      }, systems[project.name]);
    }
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
    await page.route(elsewhere, (route) => route.abort());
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

/**
 * Types into a field. After a click, Flutter connects the field with its next
 * frame, and what was typed before that is lost. Until then, the field has
 * autocomplete turned off.
 */
export async function type(page, field, text) {
  const box = page.getByRole('textbox', { name: field });
  await press(box);
  await expect(box).toHaveAttribute('autocomplete', 'on');
  await page.keyboard.type(text);
  await expect(box).toHaveValue(text);
}

/**
 * What the page says. Not all of [page], because an announcement for screen
 * readers repeats the text for a moment.
 */
export const text = (page, words) => page.getByRole('main').getByText(words);

/** The short message at the bottom of the window. */
export const notice = (page, words) => page.getByRole('group', { name: words });

/** Turns the mouse wheel. Playwright cannot do that on its iPhone. */
const turnWheel = (page, event) =>
  page.evaluate((event) => {
    const wheel = new WheelEvent('wheel', { bubbles: true, ...event });
    document.querySelector('flutter-view').dispatchEvent(wheel);
  }, event);

/**
 * Scrolls like a person until all of [target] shows. Flutter builds only what
 * is near the window, so a test has to say when it is [above]. When a browser
 * scrolls to something by itself, Flutter turns that into a jump of most of a
 * page.
 */
export async function scrollTo(target, { above = false } = {}) {
  const page = target.page();
  const { width, height } = page.viewportSize();
  const shows = (timeout) => expect(target).toBeInViewport({ ratio: 0.95, timeout });
  let sideways = true;
  await expect(async () => {
    if (await shows(300).then(() => true, () => false)) return;
    const box = (await target.count()) ? await target.boundingBox() : null;
    const x = box ? box.x + box.width / 2 : width / 2;
    const y = box ? box.y + box.height / 2 : above ? 0 : height;
    sideways = !sideways;
    await turnWheel(
      page,
      sideways
        ? { clientX: width / 2, clientY: y, deltaX: x - width / 2 }
        : { clientX: width / 2, clientY: height / 2, deltaY: y - height / 2 },
    );
    await shows(500);
  }).toPass({ intervals: [50] });
  return target;
}

/** Selects [target], also when it is further down. */
export const press = async (target) => (await scrollTo(target)).click();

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

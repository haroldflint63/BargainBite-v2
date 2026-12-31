import assert from 'node:assert/strict';
import { afterEach, test } from 'node:test';

import { decode, GET, parseDining } from '../api/campus/[resource].mjs';

const realFetch = globalThis.fetch;
afterEach(() => {
  globalThis.fetch = realFetch;
});

const item = (name, status, menu = '') => `
<li id="x" class="kgo-list-item kgo-status-list-item">
  <a href="${menu}"><div class="kgo-title kgo-text">${name}</div>
  <div class="kgo-status-row"><span><strong>${status}</strong></span></div></a></li>`;

const get = (path) => GET(new Request(`https://app.test${path}`));

test('decode removes tags and entities', () => {
  assert.equal(decode('<b>G&#039;mos</b> &amp;&nbsp; co &#x1F600;'), "G'mos & co 😀");
});

test('dining reads names, status and menu links', () => {
  const menu = 'https://dineoncampus.com/csun/whats-on-the-menu/g-mos/2026-12-30/dinner';
  assert.deepEqual(
    parseDining(`<ul>${item('G&#039;mos', 'Open', menu)}${item('Pueblo', 'Closed')}${item('Karne', 'Hours vary')}</ul>`),
    [
      { name: "G'mos", open: true, status: 'Open', menu_url: menu },
      { name: 'Pueblo', open: false, status: 'Closed', menu_url: null },
      { name: 'Karne', open: null, status: 'Hours vary', menu_url: null },
    ],
  );
});

test('dining is cached, and a changed page is an error', async () => {
  globalThis.fetch = async () => new Response(item('Pueblo', 'Closed'));
  const good = await get('/api/campus/dining');
  assert.equal(good.status, 200);
  assert.match(good.headers.get('cache-control'), /s-maxage=600/);
  assert.equal((await good.json()).venues.length, 1);

  globalThis.fetch = async () => new Response('<html>New design</html>');
  const changed = await get('/api/campus/dining');
  assert.equal(changed.status, 502);
  assert.equal(changed.headers.get('cache-control'), 'no-store');
});

test('unknown campus resources are 404', async () => {
  assert.equal((await get('/api/campus/secrets')).status, 404);
});

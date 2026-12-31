import assert from 'node:assert/strict';
import { afterEach, beforeEach, mock, test } from 'node:test';

import { Breaker, VisitorLimit } from '../api/_guard.mjs';
import { breaker, POST } from '../api/ai/[provider].mjs';
import { GET as health } from '../api/health.mjs';

const refused = (status, retryAfter) =>
  new Response('{}', {
    status,
    headers: retryAfter ? { 'retry-after': `${retryAfter}` } : {},
  });

test('a visitor may send 120 requests a minute, and others are not affected', () => {
  const limit = new VisitorLimit();
  for (let i = 0; i < 120; i++) assert.equal(limit.wait('a', 100_000), 0);
  assert.equal(limit.wait('a', 130_000), 30_000);
  assert.equal(limit.wait('b', 130_000), 0);
  assert.equal(limit.wait('a', 160_000), 0, 'a new minute');
});

test('a service is paused after three failures in a row', () => {
  const b = new Breaker();
  b.record('x', refused(500), 0);
  b.record('x', refused(502), 0);
  assert.equal(b.wait('x', 0), 0);
  b.record('x', new Response('{}'), 0);
  b.record('x', refused(500), 0);
  assert.equal(b.wait('x', 0), 0, 'a good answer starts the count again');
  b.record('x', refused(500), 0);
  b.record('x', refused(500), 0);
  assert.equal(b.wait('x', 0), 30_000);
  assert.equal(b.wait('y', 0), 0);
  assert.equal(b.wait('x', 30_000), 0);
  b.record('x', refused(500), 30_000);
  assert.equal(b.wait('x', 30_000), 30_000, 'one more failure is enough');
});

test('a busy service is left alone for as long as it asks, up to 10 minutes', () => {
  const b = new Breaker();
  b.record('x', refused(429, 12), 0);
  assert.equal(b.wait('x', 0), 12_000);
  b.record('x', refused(429, 86_400), 0);
  assert.equal(b.wait('x', 0), 600_000);
});

test('a rejected request is not a failure of the service', () => {
  const b = new Breaker();
  for (let i = 0; i < 5; i++) b.record('x', refused(400), 0);
  assert.equal(b.wait('x', 0), 0);
});

const realFetch = globalThis.fetch;
let lines;
beforeEach(() => {
  breaker.reset();
  lines = [];
  mock.method(console, 'log', (line) => lines.push(line));
  process.env.GROQ_API_KEY = 'test-groq';
});
afterEach(() => {
  mock.restoreAll();
  globalThis.fetch = realFetch;
  delete process.env.GROQ_API_KEY;
});

const ask = (content, address = '203.0.113.7') =>
  POST(
    new Request('https://app.test/api/ai/agent', {
      method: 'POST',
      headers: { origin: 'https://app.test', host: 'app.test', 'x-real-ip': address },
      body: JSON.stringify({ messages: [{ role: 'user', content }] }),
    }),
  );

test('the assistant skips a model that has reached its limit', async () => {
  const asked = [];
  globalThis.fetch = async (_, init) => {
    const { model } = JSON.parse(init.body);
    asked.push(model);
    return model === 'openai/gpt-oss-120b' ? refused(429, 60) : Response.json({});
  };
  assert.equal((await ask('hi')).status, 200);
  assert.equal((await ask('hi')).status, 200);
  assert.deepEqual(asked, [
    'openai/gpt-oss-120b',
    'openai/gpt-oss-20b',
    'openai/gpt-oss-20b',
  ]);
});

test('when every model is paused, the app hears when to come back', async () => {
  globalThis.fetch = async () => refused(429, 60);
  assert.equal((await ask('hi')).status, 429);
  globalThis.fetch = async () => assert.fail('must not call a paused service');
  const response = await ask('hi');
  assert.equal(response.status, 503);
  assert.deepEqual(await response.json(), { error: 'provider_paused' });
  assert.ok(Number(response.headers.get('retry-after')) > 50);
});

test('one address cannot use up the quota', async () => {
  globalThis.fetch = async () => Response.json({});
  let last;
  for (let i = 0; i < 121; i++) last = await ask('hi', '203.0.113.99');
  assert.equal(last.status, 429);
  assert.ok(Number(last.headers.get('retry-after')) > 0);
  assert.equal((await ask('hi', '203.0.113.100')).status, 200);
});

test('logs are JSON without the question, the address or a key', async () => {
  globalThis.fetch = async () => Response.json({ secret: 'answer' });
  await ask('my private question', '203.0.113.42');
  assert.equal(lines.length, 1);
  const { ms, ...line } = JSON.parse(lines[0]);
  assert.ok(ms >= 0);
  assert.deepEqual(line, {
    event: 'provider_call',
    service: 'openai/gpt-oss-120b',
    status: 200,
  });
});

test('health says what is set up, without calling anyone or showing a key', async () => {
  globalThis.fetch = async () => assert.fail('must not call a service');
  delete process.env.PINECONE_API_KEY;
  const response = health();
  assert.equal(response.headers.get('cache-control'), 'no-store');
  const text = await response.text();
  assert.doesNotMatch(text, /test-groq/);
  const { status, configured } = JSON.parse(text);
  assert.equal(status, 'ok');
  assert.equal(configured.assistant, true);
  assert.equal(configured.recipe_search, false);
});

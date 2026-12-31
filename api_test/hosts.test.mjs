// The API and the pages must work the same on every host.
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { afterEach, beforeEach, mock, test } from 'node:test';
import vm from 'node:vm';

import { route } from '../api/_routes.mjs';
import { breaker } from '../api/ai/[provider].mjs';
import { handler, toRequest } from '../infra/aws/lambda.mjs';

const read = (path) => readFileSync(new URL(`../${path}`, import.meta.url), 'utf8');

const realFetch = globalThis.fetch;
beforeEach(() => {
  breaker.reset();
  mock.method(console, 'log', () => {});
});
afterEach(() => {
  mock.restoreAll();
  globalThis.fetch = realFetch;
  delete process.env.GROQ_API_KEY;
});

const get = (path, method = 'GET') => route(new Request(`https://app.test${path}`, { method }));

test('unknown addresses and methods are refused', async () => {
  assert.equal((await get('/api/health')).status, 200);
  assert.equal((await get('/api/health/more')).status, 404);
  assert.equal((await get('/api/_guard.mjs')).status, 404);
  assert.equal((await get('/api/ai/agent')).status, 405);
  assert.equal((await get('/api/campus/dining', 'POST')).status, 405);
});

test('the privacy page names every service that the browser may contact', () => {
  const names = {
    '*.open-meteo.com': 'Open-Meteo',
    '*.supabase.co': 'Supabase',
    'api.weather.gov': 'National Weather Service',
    'basemap.nationalmap.gov': 'U.S. Geological Survey',
    'celestrak.org': 'CelesTrak',
    'fonts.gstatic.com': 'Google',
    'gibs.earthdata.nasa.gov': 'NASA',
    'images.unsplash.com': 'Unsplash',
    'img.youtube.com': 'YouTube',
    'tile.openstreetmap.org': 'OpenStreetMap',
    'world.openfoodfacts.org': 'Open Food Facts',
    'www.themealdb.com': 'TheMealDB',
    'www.youtube-nocookie.com': 'YouTube',
  };
  const headers = JSON.parse(read('bb_app/web/vercel.json')).headers.flatMap((rule) => rule.headers);
  const policy = headers.find(({ key }) => key === 'Content-Security-Policy').value;
  const hosts = [...new Set(policy.match(/(?<=https:\/\/)[^\s;]+/g))].sort();
  assert.deepEqual(hosts, Object.keys(names).sort());
  const page = read('docs/privacy.md');
  for (const host of hosts) assert.ok(page.includes(names[host]), `docs/privacy.md: ${host}`);
});

// What API Gateway sends after infra/aws/pages.js.tftpl has run.
const event = (path, body, more = {}) => ({
  rawPath: path,
  headers: {
    origin: 'https://site.test',
    host: 'abc.execute-api.us-west-2.amazonaws.com',
    'x-forwarded-host': 'site.test',
    'x-visitor-address': '203.0.113.5',
    'content-type': 'application/json',
  },
  requestContext: { http: { method: body === undefined ? 'GET' : 'POST' } },
  body,
  ...more,
});

test('Lambda answers like the other hosts', async () => {
  const health = await handler(event('/api/health'));
  assert.equal(health.statusCode, 200);
  assert.equal(JSON.parse(health.body).status, 'ok');

  process.env.GROQ_API_KEY = 'test';
  globalThis.fetch = async () => Response.json({ choices: [] });
  const body = JSON.stringify({ messages: [{ role: 'user', content: 'hi' }] });
  const answer = await handler(event('/api/ai/agent', body));
  assert.equal(answer.statusCode, 200);
  assert.deepEqual(JSON.parse(answer.body), { choices: [] });

  const forged = event('/api/ai/agent', body);
  forged.headers.origin = 'https://evil.test';
  assert.equal((await handler(forged)).statusCode, 403);
});

test('Lambda passes on photos and the visitor\'s address', async () => {
  const photo = Buffer.from([0, 255, 128, 7]);
  const request = toRequest(
    event('/api/ai/ocr', photo.toString('base64'), { isBase64Encoded: true }),
  );
  assert.deepEqual(Buffer.from(await request.arrayBuffer()), photo);
  assert.equal(request.headers.get('x-real-ip'), '203.0.113.5');
});

test('CloudFront opens the same pages as Vercel', () => {
  const ids = Object.keys(JSON.parse(read('api/_recipe_docs.json')));
  const code = read('infra/aws/pages.js.tftpl').replace('${recipes}', JSON.stringify(ids));
  assert.doesNotMatch(code, /\$\{/);
  // The limit for a CloudFront function.
  assert.ok(Buffer.byteLength(code) < 10 * 1024);
  const context = vm.createContext({});
  vm.runInContext(code, context);
  const open = (uri) => {
    const request = { uri, headers: { host: { value: 'site.test' } } };
    return context.handler({ request, viewer: { ip: '203.0.113.5' } });
  };

  const { rewrites } = JSON.parse(read('bb_app/web/vercel.json'));
  const pages = rewrites.flatMap(({ source }) => {
    const names = source.match(/\((.+)\)$/)?.[1].split('|');
    if (names) return names.map((name) => `/${name}`);
    return source === '/recipes/:open*'
      ? ['/recipes', '/recipes/budget', `/recipes/${ids[0]}/cook`]
      : [source];
  });
  assert.ok(pages.length > 10);
  for (const page of ['/', ...pages]) assert.equal(open(page).uri, '/index.html', page);

  assert.equal(open(`/recipes/${ids[0]}`).uri, `/recipes/${ids[0]}/index.html`);
  assert.equal(open('/main.dart.js').uri, '/main.dart.js');
  const api = open('/api/ai/agent');
  assert.equal(api.uri, '/api/ai/agent');
  assert.equal(api.headers['x-forwarded-host'].value, 'site.test');
  assert.equal(api.headers['x-visitor-address'].value, '203.0.113.5');
});

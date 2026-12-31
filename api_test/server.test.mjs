// The server that runs the built site locally and in the container.
import assert from 'node:assert/strict';
import { spawn } from 'node:child_process';
import {
  copyFileSync,
  mkdirSync,
  mkdtempSync,
  readFileSync,
  rmSync,
  writeFileSync,
} from 'node:fs';
import { request } from 'node:http';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { after, before, test } from 'node:test';
import { fileURLToPath } from 'node:url';

const web = mkdtempSync(join(tmpdir(), 'bargainbyte-'));
const script = fileURLToPath(new URL('../scripts/dev_server.mjs', import.meta.url));
let server;
let address;

before(async () => {
  writeFileSync(join(web, 'index.html'), 'the app');
  writeFileSync(join(web, 'main.dart.js'), 'let a = 1;\n'.repeat(500));
  mkdirSync(join(web, 'recipes/oats'), { recursive: true });
  writeFileSync(join(web, 'recipes/oats/index.html'), 'the recipe');
  copyFileSync(
    fileURLToPath(new URL('../bb_app/web/vercel.json', import.meta.url)),
    join(web, 'vercel.json'),
  );
  server = spawn(process.execPath, [script], { env: { ...process.env, WEB_DIR: web, PORT: '0' } });
  address = await new Promise((resolve) => {
    server.stdout.once('data', (line) => resolve(`${line}`.trim()));
  });
});

after(() => {
  server.kill();
  rmSync(web, { recursive: true });
});

const text = async (path) => (await fetch(address + path)).text();

test('an address without a file opens the app, and a recipe its own page', async () => {
  assert.equal(await text('/plan'), 'the app');
  assert.equal(await text('/recipes/oats'), 'the recipe');
  assert.equal((await fetch(`${address}/missing.js`)).status, 404);
});

test('pages have the security headers of the live site', async () => {
  const { headers } = await fetch(`${address}/plan`);
  assert.equal(headers.get('x-content-type-options'), 'nosniff');
  const policy = headers.get('content-security-policy');
  const allowed = (kind) => policy.split('; ').find((rule) => rule.startsWith(`${kind} `));
  assert.match(allowed('frame-ancestors'), /'none'/);
  // Neither any script nor any address: that would make the policy useless.
  assert.doesNotMatch(allowed('script-src'), /'unsafe-(inline|eval)'|https:/);
  assert.doesNotMatch(allowed('connect-src'), / (https:|\*)( |$)/);

  // A new build names its own scripts. Nobody should have to restart for that.
  const settings = join(web, 'vercel.json');
  const built = readFileSync(settings, 'utf8').replace('script-src', "script-src 'sha256-new'");
  writeFileSync(settings, built);
  const next = await fetch(`${address}/plan`);
  assert.match(next.headers.get('content-security-policy'), /'sha256-new'/);
});

test('files are compressed for browsers that ask for it', async () => {
  const length = (encoding) =>
    new Promise((resolve) => {
      const headers = { 'accept-encoding': encoding };
      request(`${address}/main.dart.js`, { headers }, (response) => {
        let bytes = 0;
        response.on('data', (chunk) => (bytes += chunk.length));
        response.on('end', () => resolve(bytes));
      }).end();
    });
  assert.equal(await length('identity'), 5500);
  assert.ok((await length('gzip, br')) < 100);
  assert.ok((await length('gzip, deflate')) < 200);
  assert.equal((await text('/main.dart.js')).length, 5500);
});

test('a file the browser has is not sent again until it changes', async () => {
  const etag = (await fetch(`${address}/main.dart.js`)).headers.get('etag');
  const again = () => fetch(`${address}/main.dart.js`, { headers: { 'if-none-match': etag } });
  assert.equal((await again()).status, 304);
  writeFileSync(join(web, 'main.dart.js'), 'let b = 2;\n');
  assert.equal((await again()).status, 200);
});

test('the app from "flutter run" may use the API, and other sites may not', async () => {
  const ask = (origin, method = 'POST') =>
    fetch(`${address}/api/ai/other`, { method, headers: { origin } });
  const allowed = ({ headers }) => headers.get('access-control-allow-origin');

  const local = 'http://localhost:5555';
  const before = await ask(local, 'OPTIONS');
  assert.deepEqual([before.status, allowed(before)], [204, local]);
  const answer = await ask(local);
  assert.deepEqual([answer.status, allowed(answer)], [404, local]);

  for (const origin of ['https://other.test', 'http://localhost.other.test', 'null']) {
    const refused = await ask(origin);
    assert.deepEqual([refused.status, allowed(refused)], [403, null], origin);
  }
});

test('nothing outside the site can be read', async () => {
  // fetch would tidy these paths up.
  const status = (path) =>
    new Promise((resolve) => {
      const { hostname, port } = new URL(address);
      request({ hostname, port, path }, (response) => resolve(response.statusCode)).end();
    });
  for (const path of ['/../../../etc/hosts.txt', '/%2e%2e/%2e%2e/package.json', '/..%2f..%2fpackage.json']) {
    assert.equal(await status(path), 404, path);
  }
});

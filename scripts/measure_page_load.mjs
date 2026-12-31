// Measures how long the built site takes to show Home, on a desktop and on a
// slow phone, both imitated on this computer.
//
//   ./scripts/build_web.sh && node scripts/measure_page_load.mjs
//
// Only the site's own files load. Weather, photos and other services are left
// out, because their speed says nothing about this code.
import { spawn } from 'node:child_process';
import { writeFileSync } from 'node:fs';
import { createServer, request } from 'node:http';
import { cpus } from 'node:os';
import { setTimeout as sleep } from 'node:timers/promises';
import { fileURLToPath } from 'node:url';

import { chromium } from '@playwright/test';

const runs = 5;
const file = (path) => fileURLToPath(new URL(path, import.meta.url));

const profiles = {
  desktop: {
    label: 'Desktop, no limits',
    viewport: { width: 1280, height: 800 },
    slowdown: 1,
    delay: 0,
    bytesPerSecond: Infinity,
  },
  // The connection that Lighthouse calls "slow 4G".
  phone: {
    label: 'Phone: processor 4 times slower, 1.6 Mbit/s, 150 ms delay',
    viewport: { width: 390, height: 844 },
    slowdown: 4,
    delay: 150,
    bytesPerSecond: 1.6e6 / 8,
  },
};

const server = spawn(process.execPath, [file('dev_server.mjs')], {
  env: { ...process.env, PORT: '0' },
});
process.on('exit', () => server.kill());
const site = await new Promise((resolve) => {
  server.stdout.once('data', (line) => resolve(new URL(`${line}`.trim())));
});

// All requests go through this connection. Chrome's own limits would leave out
// the service worker, which downloads most of the files.
let profile = profiles.desktop;
let bytes = 0;
let free = 0; // When the connection has sent what it was given.
const connection = createServer(async ({ url: path, headers }, response) => {
  await sleep(profile.delay);
  if (path.startsWith('/api/')) {
    response.writeHead(503).end();
    return;
  }
  const { hostname, port } = site;
  request({ hostname, port, path, headers }, async (answer) => {
    response.writeHead(answer.statusCode, answer.headers);
    for await (const chunk of answer) {
      for (let at = 0; at < chunk.length; at += 8192) {
        const part = chunk.subarray(at, at + 8192);
        bytes += part.length;
        free = Math.max(Date.now(), free) + (part.length / profile.bytesPerSecond) * 1000;
        if (free > Date.now() + 1) await sleep(free - Date.now());
        response.write(part);
      }
    }
    response.end();
  }).end();
});
await new Promise((resolve) => connection.listen(0, '127.0.0.1', resolve));
const address = `http://localhost:${connection.address().port}`;

const browser = await chromium.launch({
  channel: process.env.CI ? undefined : 'chrome',
  args: ['--host-resolver-rules=MAP * ~NOTFOUND, EXCLUDE localhost'],
});

/** Opens Home and returns when it showed and what was downloaded for it. */
async function visit(visitor) {
  const page = await visitor.newPage();
  await page.addInitScript(() => {
    addEventListener('flutter-first-frame', () => (window.shown = performance.now()));
  });
  const devtools = await visitor.newCDPSession(page);
  await devtools.send('Emulation.setCPUThrottlingRate', { rate: profile.slowdown });
  bytes = 0;
  await page.goto(address, { waitUntil: 'commit' });
  await page.waitForFunction(() => window.shown, null, { timeout: 120_000 });
  const times = await page.evaluate(() => ({
    first_paint_ms: performance.getEntriesByName('first-contentful-paint')[0].startTime,
    home_shown_ms: window.shown,
  }));
  const kilobytes = bytes / 1024;
  // Until the rest of the page and the service worker have their files.
  for (let before = -1; before !== bytes; await sleep(1500)) before = bytes;
  await page.close();
  return { ...times, kilobytes };
}

async function visitTwice() {
  const visitor = await browser.newContext({ viewport: profile.viewport });
  const visits = [await visit(visitor), await visit(visitor)];
  await visitor.close();
  return visits;
}

/** The middle of each number, and the slowest time. */
function summary(visits) {
  const sorted = (name) => visits.map((visit) => visit[name]).sort((a, b) => a - b);
  const middle = (name) => Math.round(sorted(name)[Math.floor(runs / 2)]);
  return {
    first_paint_ms: middle('first_paint_ms'),
    home_shown_ms: middle('home_shown_ms'),
    slowest_ms: Math.round(sorted('home_shown_ms').at(-1)),
    kilobytes: middle('kilobytes'),
  };
}

// The server compresses each file once. That must not count.
await visitTwice();

const results = {};
for (const name of Object.keys(profiles)) {
  profile = profiles[name];
  const visits = [];
  for (let run = 0; run < runs; run++) visits.push(await visitTwice());
  results[name] = {
    label: profile.label,
    first_visit: summary(visits.map(([first]) => first)),
    second_visit: summary(visits.map(([, second]) => second)),
  };
  console.log(results[name]);
}

const report = {
  data: 'The built site on this computer. Only its own files, no outside services',
  date: new Date().toISOString().slice(0, 10),
  computer: `${cpus()[0].model}, Chrome ${browser.version()}`,
  runs,
  results,
};
writeFileSync(
  file('../bb_app/evals/results/page_load.json'),
  `${JSON.stringify(report, null, 2)}\n`,
);
process.exit();

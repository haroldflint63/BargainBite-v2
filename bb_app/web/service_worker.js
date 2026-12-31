// Opens the app without a connection, and quickly with one.
//
// Each release has its own worker and its own store. The page names its release
// (tools/recipes/pages.py writes it). A page of another release gets its files
// from the server, so two releases never mix.
const release = new URL(location).searchParams.get('release');
const store = `bargainbyte-${release}`;

const first = [
  // Chrome compiles a program ahead when it is stored during the installation.
  // The browser has just loaded it, so it is not downloaded again.
  'main.dart.js',
  // What pages read that the visitor may not have opened yet.
  'assets/assets/campus/campus.json',
  'assets/assets/campus/ndvi.json',
  'assets/assets/campus/ndvi.png',
  'assets/assets/campus/orbits.json',
  'assets/evals/results/agent.json',
  'assets/evals/results/budget.json',
  'assets/evals/results/guardrails.json',
  'assets/evals/results/page_load.json',
  'assets/evals/results/ranking.json',
  'assets/evals/results/search.json',
];

/** How long the server may take before a stored page is shown, in ms. */
const patience = 4000;

self.addEventListener('install', (event) => {
  self.skipWaiting();
  event.waitUntil(caches.open(store).then((cache) => cache.addAll(first)));
});

self.addEventListener('activate', (event) => event.waitUntil(takeOver()));

/** Removes the files of other releases, and of Flutter's own worker. */
async function takeOver() {
  const others = (await caches.keys()).filter((name) => name !== store);
  await Promise.all(others.map((name) => caches.delete(name)));
  await self.clients.claim();
}

self.addEventListener('fetch', (event) => {
  const { request } = event;
  const { origin, pathname } = new URL(request.url);
  if (request.method !== 'GET' || origin !== location.origin || pathname.startsWith('/api/')) return;
  event.respondWith(request.mode === 'navigate' ? page(request) : file(event));
});

/** Pages come from the server, because a new release starts with them. */
async function page(request) {
  const answer = fetch(request);
  // Every address opens the same app.
  const kept = await caches.match('/');
  if (!kept) return answer;

  const late = new Promise((resolve) => setTimeout(resolve, patience));
  const fresh = await Promise.race([answer.catch(() => undefined), late]);
  if (!fresh || fresh.status >= 500) return kept;

  const html = await fresh.clone().text();
  if (!html.includes(`name="release" content="${release}"`)) await caches.delete(store);
  return fresh;
}

/** Other files come from the store. New ones are kept for the next time. */
async function file(event) {
  const kept = await caches.match(event.request);
  if (kept) return kept;
  const fresh = await fetch(event.request);
  if (fresh.status === 200 && (await caches.has(store))) {
    const copy = fresh.clone();
    event.waitUntil(caches.open(store).then((cache) => cache.put(event.request, copy)));
  }
  return fresh;
}

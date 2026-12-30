// Serves the built web app and the API together, like Vercel does.
//
//   ./scripts/build_web.sh && node scripts/dev_server.mjs
//
// Reads provider keys from .env. PORT, HOST and WEB_DIR can be overridden.
import { existsSync, readFileSync, statSync } from 'node:fs';
import { createServer } from 'node:http';
import { extname, join, normalize } from 'node:path';
import { fileURLToPath } from 'node:url';

import { route } from '../api/_routes.mjs';

const root = fileURLToPath(new URL('..', import.meta.url));
const web = process.env.WEB_DIR ?? join(root, 'bb_app/build/web');
const port = Number(process.env.PORT ?? 8080);
const host = process.env.HOST ?? '127.0.0.1';

const envFile = join(root, '.env');
if (existsSync(envFile)) {
  for (const line of readFileSync(envFile, 'utf8').split('\n')) {
    const match = line.match(/^([A-Z_]+)=(.+)$/);
    if (match) process.env[match[1]] ??= match[2];
  }
}

const types = {
  '.html': 'text/html',
  '.js': 'text/javascript',
  '.json': 'application/json',
  '.jpg': 'image/jpeg',
  '.png': 'image/png',
  '.webp': 'image/webp',
  '.txt': 'text/plain',
  '.wasm': 'application/wasm',
  '.xml': 'application/xml',
};

async function api(request, response) {
  const chunks = [];
  for await (const chunk of request) chunks.push(chunk);
  const hasBody = !['GET', 'HEAD'].includes(request.method);
  const result = await route(
    new Request(`http://${request.headers.host}${request.url}`, {
      method: request.method,
      headers: { ...request.headers, 'x-real-ip': request.socket.remoteAddress },
      body: hasBody ? Buffer.concat(chunks) : undefined,
    }),
  );
  response.writeHead(result.status, Object.fromEntries(result.headers));
  response.end(await result.text());
}

// A page of the app gets its own index.html if it has one, like a recipe, and
// the main one otherwise. web/vercel.json does the same.
function page(pathname, response) {
  const path = normalize(decodeURIComponent(pathname));
  const own = join(web, path, 'index.html');
  const file =
    extname(path) !== '' ? join(web, path) : existsSync(own) ? own : join(web, 'index.html');
  if (!file.startsWith(web) || !existsSync(file) || !statSync(file).isFile()) {
    response.writeHead(404).end();
    return;
  }
  response.writeHead(200, {
    'content-type': types[extname(file)] ?? 'application/octet-stream',
    'cache-control': 'no-store',
  });
  response.end(readFileSync(file));
}

const server = createServer(async (request, response) => {
  try {
    const { pathname } = new URL(request.url, 'http://localhost');
    await (pathname.startsWith('/api/') ? api(request, response) : page(pathname, response));
  } catch (error) {
    console.error(error.message);
    if (!response.headersSent) response.writeHead(500);
    response.end();
  }
});

server.listen(port, host, () => console.log(`http://localhost:${port}`));

// Containers are stopped with SIGTERM. Finish open requests, then leave.
process.on('SIGTERM', () => server.close());

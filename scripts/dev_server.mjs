// Serves the built web app and the AI proxy together, like Vercel does.
//
//   ./scripts/build_web.sh && node scripts/dev_server.mjs
//
// Reads provider keys from .env. PORT and WEB_DIR can be overridden.
import { existsSync, readFileSync, statSync } from 'node:fs';
import { createServer } from 'node:http';
import { extname, join, normalize } from 'node:path';
import { fileURLToPath } from 'node:url';

import { POST } from '../api/ai/[provider].mjs';
import { GET } from '../api/campus/[resource].mjs';

const root = fileURLToPath(new URL('..', import.meta.url));
const web = process.env.WEB_DIR ?? join(root, 'bb_app/build/web');
const port = Number(process.env.PORT ?? 8080);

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

async function api(request, path) {
  const chunks = [];
  for await (const chunk of request) chunks.push(chunk);
  return POST(
    new Request(`http://${request.headers.host}${path}`, {
      method: 'POST',
      headers: request.headers,
      body: Buffer.concat(chunks),
    }),
  );
}

const campus = (request, path) =>
  path.startsWith('/api/campus/')
    ? GET(new Request(`http://${request.headers.host}${path}`))
    : new Response(null, { status: 405 });

createServer(async (request, response) => {
  try {
    const { pathname } = new URL(request.url, 'http://localhost');
    if (pathname.startsWith('/api/')) {
      const handler = { GET: campus, POST: api }[request.method];
      if (!handler) return response.writeHead(405).end();
      const result = await handler(request, pathname);
      console.log(pathname, result.status);
      response.writeHead(result.status, Object.fromEntries(result.headers));
      return response.end(await result.text());
    }
    // A page of the app gets its own index.html if it has one, like a recipe,
    // and the main one otherwise. web/vercel.json does the same.
    const path = normalize(decodeURIComponent(pathname));
    const own = join(web, path, 'index.html');
    const file =
      extname(path) !== '' ? join(web, path) : existsSync(own) ? own : join(web, 'index.html');
    if (!file.startsWith(web) || !existsSync(file) || !statSync(file).isFile()) {
      return response.writeHead(404).end();
    }
    response.writeHead(200, {
      'content-type': types[extname(file)] ?? 'application/octet-stream',
      'cache-control': 'no-store',
    });
    response.end(readFileSync(file));
  } catch (error) {
    console.error(error.message);
    if (!response.headersSent) response.writeHead(500);
    response.end();
  }
}).listen(port, '127.0.0.1', () => console.log(`http://localhost:${port}`));

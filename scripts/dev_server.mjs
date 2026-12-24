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
  '.png': 'image/png',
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

createServer(async (request, response) => {
  try {
    const { pathname } = new URL(request.url, 'http://localhost');
    if (pathname.startsWith('/api/')) {
      if (request.method !== 'POST') return response.writeHead(405).end();
      const result = await api(request, pathname);
      console.log(pathname, result.status);
      response.writeHead(result.status, { 'content-type': 'application/json' });
      return response.end(await result.text());
    }
    const path = decodeURIComponent(pathname);
    const file = join(web, normalize(path === '/' ? '/index.html' : path));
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

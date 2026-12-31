// Serves the built web app and the API together, like Vercel does.
//
//   ./scripts/build_web.sh && node scripts/dev_server.mjs
//
// Reads provider keys from .env. PORT, HOST and WEB_DIR can be overridden.
import { existsSync, readFileSync, statSync } from 'node:fs';
import { createServer } from 'node:http';
import { extname, join, normalize } from 'node:path';
import { fileURLToPath } from 'node:url';
import { brotliCompressSync, constants, gzipSync } from 'node:zlib';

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

/**
 * The same security headers as on Vercel, so that the browser tests notice when
 * one of them blocks something. Read each time, because they name the scripts
 * of one build.
 */
function securityHeaders() {
  const settings = join(web, 'vercel.json');
  if (!existsSync(settings)) return {};
  const { headers } = JSON.parse(readFileSync(settings, 'utf8'));
  return Object.fromEntries(
    headers.flatMap((rule) => rule.headers).map(({ key, value }) => [key, value]),
  );
}

const types = {
  '.html': 'text/html',
  '.js': 'text/javascript',
  '.json': 'application/json',
  '.jpg': 'image/jpeg',
  '.png': 'image/png',
  '.webp': 'image/webp',
  '.ttf': 'font/ttf',
  '.txt': 'text/plain',
  '.wasm': 'application/wasm',
  '.xml': 'application/xml',
};
const small = new Set(['.jpg', '.png', '.webp']); // Compressed already.

const packers = {
  br: (data) => brotliCompressSync(data, { params: { [constants.BROTLI_PARAM_QUALITY]: 4 } }),
  gzip: gzipSync, // Safari asks for br only over https.
};
const packed = new Map();

/** The file as Vercel would send it. Each version is compressed once. */
function pack(file, tag, encoding) {
  const key = `${encoding} ${file}`;
  if (packed.get(key)?.tag !== tag) {
    packed.set(key, { tag, body: packers[encoding](readFileSync(file)) });
  }
  return packed.get(key).body;
}

/**
 * The page that calls, if it is the app from "flutter run", which has a port of
 * its own. Only this server lets another address in: Vercel's never does.
 */
function appOnAnotherPort({ origin, host }) {
  const page = URL.canParse(origin) ? new URL(origin) : null;
  return page?.hostname === 'localhost' && page.host !== host ? page : null;
}

async function api(request, response) {
  const other = appOnAnotherPort(request.headers);
  const allow = other && {
    'access-control-allow-origin': other.origin,
    'access-control-allow-headers': 'content-type',
  };
  if (other && request.method === 'OPTIONS') {
    response.writeHead(204, allow).end();
    return;
  }
  const chunks = [];
  for await (const chunk of request) chunks.push(chunk);
  const hasBody = !['GET', 'HEAD'].includes(request.method);
  const result = await route(
    new Request(`http://${request.headers.host}${request.url}`, {
      method: request.method,
      headers: {
        ...request.headers,
        'x-real-ip': request.socket.remoteAddress,
        ...(other && { 'x-forwarded-host': other.host }),
      },
      body: hasBody ? Buffer.concat(chunks) : undefined,
    }),
  );
  response.writeHead(result.status, { ...Object.fromEntries(result.headers), ...allow });
  response.end(await result.text());
}

// A page of the app gets its own index.html if it has one, like a recipe, and
// the main one otherwise. web/vercel.json does the same.
function page(pathname, request, response) {
  const path = normalize(decodeURIComponent(pathname));
  const own = join(web, path, 'index.html');
  const file =
    extname(path) !== '' ? join(web, path) : existsSync(own) ? own : join(web, 'index.html');
  const found = file.startsWith(web) ? statSync(file, { throwIfNoEntry: false }) : undefined;
  if (!found?.isFile()) {
    response.writeHead(404, { 'content-type': 'text/plain' }).end('Not found');
    return;
  }
  // The browser asks each time, and gets the file only if it is a new one.
  const tag = `"${found.size}-${found.mtimeMs}"`;
  const headers = {
    ...securityHeaders(),
    'cache-control': 'public, max-age=0, must-revalidate',
    etag: tag,
    vary: 'accept-encoding',
  };
  if (request.headers['if-none-match'] === tag) {
    response.writeHead(304, headers).end();
    return;
  }
  const kind = extname(file);
  headers['content-type'] = types[kind] ?? 'application/octet-stream';
  const accepted = request.headers['accept-encoding'] ?? '';
  const encoding = !small.has(kind) && Object.keys(packers).find((name) => accepted.includes(name));
  if (encoding) headers['content-encoding'] = encoding;
  response.writeHead(200, headers);
  response.end(encoding ? pack(file, tag, encoding) : readFileSync(file));
}

const server = createServer(async (request, response) => {
  try {
    const { pathname } = new URL(request.url, 'http://localhost');
    await (pathname.startsWith('/api/') ? api(request, response) : page(pathname, request, response));
  } catch (error) {
    console.error(error.message);
    if (!response.headersSent) response.writeHead(500);
    response.end();
  }
});

server.listen(port, host, () => console.log(`http://localhost:${server.address().port}`));

// Containers are stopped with SIGTERM. Finish open requests, then leave.
process.on('SIGTERM', () => server.close());

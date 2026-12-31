// The API's addresses, for hosts that do not work them out from file names as
// Vercel does: the local server, the container and AWS Lambda.
import { POST as ai } from './ai/[provider].mjs';
import { GET as campus } from './campus/[resource].mjs';
import { GET as health } from './health.mjs';

const routes = [
  ['GET', /^\/api\/health$/, health],
  ['GET', /^\/api\/campus\/[^/]+$/, campus],
  ['POST', /^\/api\/ai\/[^/]+$/, ai],
];

/** Answers a request to /api. */
export async function route(request) {
  const { pathname } = new URL(request.url);
  const known = routes.filter(([, pattern]) => pattern.test(pathname));
  const found = known.find(([method]) => method === request.method);
  if (found) return found[2](request);
  return Response.json(
    { error: known.length > 0 ? 'method_not_allowed' : 'not_found' },
    { status: known.length > 0 ? 405 : 404 },
  );
}

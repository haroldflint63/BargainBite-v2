// Read-only campus data that a browser cannot fetch itself, because the source
// sends no CORS headers. Responses are cached at the edge, so many students
// cause few requests to CSUN.

import { log } from '../_guard.mjs';

const DINING_URL =
  'https://m.csun.edu/student_redesigned_2024/mobile_redesign_student_2024/_/id_dining';
const MAX_HTML_BYTES = 2 * 1024 * 1024;

const entities = { amp: '&', quot: '"', apos: "'", lt: '<', gt: '>', nbsp: ' ' };

export const decode = (text) =>
  text
    .replace(/<[^>]*>/g, '')
    .replace(/&(#x?[0-9a-f]+|\w+);/gi, (whole, code) => {
      if (code[0] !== '#') return entities[code] ?? whole;
      const number = /^#x/i.test(code)
        ? parseInt(code.slice(2), 16)
        : Number(code.slice(1));
      return number > 0 && number <= 0x10ffff ? String.fromCodePoint(number) : '';
    })
    .replace(/\s+/g, ' ')
    .trim();

/** Reads the venue list from the CSUN app's dining page. */
export function parseDining(html) {
  const venues = [];
  for (const item of html.split(/<li\b/).slice(1)) {
    if (!item.includes('kgo-status-list-item')) continue;
    const name = item.match(/class="kgo-title[^"]*"[^>]*>([\s\S]*?)<\/div>/)?.[1];
    const row = item.match(/class="kgo-status-row"[^>]*>([\s\S]*?)<\/div>/)?.[1];
    if (!name || !row) continue;
    const status = decode(row);
    const open = /^open\b/i.test(status)
      ? true
      : /^closed\b/i.test(status)
        ? false
        : null;
    const menu = item.match(/href="(https:\/\/dineoncampus\.com\/csun\/[^"]+)"/)?.[1];
    venues.push({
      name: decode(name).slice(0, 80),
      open,
      status: status.slice(0, 120),
      menu_url: menu ? decode(menu) : null,
    });
  }
  return venues;
}

const json = (body, status, cache) =>
  Response.json(body, { status, headers: { 'Cache-Control': cache } });

async function dining() {
  try {
    const upstream = await fetch(DINING_URL, {
      headers: { 'User-Agent': 'BargainByte/3.0 (student project)' },
      signal: AbortSignal.timeout(8_000),
    });
    if (!upstream.ok) throw new Error(`status ${upstream.status}`);
    const venues = parseDining((await upstream.text()).slice(0, MAX_HTML_BYTES));
    // An empty list means the page changed, not that nothing exists.
    if (venues.length === 0) throw new Error('no venues found');
    return json(
      { source: DINING_URL, checked_at: new Date().toISOString(), venues },
      200,
      'public, s-maxage=600, stale-while-revalidate=600',
    );
  } catch (error) {
    log({ event: 'source_failed', source: 'dining', reason: error.message });
    return json({ error: 'source_unavailable' }, 502, 'no-store');
  }
}

export async function GET(request) {
  const name = new URL(request.url, 'http://localhost').pathname
    .split('/')
    .filter(Boolean)
    .pop();
  return name === 'dining'
    ? dining()
    : json({ error: 'unknown_resource' }, 404, 'no-store');
}

import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { test } from 'node:test';

import index from '../api/_recipe_index.mjs';
import { docsHash, EMBED_MODEL, nearest, validQuery } from '../api/_search.mjs';
import { POST } from '../api/ai/[provider].mjs';

const docs = JSON.parse(
  readFileSync(new URL('../api/_recipe_docs.json', import.meta.url), 'utf8'),
);

test('the index matches the recipes', () => {
  assert.equal(index.docs, docsHash(docs), 'run tools/search/build_index.mjs');
  assert.equal(index.model, EMBED_MODEL);
  assert.deepEqual(index.ids, Object.keys(docs));
  assert.equal(
    Buffer.from(index.vectors, 'base64').length,
    index.ids.length * index.dims,
  );
});

test('a recipe is closest to its own vector', () => {
  const all = Buffer.from(index.vectors, 'base64');
  const own = [...new Int8Array(all.buffer, all.byteOffset + 5 * index.dims, index.dims)];
  const [first, second] = nearest(own, index);
  assert.equal(first.id, index.ids[5]);
  assert.ok(first.score > 0.999 && second.score < first.score);
});

test('queries are checked', () => {
  assert.ok(validQuery({ query: 'warm dinner' }));
  for (const query of ['', '  ', 5, null, 'x'.repeat(301)]) {
    assert.ok(!validQuery({ query }));
  }
  assert.ok(!validQuery(null));
});

test('search answers with ids, and hides provider errors', async () => {
  const request = () =>
    new Request('https://app.test/api/ai/semantic', {
      method: 'POST',
      headers: { origin: 'https://app.test', host: 'app.test' },
      body: JSON.stringify({ query: 'warm dinner' }),
    });
  const realFetch = globalThis.fetch;
  process.env.PINECONE_API_KEY = 'test';
  try {
    globalThis.fetch = async () =>
      Response.json({ data: [{ values: Array(index.dims).fill(1) }] });
    const good = await POST(request());
    assert.equal(good.status, 200);
    assert.equal((await good.json()).results.length, index.ids.length);
    globalThis.fetch = async () =>
      Response.json({ data: [{ values: Array(index.dims / 2).fill(1) }] });
    assert.equal((await POST(request())).status, 502, 'wrong vector length');
    globalThis.fetch = async () => new Response('secret detail', { status: 429 });
    const bad = await POST(request());
    assert.equal(bad.status, 502);
    assert.ok(!(await bad.text()).includes('secret'));
  } finally {
    globalThis.fetch = realFetch;
    delete process.env.PINECONE_API_KEY;
  }
});

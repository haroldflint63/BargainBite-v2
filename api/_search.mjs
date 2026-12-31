// Search by meaning. The recipe vectors are made ahead of time and ship with
// the function, so a search needs one short call to turn the question into a
// vector. With 100 recipes, comparing it to all of them takes well under a
// millisecond, so there is no vector database.
import { createHash } from 'node:crypto';

// Chosen by comparing models: see bb_app/evals/results/embedding_models.json.
export const EMBED_MODEL = 'llama-text-embed-v2';
export const EMBED_DIMS = 1024;
const MAX_QUERY = 300;

export const docsHash = (docs) =>
  createHash('sha256').update(JSON.stringify(docs)).digest('hex').slice(0, 16);

export async function embed(texts, inputType, key, timeoutMs = 6_000) {
  const response = await fetch('https://api.pinecone.io/embed', {
    method: 'POST',
    headers: {
      'Api-Key': key,
      'X-Pinecone-API-Version': '2025-04',
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({
      model: EMBED_MODEL,
      inputs: texts.map((text) => ({ text })),
      parameters: { input_type: inputType, truncate: 'END', dimension: EMBED_DIMS },
    }),
    signal: AbortSignal.timeout(timeoutMs),
  });
  if (!response.ok) throw new Error(`embed_${response.status}`);
  const vectors = (await response.json()).data.map((d) => d.values);
  // Older API versions ignore `dimension`, and wrong lengths rank at random.
  if (vectors.some((v) => v.length !== EMBED_DIMS)) throw new Error('embed_dims');
  return vectors;
}

export const validQuery = (body) =>
  typeof body?.query === 'string' &&
  body.query.trim().length > 0 &&
  body.query.length <= MAX_QUERY;

/** Every document as `{id, score}`, closest first. */
export function nearest(query, index) {
  const all = Buffer.from(index.vectors, 'base64');
  const vectors = new Int8Array(all.buffer, all.byteOffset, all.length);
  const length = Math.hypot(...query);
  return index.ids
    .map((id, i) => {
      let dot = 0;
      let square = 0;
      for (let d = 0; d < index.dims; d++) {
        const v = vectors[i * index.dims + d];
        dot += v * query[d];
        square += v * v;
      }
      return { id, score: dot / (Math.sqrt(square) * length) };
    })
    .sort((a, b) => b.score - a.score);
}

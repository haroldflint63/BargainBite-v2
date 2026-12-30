// Compares embedding models for the recipe search, on the requests in
// bb_app/evals/search_queries.dart. Costs a few API calls, so CI does not run it.
//
//   node tools/search/compare_models.mjs
//
// Reads PINECONE_API_KEY and COHERE_API_KEY from .env.
import { readFileSync, writeFileSync } from 'node:fs';

const at = (path) => new URL(`../../${path}`, import.meta.url);
const settings = readFileSync(at('.env'), 'utf8');
const key = (name) =>
  process.env[name] ?? settings.match(new RegExp(`^${name}=["']?([^"'\\s]+)`, 'm'))?.[1];

const docs = JSON.parse(readFileSync(at('api/_recipe_docs.json'), 'utf8'));
const ids = Object.keys(docs);

const source = readFileSync(at('bb_app/evals/search_queries.dart'), 'utf8').replace(/\/\/.*$/gm, '');
const queries = [...source.matchAll(/^ {2}(?:'([^']+)'|"([^"]+)"): \{([^}]*)\}/gm)].map(
  ([, single, double, answers]) => ({
    text: single ?? double,
    right: new Set([...answers.matchAll(/'(\w+)'/g)].map((match) => match[1])),
  }),
);
const unknown = queries.flatMap(({ right }) => [...right].filter((id) => !docs[id]));
if (queries.length !== 40 || unknown.length > 0) {
  throw new Error(`Read ${queries.length} requests, unknown recipes: ${unknown}`);
}

async function post(url, headers, body) {
  const response = await fetch(url, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', ...headers },
    body: JSON.stringify(body),
  });
  if (!response.ok) throw new Error(`${response.status} ${(await response.text()).slice(0, 200)}`);
  return response.json();
}

const pinecone = (model, dimension) => async (texts, isQuery) => {
  const answer = await post(
    'https://api.pinecone.io/embed',
    { 'Api-Key': key('PINECONE_API_KEY'), 'X-Pinecone-API-Version': '2025-04' },
    {
      model,
      inputs: texts.map((text) => ({ text })),
      parameters: {
        input_type: isQuery ? 'query' : 'passage',
        truncate: 'END',
        ...(dimension ? { dimension } : {}),
      },
    },
  );
  return answer.data.map(({ values }) => values);
};

const cohere = (model, dimension) => async (texts, isQuery) => {
  const answer = await post(
    'https://api.cohere.com/v2/embed',
    { Authorization: `Bearer ${key('COHERE_API_KEY')}` },
    {
      model,
      texts,
      input_type: isQuery ? 'search_query' : 'search_document',
      embedding_types: ['float'],
      ...(dimension ? { output_dimension: dimension } : {}),
    },
  );
  return answer.embeddings.float;
};

const models = {
  'llama-text-embed-v2, 1024 numbers (in the app)': pinecone('llama-text-embed-v2', 1024),
  'llama-text-embed-v2, 384 numbers': pinecone('llama-text-embed-v2', 384),
  'multilingual-e5-large, 1024 numbers': pinecone('multilingual-e5-large'),
  'embed-english-v3.0, 1024 numbers': cohere('embed-english-v3.0'),
  'embed-english-light-v3.0, 384 numbers': cohere('embed-english-light-v3.0'),
  'embed-v4.0, 512 numbers': cohere('embed-v4.0', 512),
};

const inParts = async (embed, texts, isQuery) => {
  const all = [];
  for (let i = 0; i < texts.length; i += 90) {
    all.push(...(await embed(texts.slice(i, i + 90), isQuery)));
  }
  return all;
};
const cosine = (a, b) =>
  a.reduce((sum, x, i) => sum + x * b[i], 0) / (Math.hypot(...a) * Math.hypot(...b));
const mean = (values) =>
  Number((values.reduce((a, b) => a + b, 0) / values.length).toFixed(3));

const results = {};
for (const [name, embed] of Object.entries(models)) {
  const recipes = await inParts(embed, Object.values(docs), false);
  const requests = await inParts(embed, queries.map(({ text }) => text), true);
  const scores = queries.map(({ right }, q) => {
    const ranked = ids
      .map((id, i) => [id, cosine(requests[q], recipes[i])])
      .sort((a, b) => b[1] - a[1])
      .map(([id]) => right.has(id));
    const possible = Math.min(5, right.size);
    const gain = (hits) => hits.reduce((sum, hit, i) => sum + (hit ? 1 / Math.log2(i + 2) : 0), 0);
    return {
      recall: ranked.slice(0, 5).filter(Boolean).length / possible,
      first: 1 / (ranked.indexOf(true) + 1),
      ndcg: gain(ranked.slice(0, 5)) / gain(Array(possible).fill(true)),
    };
  });
  results[name] = {
    recall_at_5: mean(scores.map((s) => s.recall)),
    mrr: mean(scores.map((s) => s.first)),
    ndcg_at_5: mean(scores.map((s) => s.ndcg)),
  };
  console.log(name, results[name]);
}
writeFileSync(
  at('bb_app/evals/results/embedding_models.json'),
  `${JSON.stringify(
    {
      data: 'Requests and answers written by the developer, not real students',
      date: new Date().toISOString().slice(0, 10),
      queries: queries.length,
      recipes: ids.length,
      results,
    },
    null,
    2,
  )}\n`,
);

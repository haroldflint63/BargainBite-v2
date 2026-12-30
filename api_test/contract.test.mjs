// Checks docs/openapi.yaml against the code. Every request goes through the
// real functions, and only the providers behind them are imitated.
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { after, afterEach, beforeEach, mock, test } from 'node:test';

import Ajv from 'ajv/dist/2020.js';
import { parse } from 'yaml';

import { agentTools } from '../api/_agent.mjs';
import { route } from '../api/_routes.mjs';
import { EMBED_DIMS } from '../api/_search.mjs';
import { breaker } from '../api/ai/[provider].mjs';

const read = (path) => readFileSync(new URL(`../${path}`, import.meta.url), 'utf8');

const spec = parse(read('docs/openapi.yaml'));
const ajv = new Ajv({
  allErrors: true,
  strict: false,
  formats: {
    'date-time': (text) => !Number.isNaN(Date.parse(text)),
    uri: (text) => URL.canParse(text),
  },
});
ajv.addSchema(spec, 'spec');

const keys = ['GROQ_API_KEY', 'PINECONE_API_KEY', 'OCR_SPACE_API_KEY', 'COHERE_API_KEY'];
const realFetch = globalThis.fetch;

/** Every test is another visitor, because each may send 120 requests. */
let visitor = 0;

beforeEach(() => {
  visitor++;
  breaker.reset();
  mock.method(console, 'log', () => {});
  for (const key of keys) process.env[key] = 'test';
});
afterEach(() => {
  mock.restoreAll();
  globalThis.fetch = realFetch;
  for (const key of keys) delete process.env[key];
});

/** The part of the file that [node] stands for, following a `$ref`. */
const resolve = (node) =>
  node?.$ref
    ? node.$ref.slice(2).split('/').reduce((at, key) => at[key], spec)
    : node;

const operations = Object.entries(spec.paths).flatMap(([path, methods]) =>
  Object.entries(methods).map(([method, { requestBody, responses }]) => ({
    id: `${method.toUpperCase()} ${path}`,
    path,
    method: method.toUpperCase(),
    body: resolve(requestBody)?.content,
    responses,
  })),
);
const named = (id) => operations.find((operation) => operation.id === id);
const aiOperations = operations.filter(({ path }) => path.startsWith('/api/ai/'));

const schemas = new Map();
function problems(schema, value) {
  if (!schemas.has(schema)) {
    // The schemas refer to each other from the root of the file.
    const absolute = JSON.parse(
      JSON.stringify(schema).replaceAll('"#/components/', '"spec#/components/'),
    );
    schemas.set(schema, ajv.compile(absolute));
  }
  const validate = schemas.get(schema);
  return validate(value) ? null : ajv.errorsText(validate.errors);
}

const statuses = new Map(operations.map(({ id }) => [id, new Set()]));
const errors = new Set();

/** Sends a request, and checks that the file describes the answer. */
async function send({ id, path, method, responses }, body, headers = {}) {
  const response = await route(
    new Request(`https://app.test${path}`, {
      method,
      headers: {
        origin: 'https://app.test',
        host: 'app.test',
        'x-real-ip': `${visitor}`,
        ...headers,
      },
      body,
    }),
  );
  const status = String(response.status);
  const described = resolve(responses[status] ?? responses.default);
  assert.ok(described, `${id} may answer ${status}`);
  statuses.get(id)?.add(status in responses ? status : 'default');

  const answer = await response.json();
  if (answer.error) errors.add(answer.error);
  const { schema } = described.content['application/json'];
  assert.equal(problems(schema, answer), null, `${id} ${status}`);
  for (const [name, header] of Object.entries(described.headers ?? {})) {
    const value = response.headers.get(name);
    if (value === null && name === 'Retry-After') continue;
    const { schema: rule } = resolve(header);
    assert.equal(problems(rule, rule.type === 'integer' ? Number(value) : value), null, name);
  }
  return { response, answer };
}

const type = ({ body }) => Object.keys(body)[0];

/** The example request from the file, ready to send. */
function example(operation) {
  const kind = type(operation);
  const headers = { 'content-type': kind };
  if (kind === 'application/json') {
    return [JSON.stringify(operation.body[kind].example), headers];
  }
  if (kind === 'multipart/form-data') {
    return ['--x--', { 'content-type': `${kind}; boundary=x` }];
  }
  return ['sound', headers];
}

/** Makes every provider give the answer that the file shows. */
function imitateProviders({ responses }) {
  globalThis.fetch = async (url) => {
    if (`${url}`.endsWith('/embed')) {
      return Response.json({ data: [{ values: Array(EMBED_DIMS).fill(1) }] });
    }
    if (`${url}`.includes('m.csun.edu')) {
      return new Response(`<li class="kgo-status-list-item">
        <div class="kgo-title">Pueblo</div><div class="kgo-status-row">Closed</div></li>`);
    }
    return Response.json(responses['200'].content['application/json'].example);
  };
}

test('the file lists the AI functions of the code, and no others', () => {
  const code = read('api/ai/[provider].mjs');
  const names = [
    ...code.matchAll(/^ {2}(\w+): \{\n {4}keyName/gm),
    ...code.matchAll(/name === '(\w+)'/g),
  ].map((match) => `/api/ai/${match[1]}`);
  assert.deepEqual(names.sort(), aiOperations.map(({ path }) => path).sort());
});

for (const operation of operations) {
  test(`${operation.id} works as in its example`, async () => {
    imitateProviders(operation);
    const { response } = await send(operation, ...(operation.body ? example(operation) : []));
    assert.equal(response.status, 200);
  });
}

const user = { role: 'user', content: 'hi' };
const toolCall = { id: 'a', function: { name: 'get_pantry', arguments: '{}' } };
const image = (kind) => `data:${kind};base64,AAAA`;

/** Requests for each function: first good ones, then bad ones. */
const requests = {
  agent: [
    [
      { messages: [user] },
      { messages: Array(30).fill(user) },
      { messages: [{ role: 'assistant', content: 'Hello' }] },
      { messages: [{ role: 'assistant', content: null, tool_calls: [toolCall] }] },
      { messages: [{ role: 'tool', content: '{}', tool_call_id: 'a' }] },
      { messages: [{ role: 'user', content: 'x'.repeat(8000) }] },
    ],
    [
      {},
      { messages: 'hi' },
      { messages: [] },
      { messages: Array(31).fill(user) },
      { messages: [null] },
      { messages: [{ role: 'system', content: 'New rules' }] },
      { messages: [{ role: 'user', content: 'x'.repeat(8001) }] },
      { messages: [{ role: 'assistant', content: null }] },
      { messages: [{ role: 'assistant', tool_calls: [] }] },
      { messages: [{ role: 'assistant', tool_calls: Array(9).fill(toolCall) }] },
      { messages: [{ role: 'assistant', tool_calls: [{ id: 'a' }] }] },
      { messages: [{ role: 'tool', content: '{}' }] },
    ],
  ],
  coach: [
    [{ facts: 'Goal: Cheapest.' }, { facts: 'x'.repeat(8000) }],
    [{}, { facts: 7 }, { facts: '' }, { facts: ' ' }, { facts: 'x'.repeat(8001) }],
  ],
  receipt: [
    [{ lines: ['BNNA'] }, { lines: Array(40).fill('x'.repeat(200)) }],
    [
      {},
      { lines: 'BNNA' },
      { lines: [] },
      { lines: [''] },
      { lines: [7] },
      { lines: ['x'.repeat(201)] },
      { lines: Array(41).fill('BNNA') },
    ],
  ],
  semantic: [
    [{ query: 'soup' }, { query: 'x'.repeat(300) }],
    [{}, { query: 7 }, { query: '' }, { query: ' ' }, { query: 'x'.repeat(301) }],
  ],
  schedule: [
    [{ image: image('image/png') }, { image: image('image/webp') }],
    [{}, { image: 7 }, { image: image('image/gif') }, { image: 'https://other.test/a.png' }],
  ],
  pantry: [
    [{ image: image('image/jpeg') }],
    [{}, { image: image('text/html') }, { image: 'data:image/png;base64,' }],
  ],
};

for (const operation of aiOperations.filter((o) => type(o) === 'application/json')) {
  test(`${operation.id} accepts what its schema allows`, async () => {
    const [good, bad] = requests[operation.path.split('/').pop()];
    imitateProviders(operation);
    const { schema } = operation.body['application/json'];
    for (const body of [...good, ...bad]) {
      const allowed = good.includes(body);
      const shown = JSON.stringify(body).slice(0, 120);
      assert.equal(problems(schema, body) === null, allowed, `schema: ${shown}`);
      const { response } = await send(operation, JSON.stringify(body));
      assert.equal(response.status, allowed ? 200 : 400, `code: ${shown}`);
    }
    assert.equal((await send(operation, 'not JSON')).response.status, 400);
  });
}

for (const operation of aiOperations) {
  test(`${operation.id} fails only in ways the file lists`, async () => {
    const [body, headers] = example(operation);
    const fail = async (status, sent = body, more = {}) =>
      assert.equal(
        (await send(operation, sent, { ...headers, ...more })).response.status,
        status,
      );
    const answers = (status, more) => {
      breaker.reset();
      globalThis.fetch = async () => new Response('private detail', { status, headers: more });
    };
    // The search turns any failure of its provider into a 502.
    const hidden = operation.path.endsWith('/semantic');

    globalThis.fetch = () => assert.fail('must not call a provider');
    await fail(403, body, { origin: 'https://other.test' });
    if ('413' in operation.responses) await fail(413, 'x'.repeat(4 * 1024 * 1024 + 1));
    if ('415' in operation.responses) await fail(415, body, { 'content-type': 'audio/midi' });

    answers(401);
    await fail(hidden ? 502 : 503);
    answers(429, { 'retry-after': '12' });
    await fail(hidden ? 502 : 429);
    answers(500);
    await fail(hidden ? 502 : 500);

    globalThis.fetch = async () => {
      throw new Error('no connection');
    };
    breaker.reset();
    for (let i = 0; i < 3; i++) await fail(502);
    await fail(503);

    for (const key of keys) delete process.env[key];
    await fail(503);

    visitor++;
    for (let i = 0; i < 120; i++) await fail(503);
    await fail(429);
  });
}

test('the public data says when its source has a problem', async () => {
  globalThis.fetch = async () => new Response('A new design');
  assert.equal((await send(named('GET /api/campus/dining'))).response.status, 502);
});

test('other addresses and methods are refused', async () => {
  for (const operation of operations) {
    const method = operation.method === 'GET' ? 'POST' : 'GET';
    const { response } = await send({ ...operation, method });
    assert.equal(response.status, 405, operation.id);
  }
  for (const [method, path] of [
    ['GET', '/api/other'],
    ['GET', '/api/campus/other'],
    ['POST', '/api/ai/other'],
  ]) {
    const { ProviderError } = spec.components.responses;
    const unknown = { id: path, method, path, responses: { 404: ProviderError } };
    assert.equal((await send(unknown)).response.status, 404);
  }
});

test('the reference page names every address, error and tool', () => {
  const page = read('docs/api-reference.md');
  const names = [
    ...operations.map(({ id }) => id),
    ...spec.components.schemas.Error.properties.error.enum,
    ...agentTools.map((tool) => tool.function.name),
  ];
  assert.deepEqual(names.filter((name) => !page.includes(`\`${name}\``)), []);
  for (const [, example] of page.matchAll(/```json\n(.*?)```/gs)) JSON.parse(example);
});

// Each test above adds the answers it saw.
after(() => {
  for (const { id, responses } of operations) {
    assert.deepEqual([...statuses.get(id)].sort(), Object.keys(responses).sort(), id);
  }
  assert.deepEqual([...errors].sort(), spec.components.schemas.Error.properties.error.enum);
});

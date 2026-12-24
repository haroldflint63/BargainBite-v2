// Server-side proxy for the AI providers.
//
// Provider keys live only in the host's environment variables. The Flutter
// client calls /api/ai/<provider> and never sees a key. Models and token
// limits are fixed here so a caller cannot use the proxy as a general LLM API.

import { agentPayload, validAgentRequest } from '../_agent.mjs';

const MAX_JSON_BYTES = 64 * 1024;
const MAX_IMAGE_BYTES = 4 * 1024 * 1024;
const MAX_TOKENS = 600;

const env = (name) => process.env[name] ?? '';

const chatFields = (body) => ({
  messages: body.messages,
  temperature: Math.min(Math.max(Number(body.temperature) || 0, 0), 1),
  max_tokens: Math.min(Math.max(Number(body.max_tokens) || 200, 1), MAX_TOKENS),
});

const hasMessages = (body) =>
  Array.isArray(body.messages) &&
  body.messages.length > 0 &&
  body.messages.length <= 20;

const jsonProviders = {
  cohere: {
    keyName: 'COHERE_API_KEY',
    url: 'https://api.cohere.com/v2/chat',
    auth: (key) => ({ Authorization: `Bearer ${key}` }),
    valid: hasMessages,
    payload: (body) => ({
      model: env('COHERE_MODEL') || 'command-r-plus-08-2024',
      ...chatFields(body),
      ...(body.response_format?.type === 'json_object'
        ? { response_format: { type: 'json_object' } }
        : {}),
    }),
  },
  groq: {
    keyName: 'GROQ_API_KEY',
    url: 'https://api.groq.com/openai/v1/chat/completions',
    auth: (key) => ({ Authorization: `Bearer ${key}` }),
    valid: hasMessages,
    payload: (body) => {
      const model = env('GROQ_MODEL') || 'openai/gpt-oss-20b';
      return {
        model,
        ...chatFields(body),
        // Reasoning counts against max_tokens, so keep it short for UI hints.
        ...(model.startsWith('openai/gpt-oss')
          ? { reasoning_effort: 'low' }
          : {}),
      };
    },
  },
  agent: {
    keyName: 'GROQ_API_KEY',
    url: 'https://api.groq.com/openai/v1/chat/completions',
    auth: (key) => ({ Authorization: `Bearer ${key}` }),
    valid: validAgentRequest,
    timeoutMs: 7_000,
    payload: (body) =>
      agentPayload(body, env('AGENT_MODEL') || 'openai/gpt-oss-120b'),
    // Groq limits each model separately, so a second one covers rate limits.
    // It also covers the occasional malformed tool call, which Groq rejects.
    fallback: (body) => agentPayload(body, 'openai/gpt-oss-20b'),
  },
  rerank: {
    keyName: 'PINECONE_API_KEY',
    url: 'https://api.pinecone.io/rerank',
    auth: (key) => ({ 'Api-Key': key, 'X-Pinecone-API-Version': '2024-10' }),
    valid: (body) =>
      typeof body.query === 'string' &&
      Array.isArray(body.documents) &&
      body.documents.length > 0 &&
      body.documents.length <= 100,
    payload: (body) => ({
      model: 'bge-reranker-v2-m3',
      query: body.query,
      documents: body.documents,
      top_n: body.documents.length,
      return_documents: false,
      parameters: { truncate: 'END' },
      rank_fields: ['text'],
    }),
  },
};

const fail = (status, error) => Response.json({ error }, { status });

// Stops other websites from calling the proxy from a browser. It does not stop
// scripts, which can forge Origin: set spending limits with each provider too.
function sameOrigin(request) {
  const origin = request.headers.get('origin');
  if (!origin) return false;
  try {
    const host =
      request.headers.get('x-forwarded-host') ?? request.headers.get('host');
    return new URL(origin).host === host;
  } catch {
    return false;
  }
}

async function forward(url, init, timeoutMs = 20_000) {
  try {
    const upstream = await fetch(url, {
      ...init,
      method: 'POST',
      signal: AbortSignal.timeout(timeoutMs),
    });
    // Our own key being rejected is a server fault, not the caller's.
    if (upstream.status === 401 || upstream.status === 403) {
      return fail(503, 'provider_auth_failed');
    }
    return new Response(await upstream.text(), {
      status: upstream.status,
      headers: { 'Content-Type': 'application/json' },
    });
  } catch {
    return fail(502, 'provider_unreachable');
  }
}

export async function POST(request) {
  if (!sameOrigin(request)) return fail(403, 'forbidden_origin');

  const name = new URL(request.url, 'http://localhost').pathname
    .split('/')
    .filter(Boolean)
    .pop();

  if (name === 'ocr') {
    const key = env('OCR_SPACE_API_KEY');
    if (!key) return fail(503, 'not_configured');
    const image = await request.arrayBuffer();
    if (image.byteLength > MAX_IMAGE_BYTES) return fail(413, 'too_large');
    return forward('https://api.ocr.space/parse/image', {
      headers: {
        apikey: key,
        'Content-Type': request.headers.get('content-type') ?? '',
      },
      body: image,
    });
  }

  const provider = Object.hasOwn(jsonProviders, name)
    ? jsonProviders[name]
    : undefined;
  if (!provider) return fail(404, 'unknown_provider');

  const key = env(provider.keyName);
  if (!key) return fail(503, 'not_configured');

  const raw = await request.text();
  if (Buffer.byteLength(raw) > MAX_JSON_BYTES) return fail(413, 'too_large');

  let body;
  try {
    body = JSON.parse(raw);
  } catch {
    return fail(400, 'invalid_json');
  }
  if (!body || !provider.valid(body)) return fail(400, 'invalid_request');

  const send = (payload) =>
    forward(
      provider.url,
      {
        headers: { 'Content-Type': 'application/json', ...provider.auth(key) },
        body: JSON.stringify(payload),
      },
      provider.timeoutMs,
    );

  const response = await send(provider.payload(body));
  return response.ok || !provider.fallback
    ? response
    : send(provider.fallback(body));
}

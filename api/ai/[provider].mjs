// Server-side proxy for the AI providers.
//
// Provider keys live only in the host's environment variables. The Flutter
// client calls /api/ai/<provider> and never sees a key. Models and token
// limits are fixed here so a caller cannot use the proxy as a general LLM API.

import { agentPayload, validAgentRequest } from '../_agent.mjs';
import recipeIndex from '../_recipe_index.mjs';
import { Breaker, log, VisitorLimit } from '../_guard.mjs';
import { embed, EMBED_MODEL, nearest, validQuery } from '../_search.mjs';
import {
  audioExtension,
  MAX_MEDIA_BYTES,
  pantryPayload,
  schedulePayload,
  SPEECH_MODEL,
  transcriptionForm,
  validImage,
} from '../_media.mjs';

const MAX_JSON_BYTES = 64 * 1024;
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
      model: env('COHERE_MODEL') || 'command-r7b-12-2024',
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
    // Groq limits each model separately (100 requests a day on the free plan),
    // so the next one takes over when a model runs out. That also covers the
    // occasional malformed tool call, which Groq rejects.
    payload: (body) =>
      agentPayload(body, env('AGENT_MODEL') || 'openai/gpt-oss-120b'),
    fallbacks: [
      (body) => agentPayload(body, 'openai/gpt-oss-20b'),
      (body) => agentPayload(body, 'qwen/qwen3.8-27b'),
    ],
  },
  schedule: {
    keyName: 'GROQ_API_KEY',
    url: 'https://api.groq.com/openai/v1/chat/completions',
    auth: (key) => ({ Authorization: `Bearer ${key}` }),
    valid: validImage,
    maxBytes: MAX_MEDIA_BYTES,
    payload: schedulePayload,
  },
  pantry: {
    keyName: 'GROQ_API_KEY',
    url: 'https://api.groq.com/openai/v1/chat/completions',
    auth: (key) => ({ Authorization: `Bearer ${key}` }),
    valid: validImage,
    maxBytes: MAX_MEDIA_BYTES,
    payload: pantryPayload,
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

const visitors = new VisitorLimit();
export const breaker = new Breaker();

function fail(status, error, waitMs = 0) {
  const response = Response.json({ error }, { status });
  if (waitMs > 0) {
    response.headers.set('Retry-After', String(Math.ceil(waitMs / 1000)));
  }
  return response;
}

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

/** Calls [service] unless it is paused. [run] returns our answer or throws. */
async function guarded(service, run) {
  const paused = breaker.wait(service);
  if (paused > 0) {
    log({ event: 'provider_paused', service, seconds: Math.ceil(paused / 1000) });
    return fail(503, 'provider_paused', paused);
  }
  const started = Date.now();
  const response = await run().catch(() => fail(502, 'provider_unreachable'));
  breaker.record(service, response);
  log({
    event: 'provider_call',
    service,
    status: response.status,
    ms: Date.now() - started,
  });
  return response;
}

const forward = (service, url, init, timeoutMs = 20_000) =>
  guarded(service, async () => {
    const upstream = await fetch(url, {
      ...init,
      method: 'POST',
      signal: AbortSignal.timeout(timeoutMs),
    });
    // Our own key being rejected is a server fault, not the caller's.
    if (upstream.status === 401 || upstream.status === 403) {
      return fail(503, 'provider_auth_failed');
    }
    if (!upstream.ok) {
      // Error texts name our account and its limits, so they stay here. A busy
      // provider says how long to wait, and the app respects that.
      const wait = Number(upstream.headers.get('retry-after')) * 1000;
      return fail(upstream.status, 'provider_error', wait);
    }
    return new Response(await upstream.text(), {
      headers: { 'Content-Type': 'application/json' },
    });
  });

export async function POST(request) {
  if (!sameOrigin(request)) return fail(403, 'forbidden_origin');

  const wait = visitors.wait(request.headers.get('x-real-ip'));
  if (wait > 0) {
    log({ event: 'visitor_limited' });
    return fail(429, 'too_many_requests', wait);
  }

  const name = new URL(request.url, 'http://localhost').pathname
    .split('/')
    .filter(Boolean)
    .pop();

  if (name === 'ocr') {
    const key = env('OCR_SPACE_API_KEY');
    if (!key) return fail(503, 'not_configured');
    const image = await request.arrayBuffer();
    if (image.byteLength > MAX_MEDIA_BYTES) return fail(413, 'too_large');
    return forward('ocr.space', 'https://api.ocr.space/parse/image', {
      headers: {
        apikey: key,
        'Content-Type': request.headers.get('content-type') ?? '',
      },
      body: image,
    });
  }

  if (name === 'transcribe') {
    const key = env('GROQ_API_KEY');
    if (!key) return fail(503, 'not_configured');
    const extension = audioExtension(request.headers.get('content-type'));
    if (!extension) return fail(415, 'unsupported_audio');
    const audio = await request.arrayBuffer();
    if (audio.byteLength > MAX_MEDIA_BYTES) return fail(413, 'too_large');
    return forward(
      SPEECH_MODEL,
      'https://api.groq.com/openai/v1/audio/transcriptions',
      {
        headers: { Authorization: `Bearer ${key}` },
        body: transcriptionForm(audio, extension),
      },
    );
  }

  if (name === 'semantic') {
    const key = env('PINECONE_API_KEY');
    if (!key) return fail(503, 'not_configured');
    const body = await request.json().catch(() => null);
    if (!validQuery(body)) return fail(400, 'invalid_request');
    return guarded(EMBED_MODEL, async () => {
      const [query] = await embed([body.query], 'query', key);
      return Response.json({ results: nearest(query, recipeIndex) });
    });
  }

  const provider = Object.hasOwn(jsonProviders, name)
    ? jsonProviders[name]
    : undefined;
  if (!provider) return fail(404, 'unknown_provider');

  const key = env(provider.keyName);
  if (!key) return fail(503, 'not_configured');

  const raw = await request.text();
  if (Buffer.byteLength(raw) > (provider.maxBytes ?? MAX_JSON_BYTES)) {
    return fail(413, 'too_large');
  }

  let body;
  try {
    body = JSON.parse(raw);
  } catch {
    return fail(400, 'invalid_json');
  }
  if (!body || !provider.valid(body)) return fail(400, 'invalid_request');

  let response;
  for (const prepare of [provider.payload, ...(provider.fallbacks ?? [])]) {
    const payload = prepare(body);
    response = await forward(
      payload.model,
      provider.url,
      {
        headers: { 'Content-Type': 'application/json', ...provider.auth(key) },
        body: JSON.stringify(payload),
      },
      provider.timeoutMs,
    );
    if (response.ok) break;
  }
  return response;
}

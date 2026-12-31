// Runs the API on AWS Lambda, behind an API Gateway HTTP API.
import { route } from '../../api/_routes.mjs';

/** Turns an API Gateway event into the request that the API expects. */
export function toRequest(event) {
  const { method } = event.requestContext.http;
  const headers = new Headers(event.headers);
  // pages.js.tftpl puts the visitor's address here. Lambda would only see
  // CloudFront's.
  headers.set('x-real-ip', headers.get('x-visitor-address') ?? 'unknown');
  const body =
    event.body === undefined || ['GET', 'HEAD'].includes(method)
      ? undefined
      : Buffer.from(event.body, event.isBase64Encoded ? 'base64' : 'utf8');
  return new Request(`https://${headers.get('x-forwarded-host')}${event.rawPath}`, {
    method,
    headers,
    body,
  });
}

/** Reads the provider keys from Parameter Store, once for each copy. */
async function loadKeys() {
  const prefix = process.env.KEY_PREFIX;
  if (!prefix) return;
  // Part of the Lambda runtime, so it is not in package.json.
  const { GetParametersByPathCommand, SSMClient } = await import('@aws-sdk/client-ssm');
  const { Parameters = [] } = await new SSMClient().send(
    new GetParametersByPathCommand({ Path: prefix, WithDecryption: true }),
  );
  for (const { Name, Value } of Parameters) {
    process.env[Name.slice(prefix.length)] = Value;
  }
}

let keys;

export async function handler(event) {
  keys ??= loadKeys().catch((error) => {
    keys = undefined; // Tries again with the next request.
    console.log(JSON.stringify({ event: 'keys_failed', reason: error.name }));
  });
  await keys;
  const response = await route(toRequest(event));
  return {
    statusCode: response.status,
    headers: Object.fromEntries(response.headers),
    body: await response.text(),
  };
}

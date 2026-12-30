# Observability

This page explains how to tell whether BargainByte works, where to look when it does not, and what cannot be seen.

## Is it up?

```bash
curl https://bargainbyte-csun.vercel.app/api/health
```

```json
{
  "status": "ok",
  "configured": {
    "assistant": true,
    "recipe_search": true,
    "receipt_reader": true,
    "receipt_names": true
  }
}
```

`false` means that a key is missing. The check calls no other service, so it is free and safe to run every minute. It also means that `true` says only that a key exists, not that it still works.

## Server logs

The API writes one line of JSON for each event:

| `event` | Other fields | Meaning |
|---|---|---|
| `provider_call` | `service`, `status`, `ms` | An outside service was called. `service` is a model name or `ocr.space` |
| `provider_paused` | `service`, `seconds` | A request was turned away because the service failed several times |
| `visitor_limited` | | One address sent more than 120 requests in a minute |
| `source_failed` | `source`, `reason` | CSUN's dining status could not be read |
| `keys_failed` | `reason` | AWS only: the keys could not be loaded |

An example from a local run:

```json
{"event":"provider_call","service":"openai/gpt-oss-120b","status":200,"ms":812}
```

The code never logs what a student typed, an address or an answer. `api_test` checks this.

On Vercel, open the project, choose **Logs** and search for an event name. On your own computer, the lines appear where `node scripts/dev_server.mjs` runs.

## What to look for

| Question | Look for |
|---|---|
| Is the assistant slow? | `ms` of `provider_call`. The app waits up to 15 seconds for one reply |
| Did a model run out of its daily limit? | `status` 429, followed by a call to the next model |
| Is a key wrong? | `status` 503 for one service while others work |
| Is somebody abusing the API? | Many `visitor_limited` lines |

[Troubleshooting](troubleshooting.md) says what to do about each.

## On the device

The app counts a few things for its own use, such as searches without a result, answers that a check sent back, and how long the first screen took. **Under the hood** shows them next to the test results. They stay in the browser, so they describe one student, and nobody else can see them. The [data dictionary](data-dictionary.md#usage-counts) lists them.

## What cannot be seen

- **Errors in the browser.** No service collects them. A student has to report them.
- **Totals.** There are no user numbers, no charts and no alerts.
- **A request from end to end.** The logs have no ID that links a call to an answer.

These are deliberate for a project of this size: each would need an outside service that receives data about students. If BargainByte had regular users, the first additions would be a free uptime check on `/api/health` and error reports without content, both described in [Privacy](privacy.md) before they start.

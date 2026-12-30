# 2. Data on the device first, PostgreSQL as a copy

**Status:** Accepted on December 29, 2026. Supabase itself was added in May 2026.

## Context

A student should be able to use the app within seconds, also in a basement without a signal. A class schedule, a pantry and a meal log are personal. The project has no budget for running servers.

## Decision

Everything that a student enters is saved in the browser first. The device holds the original. Classes also have a copy in PostgreSQL, hosted by Supabase, under an anonymous account that is created only when there is a class to save. Access rules in the database (row-level security) let each account reach only its own rows.

The copy is made by comparing: the app reads the rows, then sends or deletes what differs. Sending twice does no harm, and a change made offline goes out later.

## Alternatives considered

| Option | Why not |
|---|---|
| The server holds the original | Needs a connection for every change, and a login to be useful |
| Only the browser, no server | Simplest, and the app works this way without the database. The copy keeps a way open to more devices |
| Firebase | Its rules language is harder to test. PostgreSQL runs in our tests as it is |
| Sync libraries with merging (CRDT) | They solve edits from several devices at once. Without a login, a schedule has only one device |

## Consequences

- No password, no email address, and nothing to steal but schedules without names.
- The app works fully without a database, for example when a free project was paused because nobody used it.
- Clearing the browser loses everything but the classes, and even those cannot be found again without the anonymous ID.
- The database must protect itself, because the browser talks to it directly.

## Validation

`bb_app/test/privacy_test.dart` covers changes made offline, during a transfer and before the first one. `db_test/schema.test.mjs` runs the real SQL and tries to read, change and delete the rows of another student.

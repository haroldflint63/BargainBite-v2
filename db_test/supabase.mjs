// A database in memory that has what the schema needs from Supabase: the two
// client roles, accounts, and a function that says who is asking.
import { readdirSync, readFileSync } from 'node:fs';

import { PGlite } from '@electric-sql/pglite';

const folder = new URL('../supabase/', import.meta.url);
const read = (name) => readFileSync(new URL(name, folder), 'utf8');

export const schema = read('schema.sql');
export const migrations = readdirSync(new URL('migrations/', folder))
  .sort()
  .map((name) => ({ name, sql: read(`migrations/${name}`) }));

export async function emptyDatabase() {
  const db = new PGlite();
  // Supabase lets both roles use every new table and function in "public", so
  // row-level security is the only thing between two students.
  await db.exec(`
    create role anon;
    create role authenticated;
    create schema auth;
    create table auth.users (id uuid primary key);
    create function auth.uid() returns uuid language sql stable as
      $$ select nullif(current_setting('request.jwt.claim.sub', true), '')::uuid $$;
    grant usage on schema auth, public to anon, authenticated;
    alter default privileges in schema public grant all on tables to anon, authenticated;
    alter default privileges in schema public grant all on sequences to anon, authenticated;
    alter default privileges in schema public grant execute on functions to anon, authenticated;
  `);
  return db;
}

export async function currentDatabase() {
  const db = await emptyDatabase();
  await db.exec(schema);
  for (const { sql } of migrations) await db.exec(sql);
  return db;
}

/** Runs [sql] the way the web API would for this student, or for a visitor. */
export const as = (db, user, sql, params = []) =>
  db.transaction(async (tx) => {
    await tx.exec(`set local role ${user ? 'authenticated' : 'anon'}`);
    await tx.query(`select set_config('request.jwt.claim.sub', $1, true)`, [user ?? '']);
    return tx.query(sql, params);
  });

import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { before, test } from 'node:test';

import { as, currentDatabase, emptyDatabase, migrations, schema } from './supabase.mjs';

const ann = '00000000-0000-4000-8000-00000000000a';
const ben = '00000000-0000-4000-8000-00000000000b';

// The row that the app writes. A Flutter test checks that it still does.
const row = JSON.parse(
  readFileSync(new URL('../bb_app/test/fixtures/class_row.json', import.meta.url), 'utf8'),
);

const insert = (values) => {
  const columns = Object.keys(values);
  return [
    `insert into user_classes (${columns}) values (${columns.map((_, i) => `$${i + 1}`)})`,
    Object.values(values),
  ];
};

let db;
before(async () => {
  db = await currentDatabase();
  await db.query('insert into auth.users values ($1), ($2)', [ann, ben]);
  await as(db, ann, ...insert(row));
  await as(db, ben, ...insert({ ...row, label: 'BEN 101' }));
});

test('the schema and every migration can be run twice', async () => {
  await db.exec(schema);
  for (const { sql } of migrations) await db.exec(sql);
  const { rows } = await db.query('select count(*)::int as n from user_classes');
  assert.equal(rows[0].n, 2);
});

test('a database from the first release keeps its classes', async () => {
  const old = await emptyDatabase();
  await old.exec(schema);
  await old.query('insert into auth.users values ($1)', [ann]);
  const first = {
    id: 'a',
    user_id: ann,
    label: 'COMP 110',
    day: 0,
    start_hour: 9,
    end_hour: 10,
    location: 'usu',
  };
  await old.query(...insert(first));
  for (const { sql } of migrations) await old.exec(sql);
  const { rows } = await as(old, ann, 'select * from user_classes');
  assert.equal(rows.length, 1);
  assert.equal(rows[0].online, false);
  assert.equal(rows[0].start_minute, null);
  // An app that has not been updated yet can still save.
  await as(old, ann, ...insert({ ...first, id: 'b' }));
});

test('the app can write every field it has, and read it back', async () => {
  const columns = Object.keys(row).map((c) => (/_on$/.test(c) ? `${c}::text` : c));
  const { rows } = await as(db, ann, `select ${columns} from user_classes`);
  assert.deepEqual(rows, [row]);
});

test('students see and change only their own classes', async () => {
  const labels = async (user) =>
    (await as(db, user, 'select label from user_classes')).rows.map((r) => r.label);
  assert.deepEqual(await labels(ann), [row.label]);
  assert.deepEqual(await labels(ben), ['BEN 101']);
  assert.deepEqual(await labels(null), []);

  const change = await as(db, ann, `update user_classes set label = 'x' where user_id = $1`, [ben]);
  assert.equal(change.affectedRows, 0);
  const removal = await as(db, ann, 'delete from user_classes where user_id = $1', [ben]);
  assert.equal(removal.affectedRows, 0);
  await assert.rejects(
    as(db, ann, ...insert({ ...row, id: 'forged', user_id: ben })),
    /row-level security/,
  );
  await assert.rejects(
    as(db, ann, 'update user_classes set user_id = $1', [ben]),
    /row-level security/,
  );
  await assert.rejects(as(db, null, ...insert({ ...row, id: 'visitor' })));
});

test('meal logs are private too', async () => {
  await as(db, ann, 'insert into meal_logs (spent) values (5)');
  assert.equal((await as(db, ann, 'select * from meal_logs')).rows.length, 1);
  assert.equal((await as(db, ben, 'select * from meal_logs')).rows.length, 0);
});

test('anyone can read the meals on sale, and nobody can change them', async () => {
  assert.ok((await as(db, null, 'select * from deals')).rows.length > 0);
  for (const user of [null, ann]) {
    const change = await as(db, user, 'update deals set price = 0.01');
    assert.equal(change.affectedRows, 0);
    await assert.rejects(
      as(db, user, `insert into deals (id, name, store_id, price) values ('x', 'x', 'x', 1)`),
      /row-level security/,
    );
  }
});

test('impossible classes are refused', async () => {
  const bad = {
    'ends before it starts': { start_minute: 600, end_minute: 540 },
    'lasts past midnight': { start_minute: 1400, end_minute: 1500 },
    'has only a start': { end_minute: null },
    'has only an end': { start_minute: null },
    'has no such day': { day: 7 },
    'stops before the semester starts': { starts_on: '2026-12-01', ends_on: '2026-08-01' },
    'reminds a week ahead': { reminder_minutes: 10_080 },
  };
  for (const [why, change] of Object.entries(bad)) {
    await assert.rejects(as(db, ann, ...insert({ ...row, id: why, ...change })), /check/, why);
  }
});

test('deleting an account removes its rows and nobody else\'s', async () => {
  await assert.rejects(as(db, null, 'select delete_my_account()'), /permission denied/);
  await as(db, ben, 'select delete_my_account()');
  const users = await db.query('select id from auth.users');
  assert.deepEqual(users.rows, [{ id: ann }]);
  const classes = await db.query('select distinct user_id from user_classes');
  assert.deepEqual(classes.rows, [{ user_id: ann }]);
});

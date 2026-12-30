# Database

BargainByte keeps almost everything on the student's device. The database, PostgreSQL on Supabase, has two jobs: a copy of the class schedule for a browser that loses its storage, and the list of campus deals. The app works without it.

## Tables

```mermaid
erDiagram
    AUTH_USERS ||--o{ USER_CLASSES : "owns, deleted together"
    AUTH_USERS ||--o{ MEAL_LOGS : "owns, deleted together"
    AUTH_USERS {
        uuid id PK "anonymous account"
    }
    USER_CLASSES {
        uuid user_id PK, FK
        text id PK "made on the device"
        text label "COMP 110"
        text title
        text course_id "same for all meetings"
        int day "0 is Monday"
        int start_hour
        int end_hour
        int start_minute "after midnight"
        int end_minute
        text location "building"
        text room
        boolean online
        date starts_on
        date ends_on
        int reminder_minutes
    }
    DEALS {
        text id PK
        text name
        text store_id "place in the app"
        numeric price "above 0"
        numeric regular_price
        int calories
        int protein "grams"
        text emoji
        text image_url
        text_array badges
        text ai_reasoning "one sentence, not AI"
        timestamptz created_at
    }
    MEAL_LOGS {
        bigint id PK
        uuid user_id FK
        text venue_id
        text deal_id
        numeric spent "0 or more"
        boolean dining_dollars
        timestamptz logged_at
    }
```

`meal_logs` belongs to an earlier version. The app no longer writes to it, and only deletes from it when a student deletes their data. The meal log is on the device now.

`deals` holds eight example menu items. The app reads them and falls back to the same list in its own code. `emoji` and `badges` are from the first version, and the app no longer reads them.

`start_hour` and `end_hour` are older than the minutes and still required, so an app that was cached before the change keeps working.

## Who may do what

The app talks to Supabase directly with a public key, so the rules have to be in the database. Row-level security is on for every table:

| Table | Anyone | A signed-in student |
|---|---|---|
| `deals` | Read | Read |
| `user_classes`, `meal_logs` | Nothing | Read, add, change and delete their own rows |

"Signed in" means an anonymous account that Supabase creates for this browser. There is no email address and no password. The account is created only when there is a class to save.

`delete_my_account()` deletes the caller's account, and the rows go with it. It runs with higher rights than the caller, so it takes no input, has an empty search path, and cannot be called without an account.

## Checks in the database

- A price is above zero, and an amount spent is not negative.
- A day is 0 to 6, and a class ends after it starts.
- Start and end minutes are both set or both empty, and lie within one day.
- A semester does not end before it starts.
- A reminder is at most one day before class.

The primary key (`user_id`, `id`) also serves the only frequent query, "all classes of this student". A second index covers `user_id` with `course_id`.

## Setting it up

Run these in the SQL editor of a new Supabase project, in this order:

1. `supabase/schema.sql`
2. `supabase/migrations/20261229000000_class_details.sql`
3. `supabase/migrations/20261230000000_delete_account.sql`

Each can be run again without harm. Then allow anonymous sign-ins under Authentication, and give the build the project's URL and public key: see [Deployment](deployment.md#settings).

The app copes with a database that has not been migrated. It leaves out columns that the database does not know, and deletes rows one table at a time.

## Keeping both sides equal

The browser's schedule is the original, and the database holds a copy. After each change the app reads the student's rows, compares them, and sends or deletes only what differs. A change made offline goes out with the next change, or when the app starts again. Sending the same class twice changes nothing.

## Tests

`npm test` runs the real SQL files in PGlite, which is PostgreSQL compiled for Node.js. The tests in `db_test/schema.test.mjs` check that students cannot read, change or delete each other's rows, that bad values are refused, that the migrations keep old rows and can run twice, and that deleting an account removes everything it owned and nothing else.

They do not cover Supabase itself, such as its limits on sign-ins.

## Not used

There is no vector column, no PostGIS and no Redis. [ADR 4](adr/0004-no-vector-database.md) and [ADR 5](adr/0005-routing-in-the-browser.md) explain why.

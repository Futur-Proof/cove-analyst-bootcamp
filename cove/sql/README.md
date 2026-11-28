# The practice database

You practise in **Supabase**, in a browser tab. Hosted Postgres with a SQL editor, a table browser,
roles, row-level security, and an auto-generated REST API. It is what Cove actually runs on, and it
means you never install a database or type a command.

The seed is deterministic, which is why every solution file can quote an exact number. Your 400 rows
are identical to everyone else's 400 rows.

A local Postgres copy is available as an [optional appendix](#optional-appendix-a-local-copy) if you
prefer working offline. Nothing in the course needs it.

**Everything here is synthetic.** 400 invented listings shaped like Cove's real 7,199. No real
address, owner, agent or listing is in this data. You cannot leak anything by sharing a screenshot.

## Set up Supabase (do this once, 15 minutes)

1. Go to <https://supabase.com>, sign up, and click **New project**.
   - Name: `cove-sandbox`
   - Database password: let it generate one, then **save it in your password manager**. You cannot
     read it again later, only reset it.
   - Region: pick the one nearest you.
   - Plan: Free.
2. Wait about 2 minutes for it to provision.
3. In the left sidebar click **SQL Editor**, then **New query**.
4. Run the 5 files **in this order**, one at a time. For each one: open the file in VS Code, select
   all (`Cmd/Ctrl+A`), copy, paste into the SQL editor, press **Run**.

| Order | File | What it does |
| --- | --- | --- |
| 1 | `00-schema.sql` | Creates 4 tables with their types and constraints |
| 2 | `01-seed.sql` | Inserts 12 neighborhoods, 400 listings, 3 pull-log rows, 260 quiz rows |
| 3 | `02-views.sql` | Creates `homes_for_rent` and `neighborhood_stats` |
| 4 | `03-indexes.sql` | Creates 7 indexes |
| 5 | `04-roles-and-rls.sql` | Turns on row-level security and the public read policy |

5. Confirm. Run this and check the numbers match exactly:

```sql
select 'listings' as t, count(*) from public.rental_listings
union all select 'active',   count(*) from public.homes_for_rent
union all select 'tagged',   count(hood) from public.rental_listings
union all select 'quiz',     count(*) from public.quiz_responses;
```

| t | count |
| --- | --- |
| listings | 400 |
| active | 364 |
| tagged | 117 |
| quiz | 260 |

If `tagged` is not 117, the `select setseed(0.42)` line did not run. Re-run `01-seed.sql` whole,
from the first line, in one go. Do not run it in pieces: `setseed` only applies to the session that
called it, and the editor opens a fresh session per Run.

6. Find your keys. **Project Settings**, then **API**. You need 2 values in week 4:
   - **Project URL**, looks like `https://abcdefgh.supabase.co`
   - **anon / publishable key**, a long string starting `eyJ`. This one is safe in a browser.
   - The **service_role** key is also on that page. You will never need it in this course. Putting it
     in browser code would hand a stranger full write access to the database.

Put the first two in your `.env`, which is git-ignored:

```
SUPABASE_URL=https://abcdefgh.supabase.co
SUPABASE_PUBLISHABLE_KEY=eyJhbGciOi...
```

## Supabase gotchas, before they cost you an hour

1. **The SQL editor runs a new session per Run.** Anything session-scoped (`setseed`, `set role`,
   `create temp table`) is gone by the next Run. Keep a temp-table exercise in one single Run block.
2. **The editor shows you 100 rows by default.** The count in the corner is the real count. Do not
   report the row count you can see.
3. **The table editor is a trap for analysts.** Clicking through tables teaches you nothing and
   quietly caps at a page of data. Use the SQL editor.
4. **The auto REST API is generated from your schema.** Add a column and it appears in the API with
   no deploy. Rename one and you break the website silently. Renaming a column is never a small
   change.
5. **A view only appears in the API if the role can `select` it.** `04-roles-and-rls.sql` grants
   that. If an endpoint 404s on a view that exists, the grant is what is missing.
6. **RLS on with no policy means zero rows, not an error.** This is the single most confusing thing
   in Postgres for new analysts. `rentcast_pulls` is set up this way on purpose so you meet it in a
   controlled place rather than at 11pm on a deadline.
7. **The free tier pauses a project after 7 days of no activity.** It comes back when you open it,
   but the first query after a pause can take 30 seconds. That is not your query being slow.

## Starting over

You cannot break this data in a way that matters. To reset at any time, run `00-schema.sql` again
(it drops and recreates every table), then `01-seed.sql`, then the other 3. 30 seconds. Break things
freely, that is what a sandbox is.

## Optional appendix: a local copy

Only if you prefer offline work. Install Postgres, then in a terminal:

```bash
createdb cove_local
for f in cove/sql/0*.sql; do psql -v ON_ERROR_STOP=1 cove_local -f "$f"; done
psql cove_local -c "select count(*) from public.homes_for_rent;"   # 364
```

Every exercise answer is identical in both copies.

## What is in the data

| Table | Rows | One row is |
| --- | --- | --- |
| `neighborhoods` | 12 | A Cove-mapped neighborhood with editorial 0 to 100 scores. 11 have listings, Morningside has none, on purpose |
| `rental_listings` | 400 | A whole home for rent, keyed by its RentCast listing ID |
| `rentcast_pulls` | 3 | One RentCast pull, with how many requests it burned |
| `quiz_responses` | 260 | One quiz or finder submission, finished or abandoned |

| View | Rows | Covers |
| --- | --- | --- |
| `homes_for_rent` | 364 | Active listings only, public columns, `per_room` derived |
| `neighborhood_stats` | 12 | Counts and medians per mapped neighborhood, **tagged homes only**. Morningside shows 0 homes |

**The number you must never forget:** 117 of 400 listings carry a neighborhood tag. 283 do not,
because they sit outside the 11 mapped neighborhoods. Production has the same shape, worse: 1,201
tagged out of 7,199. Any neighborhood figure you report has to say which population it covers.

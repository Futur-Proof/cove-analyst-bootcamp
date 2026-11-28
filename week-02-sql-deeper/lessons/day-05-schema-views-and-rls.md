# Week 2, Day 5: Schema design, views and row-level security

**3 hours.** The last SQL day. Today the schema you have been querying for 2 weeks stops being
scenery and becomes a set of decisions you can defend.

By the end you will be able to read any table definition and say what the designer was protecting
against, and you will have written the data dictionary that Cove's onboarding document asks you for
in week 2.

---

## 0:00 to 0:10, Why this matters at Cove

Three things in Cove's own documentation that nobody has explained to you yet:

> "`id` is the RentCast listing ID, **which is why re-loading never creates duplicates**."
>
> "`property_type` must be House or Townhome. **Bad rows are rejected, not silently stored.**"
>
> "The `rentcast_pulls` log **looks empty from the public API, but that is by design**: row-level
> security hides it from the public key."

Each of those is a deliberate design decision that prevents a specific disaster. Today you learn what
each one is, and you will deliberately trigger all 3 so you have seen the error messages before you
meet them at 11pm.

You also get the week 2 deliverable: a data dictionary. One line per column, its meaning, its type,
its source field in RentCast, and its known gaps. Nobody has written one, every number you produce
depends on it, and it is the single most valuable document a new analyst can leave behind.

---

## 0:10 to 1:00, Concepts

### A schema is a set of promises

Every line of a `create table` statement is a promise the database will keep on your behalf, forever,
no matter who writes the next loader. Read `cove/sql/00-schema.sql` with that in mind and it stops
being boilerplate.

```sql
create table public.rental_listings (
    id                text        primary key,
    price             integer     not null,
    bedrooms          integer,
    property_type     text        not null,
    hood              text        references public.neighborhoods (slug),
    raw               jsonb,
    created_at        timestamptz not null default now(),

    constraint rental_listings_property_type_check
        check (property_type in ('House', 'Townhome', 'Villa')),
    constraint rental_listings_price_positive
        check (price > 0)
);
```

| Promise | What it prevents |
| --- | --- |
| `primary key` | Two rows for the same listing. And it is what makes upsert possible |
| `not null` on `price` | A listing with no price silently counted as 0 |
| `bedrooms` nullable | A fabricated 0 where the real answer is "unknown" |
| `references neighborhoods(slug)` | A `hood` value that matches no real neighborhood |
| `check (property_type in (...))` | An apartment entering a product that is defined by not having apartments |
| `check (price > 0)` | A negative or zero rent breaking every average |
| `default now()` | A row with no idea when it arrived |

**The principle: push every rule you can into the database.** A rule in your Python loader protects
you until someone writes a second loader, or runs a manual `insert`, or uses the Supabase table
editor. A rule in the schema protects you from all of those, including from yourself in 6 months.

### Picking a type

| Need | Use | Not |
| --- | --- | --- |
| Money, whole dollars | `integer` | `float`. Binary floating point cannot represent 0.1 exactly |
| Money, with cents | `numeric(12,2)` or integer cents | `float`, ever |
| A count | `integer` | `text` |
| A measured decimal | `numeric(3,1)` | `real` |
| A date with no time | `date` | `timestamp` |
| When something happened | `timestamptz` | `timestamp` |
| True or false | `boolean` | `text` holding `'Y'`/`'N'` |
| A short code | `text` | `varchar(10)`. In Postgres there is no performance difference and the limit only causes failed inserts later |
| A closed set of values | `text` + `check`, or an `enum` | An integer with a lookup table in your head |
| An API payload you may need later | `jsonb` | `text`. `jsonb` is parsed, indexable and queryable |
| A list of tags | `text[]` or a child table | A comma-separated string |

**Gotcha 1: never store money as `float`.** `0.1 + 0.2` is `0.30000000000000004`. Over a million rows
the error accumulates and reconciliation fails by amounts nobody can trace. Cove stores `price` as an
`integer` number of whole dollars for exactly this reason.

**Gotcha 2: `varchar(n)` buys you nothing in Postgres except a future failed insert.** There is no
space saving and no speed difference. Use `text`, and enforce real rules with a `check` if you need
one.

**Gotcha 3: `timestamp` without a zone is a bug with a delay on it.** It stores "14:30" with no
statement of where. Use `timestamptz`, which stores an actual moment.

### `not null`, and the hardest decision in schema design

Look at the asymmetry in Cove's schema: `price` is `not null`, `bedrooms` is nullable.

That is deliberate, and it is the right call both times:

- **A listing with no price is not a listing.** Reject it at the door. If you allow it, every `avg`,
  `sum` and price filter has to think about it forever.
- **A listing with no bedroom count is still a real home.** You cannot show a price per room for it,
  but it exists, it has an address, and it is for rent. Storing `0` would be a lie that makes
  `price / bedrooms` divide by zero, and 2 weeks ago you learned exactly what that error looks like.

**The rule: `not null` when the row is meaningless without it. Nullable when "unknown" is a real and
different answer from any value you could substitute.**

And the corollary, which is the whole of week 1 day 2: **every nullable column is a trap you have
accepted on purpose.** You accepted it because a fabricated value would be worse.

### Keys

A **primary key** uniquely identifies a row. Cove uses `id text primary key`, holding RentCast's own
listing ID.

That choice has consequences, and they are all good ones:

1. **Reloading is safe.** The same listing cannot arrive twice, which is what makes upsert work.
2. **You can trace any row back to its source** without a mapping table.
3. **Joins to any future RentCast-derived data are trivial.**

The alternative, a **surrogate key** (`id bigserial primary key` plus a separate `rentcast_id`
column), is what you use when the source has no stable identifier, or when several sources feed the
same table. Cove will need that the day MLS listings arrive alongside RentCast ones.

A **foreign key** says a value must exist in another table:

```sql
hood text references public.neighborhoods (slug)
```

This is why a typo like `'coral gables'` (with a space) is **impossible** to store. Try it:

```sql
insert into rental_listings (id, formatted_address, city, property_type, price, hood)
values ('TEST-1', 'a', 'b', 'House', 3000, 'coral gables');
-- ERROR: insert or update on table "rental_listings" violates foreign key
--        constraint "rental_listings_hood_fkey"
```

**Gotcha 4: a foreign key column still allows NULL.** `references` means "must exist **if present**".
283 of our 400 rows have a NULL `hood` and that is perfectly legal. If you want it mandatory you need
`not null` as well, and Cove deliberately does not, because most homes genuinely have no
neighborhood.

**Gotcha 5: Postgres does not index a foreign key column automatically.** It indexes the primary key
on the referenced side, not the referencing column. Yesterday's `rental_listings_hood_idx` exists
because somebody added it on purpose.

### Check constraints, and the one that defines Cove's product

```sql
constraint rental_listings_property_type_check
    check (property_type in ('House', 'Townhome', 'Villa'))
```

Try to insert a condo:

```sql
insert into rental_listings (id, formatted_address, city, property_type, bedrooms, price)
values ('X1', 'a', 'b', 'Condo', 2, 2000);
```

```
ERROR: new row for relation "rental_listings" violates check constraint
       "rental_listings_property_type_check"
DETAIL: Failing row contains (X1, a, b, FL, null, null, null, Condo, 2, ...)
```

**That error is Cove's brand position, enforced in the database.** "Houses, townhomes and villas
only, never apartments or condos" is the thing that makes Cove the only choice for its customer. A
loader bug that lets condos in would quietly destroy the product, and the schema makes that
impossible rather than unlikely.

Note what the error gives you: the constraint name and the entire failing row. That is enough to
debug it without reproducing anything, which is why naming your constraints is worth the typing.
Unnamed constraints get names like `rental_listings_check1`, and in a file with 4 of them you will not
know which fired.

### Views

A **view** is a saved query that behaves like a table.

```sql
create or replace view public.homes_for_rent as
select l.id, l.price, round(l.price::numeric / nullif(l.bedrooms, 0), 0) as per_room, ...
from public.rental_listings l
left join public.neighborhoods n on n.slug = l.hood
where l.status = 'Active';
```

It stores no data. Every time you query it, Postgres runs the underlying query.

What `homes_for_rent` buys Cove, and these are the 4 reasons to make any view:

1. **One definition of "the homes we list".** Active only. Nobody has to remember, and nobody can
   forget. If the definition changes, it changes in 1 place.
2. **One definition of `per_room`.** The cast, the `nullif`, the rounding, written once. 6 different
   analysts cannot produce 6 slightly different price-per-room figures.
3. **A smaller public surface.** The view omits `raw`, `created_at`, `updated_at` and `status`. The
   browser gets what it needs and nothing else.
4. **The API comes free.** Supabase exposes views as REST endpoints, so defining a view publishes an
   endpoint with no deploy.

**Gotcha 6: a view is not a cache.** It re-runs every time. A view over a slow query is a slow query
with a friendlier name, and `EXPLAIN` on the view shows you the full underlying plan, which is how
you find out.

**Gotcha 7: `create or replace view` cannot change, reorder or remove existing columns.** You can add
columns at the end. Anything else needs `drop view` then `create`, and the drop fails if something
else depends on it. This is a real constraint on how you evolve a schema, and it is why a view's
column list deserves thought on day 1.

**Gotcha 8: a view only appears in Supabase's REST API if the role has `select` on it.** An endpoint
404ing on a view that definitely exists is almost always a missing `grant`.

### Materialized views, which are a cache

```sql
create materialized view public.neighborhood_stats_cached as
select
    n.slug,
    n.name,
    count(h.id)                                                   as homes,
    percentile_cont(0.5) within group (order by h.per_room)        as median_per_room
from public.neighborhoods n
left join public.homes_for_rent h on h.hood = n.slug
group by n.slug, n.name;

create unique index on public.neighborhood_stats_cached (slug);
```

A **materialized view** computes its query once and **stores the result**. Queries against it are as
fast as a small table, because that is what it is.

The price is staleness. It does not update when the underlying data changes. You refresh it:

```sql
refresh materialized view public.neighborhood_stats_cached;                   -- locks readers
refresh materialized view concurrently public.neighborhood_stats_cached;      -- does not
```

| | View | Materialized view |
| --- | --- | --- |
| Stores data | No | Yes |
| Always current | Yes | No, only as of the last refresh |
| Query speed | Same as the underlying query | Fast, it is a table |
| Can be indexed | No | Yes |
| Needs refreshing | No | Yes, and you must schedule it |

**Gotcha 9: `refresh ... concurrently` requires a unique index on the materialized view.** Without
one you get an error, and the non-concurrent refresh takes an exclusive lock, so every reader blocks
for its duration. On a web page's data source that is an outage.

**When Cove should use one:** the neighborhood cards. They involve a percentile over a join, they
change at most once per RentCast pull (about twice a month), and they are read on every page view.
Computing them on every visit is waste. Refreshing them after each pull is 1 line in the loader.

**When not to:** anything a user expects to be live. `/homes` reads 7,199 rows directly and must be
current, because a listing that was rented this morning should not appear.

### Roles and row-level security

This is the part that confuses everyone, because there are **2 independent mechanisms** and the
failure modes look nothing alike.

#### Mechanism 1: grants. "May this role touch this table at all?"

```sql
grant select on public.rental_listings to anon;
```

No grant means **permission denied**:

```sql
set role anon;
select count(*) from public.rentcast_pulls;
-- ERROR: permission denied for table rentcast_pulls
```

An error. Loud, obvious, easy to diagnose.

#### Mechanism 2: row-level security. "Which rows may this role see?"

```sql
alter table public.rental_listings enable row level security;

create policy listings_public_read
    on public.rental_listings
    for select
    to anon
    using (status = 'Active');
```

Now the `anon` role sees only Active rows, automatically, in every query, with no `where` clause:

```sql
set role anon;
select count(*) from public.rental_listings;   -- 364, not 400
reset role;
select count(*) from public.rental_listings;   -- 400
```

**The same query, 2 different answers, depending on who asked.** That is RLS, and it is how Supabase
can hand a key to a browser safely.

#### And the combination that catches everybody

**RLS enabled, with a grant, and no policy, returns zero rows.** Not an error:

```sql
grant select on public.quiz_responses to anon;   -- the role may touch the table
set role anon;
select count(*) from public.quiz_responses;      -- 0
reset role;
select count(*) from public.quiz_responses;      -- 260
```

**Gotcha 10, the most confusing behaviour in Postgres for a new analyst: RLS with no matching policy
returns an empty result, silently.** No error, no warning, no permission message. Just zero rows,
which reads exactly like "there is no data".

This is the explanation for the line in Cove's documentation:

> The `rentcast_pulls` log looks empty from the public API, but that is by design.

It is not a bug and it is not broken. It is security working. The table is read with the database
connection instead of the public key.

**The diagnostic, worth memorising:**

| Symptom | Cause | Fix |
| --- | --- | --- |
| `permission denied for table x` | No `grant` for that role | `grant select on x to role` |
| 0 rows, no error, data definitely exists | RLS on, no matching policy | Add a policy, or query as a role that bypasses RLS |
| Fewer rows than expected, consistently | RLS policy filtering them | Read the policy's `using` clause |
| Right answer as owner, wrong as the app | You tested as the wrong role | `set role` and test as the app does |

**Gotcha 11: the table owner bypasses RLS by default.** So you will test a query, see 400 rows, ship
it, and the website shows 364. Always test with `set role anon;` before you believe an RLS setup
works. In Supabase, use the API with the anon key rather than the SQL editor, which runs as a
privileged role.

### Upsert: `on conflict do update`

This is what makes Cove's loader safe to run twice, and it is the single most useful write pattern
you will learn.

```sql
insert into rental_listings (id, formatted_address, city, property_type, bedrooms, price, status)
values ('RC-00001', 'CHANGED', 'Hialeah', 'House', 3, 9999, 'Active')
on conflict (id) do update
set price      = excluded.price,
    updated_at = now();
```

Read it as: insert this row; if a row with that `id` already exists, update these columns instead.

- `on conflict (id)` names the constraint that might be violated. It must be a primary key or unique
  constraint.
- `excluded` is the row you **tried** to insert. So `excluded.price` is the new value, and `price`
  on its own would be the existing one.

Run it against our sandbox and check what happened:

| Before | After |
| --- | --- |
| price 4175, address `137 NW 14 Ave, Hialeah, FL` | price **9999**, address **unchanged** |

**Gotcha 12: `do update set` only updates the columns you list.** The address stayed as it was, even
though the insert supplied `'CHANGED'`. That is usually what you want (refresh the volatile fields,
leave the rest) but it is not obvious, and a loader that forgets a column will keep a stale value
forever with nothing to indicate it.

The other forms:

```sql
on conflict (id) do nothing          -- skip duplicates silently
on conflict (id) do update set ...   -- refresh
on conflict do nothing               -- skip on ANY constraint violation. Too broad. Avoid
```

**Gotcha 13: `on conflict do nothing` with no target swallows every constraint violation**, including
the check constraint that was protecting you from condos. Always name the conflict target.

**Why this matters more than it looks:** a job you can run twice with no consequence is called
**idempotent**, and it is the difference between a pipeline you can retry and a pipeline you have to
reason about at 2am. Week 3 day 5 builds the loader around this.

### Finding out what the schema actually says

```sql
-- In psql
\d rental_listings

-- Portable, and works in the Supabase editor
select column_name, data_type, is_nullable, column_default
from information_schema.columns
where table_schema = 'public' and table_name = 'rental_listings'
order by ordinal_position;

-- Constraints
select conname, pg_get_constraintdef(oid)
from pg_constraint
where conrelid = 'public.rental_listings'::regclass;

-- Column comments, which are the cheapest documentation there is
select
    c.column_name,
    c.data_type,
    c.is_nullable,
    col_description('public.rental_listings'::regclass, c.ordinal_position) as comment
from information_schema.columns c
where c.table_schema = 'public' and c.table_name = 'rental_listings'
order by c.ordinal_position;
```

That last query is the skeleton of your data dictionary. `cove/sql/00-schema.sql` already has
`comment on column` statements for the important ones, and today you write the rest.

> **Update your artifacts, and this is the big one.** The "Cove data model" page gets finished today:
> all 4 tables and 2 views, every relationship labelled by its key, every nullable column marked, row
> counts on each box, and a note on which objects are stored versus derived. Add the RLS layer as a
> visible thing: which role can see what. You will hand this page to the next analyst.

---

## 1:00 to 1:45, Walk through

```sql
-- 1. Read the schema the database actually has
select column_name, data_type, is_nullable, column_default
from information_schema.columns
where table_schema = 'public' and table_name = 'rental_listings'
order by ordinal_position;

-- 2. Read the constraints
select conname, pg_get_constraintdef(oid)
from pg_constraint
where conrelid = 'public.rental_listings'::regclass
order by conname;

-- 3. Break the check constraint on purpose
insert into rental_listings (id, formatted_address, city, property_type, bedrooms, price)
values ('X1', 'a', 'b', 'Condo', 2, 2000);
-- ERROR: violates check constraint "rental_listings_property_type_check"
-- Read the DETAIL line. It gives you the whole failing row.

-- 4. Break the foreign key on purpose
insert into rental_listings (id, formatted_address, city, property_type, price, hood)
values ('X2', 'a', 'b', 'House', 3000, 'coral gables');
-- ERROR: violates foreign key constraint. Note the space in 'coral gables'.
-- A typo that would have silently created a phantom neighborhood is impossible.

-- 5. Break not null
insert into rental_listings (id, formatted_address, city, property_type, bedrooms)
values ('X3', 'a', 'b', 'House', 3);
-- ERROR: null value in column "price" violates not-null constraint

-- 6. Prove the primary key stops duplicates
insert into rental_listings (id, formatted_address, city, property_type, bedrooms, price)
values ('RC-00001', 'a', 'b', 'House', 3, 3000);
-- ERROR: duplicate key value violates unique constraint "rental_listings_pkey"

-- 7. Now upsert instead. Note what changes and what does not.
select id, price, formatted_address, updated_at from rental_listings where id = 'RC-00001';

insert into rental_listings (id, formatted_address, city, property_type, bedrooms, price, status)
values ('RC-00001', 'CHANGED', 'Hialeah', 'House', 3, 9999, 'Active')
on conflict (id) do update
set price = excluded.price, updated_at = now();

select id, price, formatted_address, updated_at from rental_listings where id = 'RC-00001';
-- price changed to 9999. The address did NOT change, because do update set did
-- not list it. Gotcha 12, live.

-- Put it back.
update rental_listings set price = 4175 where id = 'RC-00001';

-- 8. Run the upsert twice and prove idempotency
select count(*) from rental_listings;   -- 400
insert into rental_listings (id, formatted_address, city, property_type, bedrooms, price, status)
values ('RC-00001', 'x', 'Hialeah', 'House', 3, 4175, 'Active')
on conflict (id) do update set price = excluded.price;
insert into rental_listings (id, formatted_address, city, property_type, bedrooms, price, status)
values ('RC-00001', 'x', 'Hialeah', 'House', 3, 4175, 'Active')
on conflict (id) do update set price = excluded.price;
select count(*) from rental_listings;   -- still 400. Ran twice, changed nothing.

-- 9. Grants: the loud failure
set role anon;
select count(*) from public.rental_listings;   -- 364. The RLS policy at work.
select count(*) from public.rentcast_pulls;    -- ERROR: permission denied
reset role;
select count(*) from public.rentcast_pulls;    -- 3

-- 10. RLS with a grant and no policy: the SILENT failure
grant select on public.quiz_responses to anon;
set role anon;
select count(*) from public.quiz_responses;    -- 0
reset role;
select count(*) from public.quiz_responses;    -- 260
revoke select on public.quiz_responses from anon;
-- 0 versus 260, no error. This is gotcha 10 and it is the one to remember.

-- 11. Read the policy that produces 364
select polname, polcmd, pg_get_expr(polqual, polrelid) as using_clause
from pg_policy
where polrelid = 'public.rental_listings'::regclass;

-- 12. A view is not a cache. Prove it.
explain (analyze) select count(*) from homes_for_rent where hood = 'kendall';
-- The plan shows the full underlying query: the scan, the join, everything.
-- A view hides complexity from the READER, never from the PLANNER.

-- 13. Build a materialized view and feel the difference
create materialized view neighborhood_stats_cached as
select
    n.slug, n.name,
    count(h.id)                                             as homes,
    percentile_cont(0.5) within group (order by h.per_room)  as median_per_room
from neighborhoods n
left join homes_for_rent h on h.hood = n.slug
group by n.slug, n.name;

create unique index neighborhood_stats_cached_slug_idx
    on neighborhood_stats_cached (slug);

explain (analyze) select * from neighborhood_stats_cached;   -- a table scan of 12 rows
explain (analyze) select * from neighborhood_stats;          -- the whole join and percentile

-- 14. Prove it goes stale
update rental_listings set status = 'Inactive' where hood = 'kendall';
select homes from neighborhood_stats        where slug = 'kendall';  -- 0, live
select homes from neighborhood_stats_cached where slug = 'kendall';  -- 11, stale

refresh materialized view concurrently neighborhood_stats_cached;
select homes from neighborhood_stats_cached where slug = 'kendall';  -- 0, now current

-- Put it back
update rental_listings set status = 'Active'
where hood = 'kendall' and id in (select id from rental_listings where hood='kendall');
refresh materialized view concurrently neighborhood_stats_cached;

-- 15. Read the comments that already exist
select
    c.ordinal_position as pos,
    c.column_name,
    c.data_type,
    c.is_nullable,
    col_description('public.rental_listings'::regclass, c.ordinal_position) as comment
from information_schema.columns c
where c.table_schema = 'public' and c.table_name = 'rental_listings'
order by c.ordinal_position;
-- A handful of columns have comments. Most do not. That gap is your deliverable.
```

---

## 1:45 to 2:40, Your turn

`week-02-sql-deeper/exercises/day-05.sql`.

1. Using `information_schema` and `pg_constraint`, produce a full description of `rental_listings`:
   every column with its type and nullability, and every constraint with its definition.
2. Trigger all 4 failures and record the exact error text for each: the check constraint, the foreign
   key, a `not null`, and the primary key.
3. List the nullable columns in `rental_listings` (**there are 12**). For each, say in a comment why
   it is nullable rather than `not null`, and what a fabricated default would have broken. Group them:
   which are nullable because the source may omit them, and which because "unknown" is a genuinely
   different answer from any value you could substitute.
4. Write an upsert that refreshes `price`, `days_on_market`, `status` and `updated_at` for a listing,
   and leaves everything else alone. Run it twice and prove the row count did not change.
5. Write an upsert that **incorrectly** omits `days_on_market` from its `do update set`. Run it with a
   changed value and show that the stale value survives. In a comment, say how you would catch this
   in production.
6. Demonstrate both permission failures: `permission denied` and the silent zero rows. Record both,
   and in a comment write the 2 line diagnostic you would use to tell them apart.
7. Create a materialized view of median price per room by bedroom count, with a unique index. Make
   the underlying data change, show the view is stale, refresh it concurrently, show it is current.
8. Design a table for the "List your room" host form, which does not exist yet. It needs: a host
   name and email, a link to the home it is in, the room's monthly rent, whether the host has been
   verified, when it was submitted, and photo URLs. Write the `create table` with types, nullability,
   keys, constraints and comments. In a comment, justify every nullability decision and every check.
9. **The week 2 deliverable: the data dictionary.** Write `docs/data-dictionary.md` with one row per
   column of `rental_listings`: the column, its type, whether it can be NULL, what it means in plain
   words, its source field in the RentCast payload (look in the `raw` column), and its known gaps.
   **21 columns.** Then add 3 paragraphs: which columns you would not trust without checking, what the
   283 untagged rows mean for any neighborhood figure, and which columns go stale between pulls.

---

## 2:40 to 2:55, Check yourself

`solutions/day-05.sql`.

### Common mistakes

| What you did | What you saw | Why |
| --- | --- | --- |
| Tested an RLS setup as the owner | 400 rows, then 364 on the website | Owners bypass RLS. `set role anon` first |
| Saw 0 rows and assumed the table was empty | A wasted hour | RLS with no policy returns 0 silently |
| `grant` but no policy | 0 rows | Both mechanisms must be satisfied |
| Policy but no `grant` | `permission denied` | Grants come first. RLS filters what grants allow |
| `on conflict do nothing` with no target | A condo in the database | It swallows every constraint violation. Name the target |
| `do update set` missing a column | A stale value, forever, with no error | It only updates what you list |
| Stored money as `float` | Totals that do not reconcile | Binary floating point. Use `integer` or `numeric` |
| `varchar(20)` on an address | A failed insert in month 3 | Use `text` and a `check` if you need a rule |
| `timestamp` instead of `timestamptz` | An hour's discrepancy twice a year | No zone means no actual moment |
| `create or replace view` to remove a column | `ERROR: cannot drop columns from view` | Only additions at the end. Drop and recreate |
| `refresh materialized view concurrently` with no unique index | An error | Concurrent refresh requires one |
| Non-concurrent refresh on a live data source | Readers blocked for the duration | Use `concurrently`, with the unique index |
| Expected a view to be faster | The same plan as the underlying query | A view is not a cache. A materialized view is |

### Gotcha review

1. What are the 2 independent access mechanisms, and what does each failure look like?
2. Why does `rentcast_pulls` read as empty through the public key, and is that a bug?
3. Why is `price` `not null` but `bedrooms` nullable? What would a default of 0 break?
4. What does `excluded` refer to in an `on conflict do update`?
5. You write an upsert and forget a column in `do update set`. What happens, and when do you find out?
6. Why can money never be a `float`?
7. What is the difference between a view and a materialized view, in 1 sentence each?
8. Why does `refresh materialized view concurrently` need a unique index?
9. You test a query as the table owner and it works. Why is that not evidence the website will work?

---

## 2:55 to 3:00, Done when

- [ ] All 9 exercises done, including the host table design
- [ ] `docs/data-dictionary.md` exists, 21 columns, with the 3 paragraphs
- [ ] I have triggered all 4 constraint failures and read the error text
- [ ] I can tell `permission denied` from silent-zero-rows and name the cause of each
- [ ] The "Cove data model" artifact is finished, including the RLS layer
- [ ] `Confidence` and `Actual` set on the card
- [ ] 3 lines in `my-answers/log.md`

**Week 2 review, 20 minutes:**

- [ ] All 5 cards in **Done**
- [ ] Filter the board for `Confidence: Shaky`. Those are Monday's warm-up
- [ ] Read your 10 log entries back. Write a paragraph: what can you do today that you could not 2
      weeks ago?
- [ ] From memory, with everything closed: write the neighborhood cards query with a median, a
      minimum group size, a `left join` that keeps all 12 neighborhoods, and the provenance sentence
      that goes with it. **That is the whole of 2 weeks in one query.** If you can do it, the SQL half
      of this course worked.

### Next week

Python. The database stops being the only tool, and you learn how data gets into it in the first
place.

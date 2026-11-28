# Week 2, Day 4: Indexes and `EXPLAIN`

**3 hours.** The day you stop guessing why a query is slow.

Everything so far has been about getting the right answer. Today is about getting it in 0.5
milliseconds instead of 19, and, more importantly, about **proving** that your fix worked rather than
believing it did.

---

## 0:00 to 0:10, Why this matters at Cove

The `/homes` page reads 7,199 listings live from the database on every visit. It filters by
neighborhood, by price, by bedrooms. It sorts by price per room. It pages 24 at a time. And it does
all of that while someone stands on a street corner in Miami looking at a phone on a cellular
connection.

Every one of those operations is a decision the database makes about **how** to find your rows. Today
you learn to read that decision, and to change it.

You also learn the thing that separates people who tune queries from people who cargo-cult: you will
build an index that makes a query **slower**, see it happen in the plan, and understand why.

## First, build the big table

**400 rows cannot teach you indexing.** With 400 rows, reading the whole table is genuinely faster
than consulting any index, so Postgres correctly ignores every index you build. You would conclude
that indexes do nothing.

So today has its own table. In the Supabase SQL editor, open `cove/sql/05-big-table.sql`, paste the
whole file, and Run it once. It creates `listings_big`: **200,000 rows** of the same shape, with
**no indexes at all**, on purpose.

```sql
select count(*) from listings_big;   -- 200000
```

It builds in a few seconds. Everything today runs against it.

> **Read the comment at the top of that file before you run it.** It describes a real bug the file had
> in an earlier version: the random draws were in a `lateral` subquery, Postgres evaluated it once,
> and all 200,000 rows got the same price. A `random()` the planner can treat as constant gets folded,
> there is no error, and you end up with a perfectly uniform dataset. That is the kind of thing that
> only reveals itself when you check the distribution of data you generated, which you should always
> do.

---

## 0:10 to 1:00, Concepts

### What an index is

An index is a separate, sorted data structure that lets the database find rows without reading every
one. The useful mental model is a book's index: to find every mention of "Kendall" you can either read
all 400 pages, or look up K in the index at the back and jump to pages 73 and 211.

The default type in Postgres is a **B-tree**, which is sorted, so it can answer:

- Equality: `price = 3000`
- Ranges: `price between 3000 and 3200`, `price > 2000`
- Prefix matching, with a caveat you will meet later today
- Sorting: an `order by price` can read the index in order instead of sorting

And it **cannot** answer:

- "contains" (`like '%ter%'`), because the index is sorted by the start of the value
- Anything where you wrapped the column in a function
- A condition on the second column of a composite index without the first

### The cost of an index

An index is not free, and this is the part that gets skipped:

1. **Disk space.** An index on a text column can be a sizeable fraction of the table.
2. **Write cost.** Every `insert`, `update` and `delete` must update every affected index. A table
   with 8 indexes writes 9 structures per row. Cove's loader upserts 7,199 rows per pull, so this is
   a real cost, not a theoretical one.
3. **Planner time.** More indexes means more options to consider on every query.

**So the rule is: index what you filter, join and sort on, and nothing else.** An unused index is
pure cost. Week 2 day 5 shows you how to find them.

### `EXPLAIN` and `EXPLAIN ANALYZE`

```sql
explain select count(*) from listings_big where price between 3000 and 3200;
```

`EXPLAIN` shows the plan the database **intends** to use, with its estimates. It does not run the
query.

```sql
explain (analyze) select count(*) from listings_big where price between 3000 and 3200;
```

`EXPLAIN ANALYZE` **runs the query** and shows you the plan with real timings and real row counts
alongside the estimates.

**Gotcha 1: `EXPLAIN ANALYZE` actually executes the statement.** On a `select` that is harmless. On an
`update` or `delete` it does the thing. If you must explain a write, wrap it:

```sql
begin;
explain (analyze) delete from listings_big where price > 99999;
rollback;
```

Forgetting the `rollback` is a genuinely bad day. Many people simply never run `EXPLAIN ANALYZE` on a
write, which is a defensible policy.

### Reading a plan

Here is a real one, from this table with no indexes:

```
Finalize Aggregate  (cost=5761.23..5761.24 rows=1 width=8) (actual time=17.747..18.753 rows=1 loops=1)
  ->  Gather  (cost=5761.01..5761.22 rows=2 width=8) (actual time=17.694..18.749 rows=3 loops=1)
        Workers Planned: 2
        ->  Partial Aggregate  (cost=4761.01..4761.02 rows=1 width=8) (actual time=13.201..13.202 rows=1 loops=3)
              ->  Parallel Seq Scan on listings_big  (cost=0.00..4752.00 rows=3604 width=0) (actual time=0.038..13.044 rows=3005 loops=3)
                    Filter: ((price >= 3000) AND (price <= 3200))
                    Rows Removed by Filter: 63662
Execution Time: 18.837 ms
```

**Read it inside out and bottom up.** The most indented node runs first and passes its rows up.

| Thing in the plan | What it means |
| --- | --- |
| **`Seq Scan`** | Reading every row in the table |
| **`cost=5761.01..5761.22`** | The planner's made-up units. Startup cost, then total. Only useful for comparing 2 plans |
| **`rows=3604`** | The planner's **estimate** |
| **`actual time=17.694..18.749`** | Real milliseconds: time to first row, then to last row |
| **`rows=3005 loops=3`** | The **real** row count, per loop. 3 loops means 3 parallel workers, so about 9,015 rows total |
| **`Rows Removed by Filter: 63662`** | **The number to look for.** Rows read and then thrown away |
| **`Execution Time`** | The honest total |

**The 3 things to look at, in order:**

1. **`Rows Removed by Filter`.** This is wasted work. 63,662 rows read per worker to find 3,005. That
   ratio is the headline symptom of a missing index.
2. **Estimate versus actual rows.** `rows=3604` estimated against 3,005 actual is fine. An estimate
   off by 100x means the planner is working from stale statistics and will choose badly. The fix is
   `analyze <table>`.
3. **Which node holds the time.** In a 12 line plan, usually one node accounts for nearly all of it.

**Gotcha 2: `cost` is not milliseconds and not comparable between machines.** It is an arbitrary unit
the planner uses to choose between its own options. "Cost 5,761" means nothing on its own. Use
`actual time` for reality.

### The same query, with an index

```sql
create index lb_price_idx on listings_big (price);
analyze listings_big;

explain (analyze) select count(*) from listings_big where price between 3000 and 3200;
```

```
Aggregate  (cost=254.84..254.85 rows=1 width=8) (actual time=0.447..0.448 rows=1 loops=1)
  ->  Index Only Scan using lb_price_idx on listings_big  (cost=0.29..230.55 rows=9713 width=0) (actual time=0.013..0.248 rows=9015 loops=1)
        Index Cond: ((price >= 3000) AND (price <= 3200))
Execution Time: 0.458 ms
```

**18.837 ms to 0.458 ms. 41 times faster.** And look at what changed in the plan, because that is what
you are learning to read:

| Before | After |
| --- | --- |
| `Parallel Seq Scan` | `Index Only Scan` |
| `Filter:` | `Index Cond:` |
| `Rows Removed by Filter: 63662` | No rows removed at all |
| 3 parallel workers needed | 1 process, no parallelism needed |

**`Index Cond` versus `Filter` is the single most important distinction in this lesson.**

- **`Index Cond`** means the index **found** exactly the matching rows. No waste.
- **`Filter`** means rows were fetched and then tested and discarded. Waste.

A plan can even show both, which means the index narrowed it down and then a further condition threw
some away. That is normal and often fine. What you are hunting is a large `Rows Removed by Filter`.

**`analyze listings_big` after creating an index** updates the statistics the planner uses. Without
it, the planner may not realise the new index is worth using. Supabase and most managed Postgres run
autovacuum, which does this eventually, but after a deliberate change you do it yourself.

### The 3 scan types you will see

| Scan | When Postgres picks it | Meaning |
| --- | --- | --- |
| **`Seq Scan`** | Small table, or you are reading most of it | Read everything. Not automatically bad |
| **`Index Scan`** | Few matching rows, and you need columns not in the index | Walk the index, then fetch each row from the table |
| **`Index Only Scan`** | All the columns you asked for are in the index | Never touch the table at all. The fastest case |
| **`Bitmap Heap Scan`** | Many matching rows, scattered | Build a map of matching pages from the index, then read those pages in order |

That last one is worth recognising. From this table:

```sql
explain (analyze) select id, city, price from listings_big where price between 3000 and 3010;
```

```
Bitmap Heap Scan on listings_big  (actual time=0.280..0.605 rows=945 loops=1)
  Recheck Cond: ((price >= 3000) AND (price <= 3010))
  ->  Bitmap Index Scan on lb_price_idx  (actual time=0.236..0.236 rows=945 loops=1)
        Index Cond: ((price >= 3000) AND (price <= 3010))
Execution Time: 0.625 ms
```

It used the index to find **which pages** contain matches, then read those pages once in physical
order, which is far cheaper than jumping around for 945 individual rows. Notice it is no longer an
`Index Only Scan`, because `city` is not in the index, so the table has to be visited.

**Gotcha 3: a `Seq Scan` is not a bug.** This query uses the index and still reads almost everything:

```sql
explain (analyze) select count(*) from listings_big where price > 2000;
-- Index Only Scan ... rows=192954 ... Execution Time: 8.587 ms
```

193,000 of 200,000 rows match. When you are reading nearly the whole table, reading it sequentially is
genuinely the fastest thing to do, and a plan that chooses `Seq Scan` there is correct. **Postgres
switching to a `Seq Scan` on a wide filter is the planner being right, not the planner failing.**

### Composite indexes, and why column order is everything

```sql
explain (analyze)
select id, price from listings_big
where bedrooms = 3 and price < 3400
order by price limit 20;
```

With only `lb_price_idx` in place:

```
Limit  (actual time=8.306..8.320 rows=20 loops=1)
  ->  Index Scan using lb_price_idx on listings_big  (actual time=8.306..8.318 rows=20 loops=1)
        Index Cond: (price < 3400)
        Filter: (bedrooms = 3)
        Rows Removed by Filter: 48247
Execution Time: 8.323 ms
```

The index handled `price` (see `Index Cond`) and then **48,247 rows were fetched and thrown away** to
satisfy `bedrooms = 3`. To return 20 rows.

Now give it both columns:

```sql
create index lb_beds_price_idx on listings_big (bedrooms, price);
analyze listings_big;
```

```
Limit  (actual time=0.009..0.020 rows=20 loops=1)
  ->  Index Scan using lb_beds_price_idx on listings_big  (actual time=0.009..0.018 rows=20 loops=1)
        Index Cond: ((bedrooms = 3) AND (price < 3400))
Execution Time: 0.024 ms
```

**8.323 ms to 0.024 ms. 346 times faster.** Both conditions are now `Index Cond`, and nothing is
removed by filter.

**The column order rule: equality columns first, then range columns, then the sort column.**

`(bedrooms, price)` works because `bedrooms = 3` pins an exact position in the index, and from there
`price` is sorted, so the range and the `order by` come for free.

`(price, bedrooms)` would **not** work for this query, because once `price < 3400` opens a range, the
`bedrooms` values inside that range are scattered. A composite index can only use a prefix of its
columns, and only the last usable column may be a range.

**Gotcha 4: a composite index on `(a, b)` also serves queries on `a` alone, but never on `b` alone.**
So `(bedrooms, price)` covers `where bedrooms = 3`, and does nothing for `where price < 3400`. That
asymmetry is why column order is the whole decision, and why you need fewer indexes than you think:
one `(a, b)` index replaces a separate index on `a`.

### Things that silently disable an index

#### Wrapping the column in a function

```sql
explain (analyze) select count(*) from listings_big
where date_trunc('month', listed_date) = date_trunc('month', current_date);
```

Even with an index on `listed_date`, this gets **60 ms**, worse than the 20 ms sequential scan,
because it walks the entire index applying the function to every row. The index is on `listed_date`,
not on `date_trunc('month', listed_date)`, and those are different values.

**The fix is to rewrite the condition so the bare column faces the operator:**

```sql
explain (analyze) select count(*) from listings_big
where listed_date >= date_trunc('month', current_date);
-- Index Only Scan ... Index Cond: (listed_date >= ...) ... Execution Time: 6.794 ms
```

**60 ms to 6.8 ms**, and the condition is now an `Index Cond`.

**This is the most common accidental index killer there is**, and it hides in ordinary-looking code:

| Kills the index | Use instead |
| --- | --- |
| `where date_trunc('month', d) = ...` | `where d >= start and d < end` |
| `where upper(city) = 'MIAMI'` | `where city ilike 'miami'`, or index `upper(city)` |
| `where price::text like '3%'` | A numeric range |
| `where extract(year from d) = 2026` | `where d >= '2026-01-01' and d < '2027-01-01'` |

If you genuinely need the function, you can index the expression itself:

```sql
create index lb_month_idx on listings_big (date_trunc('month', listed_date));
```

That is an **expression index**, and it only helps queries that use that exact expression.

#### Leading wildcards, and the collation trap nobody tells you about

```sql
create index lb_address_idx on listings_big (address);
explain (analyze) select count(*) from listings_big where address like '%NW 14 Ave%';
-- Filter: (address ~~ '%NW 14 Ave%') ... Rows Removed by Filter: 66296 ... 4.151 ms
```

Expected: a leading `%` cannot use a sorted index, because the index is ordered by the start of the
value. Fine.

But now try a **prefix** match, which should work:

```sql
explain (analyze) select count(*) from listings_big where address like '137 NW%';
-- Filter: (address ~~ '137 NW%') ... Rows Removed by Filter: 66659 ... 4.940 ms
```

**Still a `Filter`, not an `Index Cond`.** The index is being scanned in its entirety and every row
tested. Why?

Because the database's collation is not `C`. In a locale-aware collation, sort order does not match
byte order, so Postgres cannot assume a prefix match corresponds to a contiguous range of the index.
The fix is an operator class:

```sql
create index lb_address_pat_idx on listings_big (address text_pattern_ops);
analyze listings_big;

explain (analyze) select count(*) from listings_big where address like '137 NW%';
```

```
Index Only Scan using lb_address_pat_idx on listings_big  (actual time=0.020..0.024 rows=23 loops=1)
  Index Cond: ((address ~>=~ '137 NW'::text) AND (address ~<~ '137 NX'::text))
  Filter: (address ~~ '137 NW%'::text)
Execution Time: 0.040 ms
```

**4.94 ms to 0.04 ms, 123 times faster**, and look at what Postgres did: it turned
`like '137 NW%'` into a range from `'137 NW'` up to `'137 NX'`. That is what a prefix match *is*, and
`text_pattern_ops` is what lets it see that.

**Gotcha 5: a plain B-tree index does not accelerate `LIKE 'prefix%'` unless you use
`text_pattern_ops`, or the database is in the `C` collation.** This costs people hours, because the
index exists, the query looks indexable, and the plan quietly says `Filter`.

For genuine "contains" search (`%middle%`) a B-tree cannot help at any collation. You need a **trigram
index**:

```sql
create extension if not exists pg_trgm;
create index lb_address_trgm_idx on listings_big using gin (address gin_trgm_ops);
```

That one does support `%anywhere%`, at the cost of a larger index and slower writes.

#### Comparing different types

`where id = '12345'` with `id` as a `bigint` usually still works, because Postgres casts the literal.
But `where some_text_column = 12345` may cast the **column** instead, which disables the index on it.
If a plan shows an unexpected `Filter` with a `::` cast inside it, that is the cause.

### Partial indexes, the best trick in this lesson

Cove's site only ever shows `Active` homes. So why index the 18,000 inactive ones?

```sql
explain (analyze) select count(*) from listings_big where status = 'Active' and price < 3000;
```

With the plain price index:

```
Bitmap Heap Scan on listings_big  (actual time=2.018..9.031 rows=34667 loops=1)
  Recheck Cond: (price < 3000)
  Filter: (status = 'Active'::text)
  Rows Removed by Filter: 3451
Execution Time: 10.136 ms
```

Now a **partial index**, which only contains the rows matching a `where` clause:

```sql
create index lb_active_price_idx on listings_big (price) where status = 'Active';
analyze listings_big;
```

```
Aggregate  (actual time=1.593..1.593 rows=1 loops=1)
  ->  Index Only Scan using lb_active_price_idx on listings_big  (actual time=0.016..0.926 rows=34667 loops=1)
        Index Cond: (price < 3000)
        Heap Fetches: 0
Execution Time: 1.599 ms
```

**10.14 ms to 1.60 ms, 6 times faster**, with an index that is 9% smaller and 9% cheaper to maintain
on every write. The `status = 'Active'` condition vanished from the plan entirely, because every row
in the index already satisfies it.

**Use a partial index whenever your application only ever queries a known subset.** Cove's real
schema does exactly this, at `cove/sql/03-indexes.sql`, and now you know why that line is there.

The catch: the query's `where` clause must **imply** the index's `where` clause. A query without
`status = 'Active'` cannot use it, and Postgres will silently fall back to a different plan.

### `analyze`, `vacuum` and stale statistics

The planner chooses based on statistics: how many rows, how many distinct values, the distribution.
If those are stale, it chooses badly, and the symptom is always the same: **estimated rows wildly
different from actual rows.**

```sql
analyze listings_big;                    -- refresh the statistics
vacuum analyze listings_big;             -- also reclaim dead rows
select relname, n_live_tup, n_dead_tup, last_analyze
from pg_stat_user_tables where relname = 'listings_big';
```

Autovacuum normally handles this. You do it manually after a bulk load, after creating an index, or
when a plan's estimates look absurd.

### Finding unused indexes

```sql
select
    relname      as table_name,
    indexrelname as index_name,
    idx_scan     as times_used,
    pg_size_pretty(pg_relation_size(indexrelid)) as size
from pg_stat_user_indexes
where schemaname = 'public'
order by idx_scan asc, pg_relation_size(indexrelid) desc;
```

`idx_scan = 0` after a representative period means that index has never been used. It is costing you
disk and write time for nothing. (Primary key indexes can show 0 and still be essential, since they
enforce uniqueness.)

> **Update your artifacts.** Add an "indexes" section to the "Cove data model" page: for each index in
> `cove/sql/03-indexes.sql`, which query it serves, and whether it is partial. Then add a small
> decision list to "How a query runs": `Index Cond` good, `Filter` with a big `Rows Removed` bad,
> `Seq Scan` on a wide filter fine.

---

## 1:00 to 1:45, Walk through

Run every one of these and read the plan before moving on. **Do not create the indexes before you
have seen the slow version.** The before-and-after is the lesson.

```sql
-- 0. Build the table, once.
--    Paste and Run cove/sql/05-big-table.sql
select count(*) from listings_big;   -- 200000

-- 1. The baseline. No indexes.
explain (analyze) select count(*) from listings_big where price between 3000 and 3200;
-- Parallel Seq Scan, Rows Removed by Filter: ~63,662, about 18.8 ms

-- 2. Add the index and look at what changed in the plan, not just the time.
create index lb_price_idx on listings_big (price);
analyze listings_big;
explain (analyze) select count(*) from listings_big where price between 3000 and 3200;
-- Index Only Scan, Index Cond, nothing removed, about 0.46 ms. 41x.

-- 3. The wide filter. The planner is right to mostly read everything.
explain (analyze) select count(*) from listings_big where price > 2000;
-- 192,954 of 200,000 rows match. About 8.6 ms, and that is fine.

-- 4. Bitmap Heap Scan: when you need columns the index does not have.
explain (analyze) select id, city, price from listings_big where price between 3000 and 3010;
-- Bitmap Index Scan feeding a Bitmap Heap Scan, with a Recheck Cond.

-- 5. The composite case. The slow version first.
explain (analyze)
select id, price from listings_big
where bedrooms = 3 and price < 3400
order by price limit 20;
-- Index Cond on price, Filter on bedrooms, Rows Removed: ~48,247. About 8.3 ms.
-- 48,000 rows fetched and discarded to return 20.

-- 6. Now both columns, in the right order.
create index lb_beds_price_idx on listings_big (bedrooms, price);
analyze listings_big;
explain (analyze)
select id, price from listings_big
where bedrooms = 3 and price < 3400
order by price limit 20;
-- Both conditions in Index Cond. About 0.024 ms. 346x.

-- 7. Gotcha 4: the composite index does nothing for price alone.
explain (analyze) select count(*) from listings_big where price < 3400;
-- Uses lb_price_idx, not lb_beds_price_idx. An index serves a PREFIX of its
-- columns, and bedrooms is the prefix here.

-- 8. The function trap. Watch the index make things worse.
create index lb_listed_idx on listings_big (listed_date);
analyze listings_big;

explain (analyze) select count(*) from listings_big
where date_trunc('month', listed_date) = date_trunc('month', current_date);
-- Index Only Scan, but with a FILTER, not an Index Cond. About 60 ms,
-- which is SLOWER than the 20 ms sequential scan was.

explain (analyze) select count(*) from listings_big
where listed_date >= date_trunc('month', current_date);
-- Index Cond. About 6.8 ms. Same answer, 9x faster, one rewrite.

-- 9. The collation trap. Prefix match that does not use the index.
create index lb_address_idx on listings_big (address);
analyze listings_big;
explain (analyze) select count(*) from listings_big where address like '137 NW%';
-- Filter, not Index Cond. Rows Removed: ~66,659. About 4.9 ms.

create index lb_address_pat_idx on listings_big (address text_pattern_ops);
analyze listings_big;
explain (analyze) select count(*) from listings_big where address like '137 NW%';
-- Index Cond: address ~>=~ '137 NW' AND address ~<~ '137 NX'
-- About 0.04 ms. 123x. Read that Index Cond: it turned a prefix into a range.

-- 10. The partial index.
explain (analyze) select count(*) from listings_big where status = 'Active' and price < 3000;
-- Bitmap Heap Scan with a Filter on status. About 10.1 ms.

create index lb_active_price_idx on listings_big (price) where status = 'Active';
analyze listings_big;
explain (analyze) select count(*) from listings_big where status = 'Active' and price < 3000;
-- Index Only Scan, Heap Fetches: 0, and status has VANISHED from the plan.
-- About 1.6 ms, from a smaller and cheaper index.

-- 11. What have you actually built, and is any of it unused?
select
    indexrelname as index_name,
    idx_scan     as times_used,
    pg_size_pretty(pg_relation_size(indexrelid)) as size
from pg_stat_user_indexes
where relname = 'listings_big'
order by idx_scan asc;
-- You created 6 indexes today. Look at which ones earned their keep.
```

---

## 1:45 to 2:40, Your turn

`week-02-sql-deeper/exercises/day-04.sql`. Every answer is a plan plus a number, so **record the
execution time and the scan type for both the before and the after.**

1. Drop every index you created in the walk through, then `analyze`. Run the price range query and
   record the baseline plan and time. In a comment, give the `Rows Removed by Filter` number and say
   what ratio of useful to wasted work it represents.
2. Build the minimum set of indexes to make this fast, and prove it:
   `where hood = 'kendall' and bedrooms >= 3 order by price limit 24`. In a comment, justify your
   column order.
3. Write a query filtering on `listing_office` and `days_on_market` that shows a large
   `Rows Removed by Filter`. Then fix it with one index and record both times.
4. Build an index that makes a query **slower** and show it in the plan. Explain in a comment what
   happened. (The function trap from the walk through is one route. Find another.)
5. Make this use an index: `where address like 'Ter%'`. Then explain in a comment why the obvious
   index did not work.
6. Make a "contains" search on `address` fast. You will need an extension. Record the index size and
   say in a comment what you traded away.
7. Build a partial index serving the real `/homes` query
   (`status = 'Active'`, a price range, ordered by price) and compare it against the equivalent full
   index: both plans, both times, and both index sizes from `pg_relation_size`.
8. Run the unused-index query. List any index with `idx_scan = 0`, and in a comment say which you
   would drop and which you would keep anyway, with reasons.
9. **The real deliverable.** Open `cove/sql/03-indexes.sql`. For each of the 7 indexes in it, write
   one line: which query shape it serves, whether it is the right column order, and whether it is
   justified. Name at least one you would change or remove, with evidence from today.

---

## 2:40 to 2:55, Check yourself

`solutions/day-04.sql`.

### Common mistakes

| What you did | What you saw | Why |
| --- | --- | --- |
| Tried to learn indexing on the 400 row table | Every index ignored | `Seq Scan` genuinely wins on 400 rows. Use `listings_big` |
| Created the index before seeing the slow plan | No evidence it helped | The before-and-after is the point |
| Forgot `analyze` after creating an index | Index unused, or a bad plan | Statistics were stale |
| Read `cost` as milliseconds | Wrong conclusions | `cost` is arbitrary planner units. Use `actual time` |
| Saw `Seq Scan` and assumed a bug | Added an index Postgres then ignored | On a wide filter, sequential is correct |
| Composite index in the wrong order | Still a big `Rows Removed by Filter` | Equality first, then range, then sort |
| Indexed column b separately, having `(a, b)` | A redundant index with write cost | `(a, b)` already serves `a` alone |
| `where date_trunc(...) = ...` with an index on the raw column | A `Filter` and a time 3x worse | The function changes the value. Rewrite as a range |
| Expected a B-tree to serve `like 'pre%'` | A `Filter`, not an `Index Cond` | Non-`C` collation. Needs `text_pattern_ops` |
| Expected any B-tree to serve `like '%mid%'` | A full scan | Only a trigram GIN index can do contains |
| `EXPLAIN ANALYZE` on a `delete` | Rows deleted | It executes. Wrap in `begin` / `rollback` |
| Indexed everything | Slow writes, big disk, same reads | Index what you filter, join and sort on. Nothing else |

### Gotcha review

1. What is the difference between `Index Cond` and `Filter`, and which one are you hunting?
2. Why is `Rows Removed by Filter` the first number to look at?
3. Why is a `Seq Scan` on `price > 2000` the correct plan?
4. For `where a = 1 and b < 10 order by b`, what column order, and why not the reverse?
5. Your index on `(bedrooms, price)` exists. Does `where price < 3400` use it? Why not?
6. Name 3 ways to silently disable an index you already have.
7. Why does `like '137 NW%'` not use a plain B-tree index here, and what fixes it?
8. What does a partial index buy you, and what is the condition for a query to be able to use it?
9. A plan estimates 400 rows and actually returns 190,000. What do you run?

---

## 2:55 to 3:00, Done when

- [ ] All 9 exercises done, with before-and-after plans and times recorded
- [ ] I can read a plan and point at the node holding the time
- [ ] I know the difference between `Index Cond` and `Filter` without thinking
- [ ] I have made a query slower with an index, on purpose, and understand why
- [ ] The "Cove data model" artifact has an indexes section tied to real queries
- [ ] `Confidence` and `Actual` set on the card
- [ ] 3 lines in `my-answers/log.md`

**Move the card to Review, then Done.**

### Tomorrow

Schema design, views, materialized views and row-level security. The last SQL day, and the one that
explains every design decision you have been querying for 2 weeks.

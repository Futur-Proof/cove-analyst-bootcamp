-- Week 2, Day 4 solutions
--
-- Your execution times will differ from mine. Hardware, cache state and
-- whether the table is warm all move them. What must match is the SHAPE of the
-- plan: the scan type, Index Cond versus Filter, and Rows Removed by Filter.
-- Judge yourself on the shape, not the milliseconds.

-- ---------------------------------------------------------------------------
-- 1. Reset and baseline.
drop index if exists lb_price_idx;
drop index if exists lb_beds_price_idx;
drop index if exists lb_listed_idx;
drop index if exists lb_address_idx;
drop index if exists lb_address_pat_idx;
drop index if exists lb_active_price_idx;
drop index if exists lb_address_trgm_idx;
drop index if exists lb_month_idx;
analyze listings_big;

explain (analyze) select count(*) from listings_big where price between 3000 and 3200;

-- Parallel Seq Scan, Rows Removed by Filter: about 63,662 per worker,
-- 3 workers, roughly 18.8 ms.
--
-- The ratio: about 9,015 rows matched out of 200,000 read. 4.5% useful,
-- 95.5% wasted. Put another way, the database read and discarded 21 rows for
-- every 1 it kept.
--
-- That ratio is the whole case for an index, and it is why Rows Removed by
-- Filter is the first thing to look at in any plan. A number in the tens of
-- thousands next to a small result is a missing index, almost every time.


-- ---------------------------------------------------------------------------
-- 2. hood = 'kendall' and bedrooms >= 3 order by price limit 24.
explain (analyze)
select id, price, bedrooms from listings_big
where hood = 'kendall' and bedrooms >= 3
order by price limit 24;
-- Baseline: Seq Scan, large Rows Removed.

create index lb_hood_beds_price_idx on listings_big (hood, bedrooms, price);
analyze listings_big;

explain (analyze)
select id, price, bedrooms from listings_big
where hood = 'kendall' and bedrooms >= 3
order by price limit 24;

-- ONE index, 3 columns. Column order justification:
--
--   hood      EQUALITY, so it goes first. hood = 'kendall' pins an exact
--             position in the index, and everything after it is sorted within
--             that neighborhood.
--   bedrooms  RANGE (>= 3), so it goes after all equality columns. It can use
--             the index to find the start of the range.
--   price     the SORT column, last. Within a (hood, bedrooms) prefix the
--             index is already ordered by price, so "order by price limit 24"
--             can read the first 24 entries and stop. No sort step at all.
--
-- The rule: equality, then range, then sort.
--
-- A subtlety worth knowing: because bedrooms is a RANGE rather than an
-- equality, price is not perfectly ordered across the whole matching set, so
-- Postgres may still need a sort. If this query were the critical one and
-- bedrooms >= 3 were really "3 or more of anything", an index on
-- (hood, price) with bedrooms as a filter can beat it, because the sort
-- disappears entirely and the discarded rows are few. Measure both. The rule
-- gets you the right first guess; EXPLAIN settles it.
--
-- One index, not three. A separate index on hood and another on bedrooms would
-- cost 3x the write overhead and serve this query worse, because Postgres
-- would have to combine them with a bitmap AND.


-- ---------------------------------------------------------------------------
-- 3. listing_office and days_on_market.
explain (analyze)
select count(*) from listings_big
where listing_office = 'Keyes Company' and days_on_market > 120;
-- Baseline: Parallel Seq Scan, Rows Removed by Filter in the tens of thousands.

create index lb_office_dom_idx on listings_big (listing_office, days_on_market);
analyze listings_big;

explain (analyze)
select count(*) from listings_big
where listing_office = 'Keyes Company' and days_on_market > 120;
-- Index Only Scan, both conditions in Index Cond, Rows Removed: 0.

-- Equality (listing_office) first, range (days_on_market) second. Same rule as
-- exercise 2.
--
-- This is the index behind the real outreach query from week 1 day 3: find the
-- offices whose homes are sitting. On 400 rows it did not matter. On 7,199 it
-- is noticeable. On 200,000 it is the difference between a page that loads and
-- one that times out.
--
-- Note "Index Only Scan": the query only needs count(*), and both columns in
-- the condition are in the index, so the table is never touched. Add
-- "select id, price" and it becomes an Index Scan or a Bitmap Heap Scan,
-- because those columns are not in the index.


-- ---------------------------------------------------------------------------
-- 4. An index that makes things SLOWER.
--
-- Route A, the function trap from the walk through:
create index lb_listed_idx on listings_big (listed_date);
analyze listings_big;

explain (analyze) select count(*) from listings_big
where date_trunc('month', listed_date) = date_trunc('month', current_date);
-- About 60 ms, versus about 20 ms with NO index at all.

-- What happened: with no index, Postgres does a parallel sequential scan,
-- 3 workers reading the table in physical order, which is the fastest possible
-- way to read everything. With the index, the planner decides an Index Only
-- Scan is cheaper (the index is narrower than the table), walks the ENTIRE
-- index applying date_trunc to every row, and loses the parallelism. The
-- function means the index cannot narrow anything, so it pays the index's
-- random-ish access pattern for none of its benefit.
--
-- Route B, a wide range where the index forces row-by-row access:
create index lb_price_idx on listings_big (price);
analyze listings_big;

explain (analyze) select id, city, address from listings_big where price > 2000;
-- 193,000 of 200,000 rows match, and the query needs columns not in the index.
-- Compare it to the same query with the index dropped: sequential is faster,
-- because fetching 193,000 individual rows via an index costs more than
-- reading all 200,000 pages in order.
--
-- The lesson from both routes: an index is a bet that you will read a SMALL
-- fraction of the table and that the index can narrow it. When either half of
-- that bet is false, the index is overhead. "Add an index" is not a universal
-- fix, and the plan is the only way to know.


-- ---------------------------------------------------------------------------
-- 5. where address like 'Ter%'
explain (analyze) select count(*) from listings_big where address like 'Ter%';
-- Seq Scan.

create index lb_address_idx on listings_big (address);
analyze listings_big;
explain (analyze) select count(*) from listings_big where address like 'Ter%';
-- STILL not an Index Cond. The plan shows Filter and a large Rows Removed.

create index lb_address_pat_idx on listings_big (address text_pattern_ops);
analyze listings_big;
explain (analyze) select count(*) from listings_big where address like 'Ter%';
-- Index Cond: address ~>=~ 'Ter' AND address ~<~ 'Tes'
-- Now it is a range scan, and fast.

-- Why the obvious index did not work:
--
-- A B-tree index is sorted by the column's COLLATION. This database is in a
-- locale-aware collation (en_US.UTF-8 or similar), where sort order does not
-- match byte order: case, accents and punctuation are weighted by locale
-- rules. So Postgres cannot assume that every string starting 'Ter' occupies
-- one contiguous stretch of the index, and without that guarantee a prefix
-- match is not a range scan.
--
-- text_pattern_ops builds the index with plain byte comparison instead. Now
-- 'Ter%' IS a contiguous range, and Postgres rewrites the LIKE into
-- >= 'Ter' and < 'Tes', which is exactly what you see in the Index Cond.
--
-- Why this costs people hours: the index exists, the query looks indexable,
-- nothing errors, and the only evidence is the word "Filter" where you
-- expected "Index Cond". If the database were in the C collation it would have
-- worked with the plain index, which is why half the advice on the internet
-- about this is right and half is wrong.
--
-- Note the trade: a text_pattern_ops index does NOT serve ordinary
-- "order by address" or "where address = x" sorting correctly for display, so
-- you sometimes need both. Only do that if both are hot.


-- ---------------------------------------------------------------------------
-- 6. Contains search.
create extension if not exists pg_trgm;
create index lb_address_trgm_idx on listings_big using gin (address gin_trgm_ops);
analyze listings_big;

explain (analyze) select count(*) from listings_big where address like '%NW 14%';
-- Bitmap Index Scan on the trigram index, then a recheck. Fast.

select pg_size_pretty(pg_relation_size('lb_address_trgm_idx')) as trgm_size,
       pg_size_pretty(pg_relation_size('lb_address_idx'))      as btree_size,
       pg_size_pretty(pg_relation_size('listings_big'))        as table_size;

-- What you traded away:
--
--   SIZE. A GIN trigram index stores every 3 character sequence in every
--   value. It is several times larger than the equivalent B-tree, and can
--   approach the size of the table itself.
--
--   WRITE SPEED. Every insert and update has to decompose the string into
--   trigrams and update many index entries. On Cove's loader, which upserts
--   7,199 rows per pull, that is a real cost.
--
--   It is also approximate: the index finds CANDIDATE rows by trigram overlap,
--   then Postgres rechecks each one against the actual LIKE. That recheck step
--   is why the plan shows a Bitmap Heap Scan with a Recheck Cond.
--
-- When it is worth it: a user-facing search box, where "contains" is what
-- people expect and a 4 second query is unacceptable. When it is not: an
-- internal query that runs twice a day, where 5 seconds is fine and the write
-- overhead is not.


-- ---------------------------------------------------------------------------
-- 7. Partial versus full index for the real /homes query.
-- Full:
create index lb_full_price_idx on listings_big (price);
analyze listings_big;
explain (analyze)
select id, price from listings_big
where status = 'Active' and price between 2500 and 3500
order by price;

-- Partial:
create index lb_part_price_idx on listings_big (price) where status = 'Active';
analyze listings_big;
explain (analyze)
select id, price from listings_big
where status = 'Active' and price between 2500 and 3500
order by price;

select pg_size_pretty(pg_relation_size('lb_full_price_idx')) as full_size,
       pg_size_pretty(pg_relation_size('lb_part_price_idx')) as partial_size;

-- The partial index is faster AND smaller. Three things to notice:
--
-- 1. status VANISHES from the plan. With the full index, status = 'Active' has
--    to be applied as a Filter after the index narrows by price, discarding
--    about 9% of what it fetched. With the partial index, every entry already
--    satisfies it, so there is nothing to filter.
--
-- 2. Heap Fetches: 0 is possible with the partial index. All the information
--    needed is in the index, so the table is never read.
--
-- 3. It is about 9% smaller, because the 18,000 Inactive rows are simply not
--    in it. Which also means 9% less work on every single write.
--
-- The condition for a query to use it: the query's WHERE must IMPLY the
-- index's WHERE. "status = 'Active'" does. "status in ('Active','Inactive')"
-- does not, and neither does a query with no status condition at all, which
-- will silently use a different plan. Partial indexes are excellent when the
-- application always filters the same way, and invisible when it does not.
--
-- Cove's real schema does exactly this, at cove/sql/03-indexes.sql:
--     create index rental_listings_active_price_idx
--         on public.rental_listings (price) where status = 'Active';
-- The site only ever shows Active homes, so the other rows have no business
-- being in the index.


-- ---------------------------------------------------------------------------
-- 8. Unused indexes.
select
    indexrelname as index_name,
    idx_scan     as times_used,
    pg_size_pretty(pg_relation_size(indexrelid)) as size
from pg_stat_user_indexes
where relname = 'listings_big'
order by idx_scan asc, pg_relation_size(indexrelid) desc;

-- What to drop: anything with idx_scan = 0 that you created speculatively.
-- After today that probably includes lb_address_idx (superseded by
-- lb_address_pat_idx and lb_address_trgm_idx) and lb_full_price_idx
-- (superseded by the partial one for the query that matters).
--
-- What to keep despite idx_scan = 0:
--
--   The PRIMARY KEY index. It enforces uniqueness, so dropping it changes the
--   table's correctness, not just its speed. It can show 0 scans and still be
--   load-bearing.
--
--   A unique constraint's index, for the same reason.
--
--   An index serving a query that only runs monthly. idx_scan counts since the
--   statistics were last reset, so a quarterly report's index looks unused for
--   89 days out of 90. Check how long the counters have been accumulating
--   before you believe them:
--       select stats_reset from pg_stat_database where datname = current_database();
--
--   An index on a foreign key column that prevents a slow cascade on delete.
--
-- The honest process: list the zero-scan indexes, work out which query each was
-- built for, and only drop the ones where you can name the query and confirm
-- it no longer runs. "idx_scan = 0, drop it" is how people delete the index
-- behind the one report that matters to the CFO.


-- ---------------------------------------------------------------------------
-- 9. Reviewing cove/sql/03-indexes.sql.
--
--  1. rental_listings_hood_idx on (hood)
--     Serves: the /homes neighborhood filter, and joins to neighborhoods.
--     Order: single column, nothing to get wrong.
--     Justified: yes, but see the note below.
--
--  2. rental_listings_price_idx on (price)
--     Serves: price range filters and order by price.
--     Justified: PARTLY REDUNDANT. The partial index (6) serves the same
--     queries better for the only population the site shows. This is my
--     candidate for removal.
--
--  3. rental_listings_beds_price_idx on (bedrooms, price)
--     Serves: "3+ bedrooms under $4,000", the single most common Cove query.
--     Order: equality-ish then range then sort. Correct.
--     Justified: yes. Also makes index 2 redundant for any query that filters
--     bedrooms first.
--
--  4. rental_listings_listed_date_idx on (listed_date desc)
--     Serves: the default "newest first" sort, which every page uses.
--     Justified: yes. The explicit DESC matters: it lets the index be read
--     forwards for the common sort instead of backwards.
--
--  5. rental_listings_lat_lng_idx on (latitude, longitude)
--     Serves: the map's bounding box query.
--     WOULD CHANGE. A composite B-tree on two coordinates can only narrow by
--     latitude; longitude inside that latitude range is scattered, so the
--     second column does almost nothing. A bounding box is a 2 dimensional
--     query and B-trees are 1 dimensional. The right tool is PostGIS with a
--     GiST index on a geography column, or at minimum a GiST index on a point.
--     Evidence from today: this is the same failure as a range column followed
--     by anything else, where the trailing columns stop narrowing.
--
--  6. rental_listings_active_price_idx on (price) where status = 'Active'
--     Serves: every /homes query, since the site only shows Active homes.
--     Justified: yes, and it is the best index in the file. Exercise 7 measured
--     it: faster, 9% smaller, and 9% cheaper on every write.
--
--  7. rental_listings_raw_gin_idx using gin (raw)
--     Serves: searching inside the raw RentCast JSON.
--     QUESTIONABLE. GIN on a jsonb column holding a full API payload is large
--     and expensive to maintain on every upsert, and nothing in the current
--     application queries inside raw. I would check idx_scan on it before a
--     pull, and if it is 0 after a month, drop it and recreate it the day
--     someone actually needs to query the payload.
--
-- The one I would change: index 5, the lat/lng composite, because it does not
-- do what its name implies and the map is a core feature.
-- The one I would remove: index 2, the full price index, as redundant against
-- indexes 3 and 6.
--
-- How I would prove both before touching anything: run the real /homes queries
-- against production-sized data with EXPLAIN ANALYZE, check idx_scan for each
-- index over a representative week, and only then propose the change. Removing
-- an index is a 1 second operation and rebuilding it on a large table is not,
-- so the evidence comes first.

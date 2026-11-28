-- Week 1, Day 5 solutions

-- ---------------------------------------------------------------------------
-- 1. Scalar subquery, below average. 192.
select count(*)
from rental_listings
where status = 'Active'
  and price < (select avg(price) from rental_listings where status = 'Active');

-- 192 below, 172 above, 364 Active. 192 + 172 = 364, so nothing fell through
-- the gap, which means no Active home sits exactly on the average. Checking
-- that two halves reconcile to the whole is a 5 second habit worth keeping.


-- ---------------------------------------------------------------------------
-- 2. The same thing as a CTE.
with market as (
    select avg(price) as avg_price
    from rental_listings
    where status = 'Active'
)
select count(*)
from rental_listings l
cross join market m
where l.status = 'Active'
  and l.price < m.avg_price;

-- Which one goes in a report: the CTE.
--
-- Not because it is shorter, it is longer. Because the filter condition
-- "Active" appears ONCE instead of twice. In the subquery version the same
-- condition is written in two places, and the day someone narrows the
-- population (say, to homes with 3+ bedrooms) they will change one and not the
-- other. The query will still run. The answer will be quietly wrong.
--
-- A CTE named "market" also tells the reader what the number IS, which a bare
-- bracketed avg() does not.
--
-- cross join against a single-row CTE is the idiomatic way to attach one value
-- to every row. It cannot multiply anything, because the right side has
-- exactly 1 row.


-- ---------------------------------------------------------------------------
-- 3. Correlated subquery, above average for its own bedroom count. 149.
select count(*)
from rental_listings l
where l.status = 'Active'
  and l.price > (
      select avg(x.price)
      from rental_listings x
      where x.status  = 'Active'
        and x.bedrooms = l.bedrooms
  );

-- Why it is a better question:
--
-- Exercise 1 compares a 1 bedroom home to the average of a market that is 78%
-- three-bedroom-and-up. Nearly every 1 and 2 bedroom home is "below average",
-- and nearly every 5 bedroom home is "above average". The answer is driven
-- almost entirely by home size, which tells you nothing about pricing.
--
-- Correlating on bedrooms compares like with like: is this 3 bedroom home
-- expensive FOR A 3 BEDROOM HOME. That is the question somebody actually
-- wanted, and it is a real finding when the answer is yes.
--
-- The lesson generalises: any time you compare a row to an overall average,
-- ask what else varies between the rows. Usually the honest comparison is
-- within a group. Week 2 day 1 does this far more elegantly with
--     avg(price) over (partition by bedrooms)


-- ---------------------------------------------------------------------------
-- 4. exists, walkable neighborhoods. 67.
select count(*)
from rental_listings l
where l.status = 'Active'
  and exists (
      select 1
      from neighborhoods n
      where n.slug = l.hood
        and n.walk_score >= 70
  );

-- "select 1" because you are asking whether a row exists, not reading a value.
-- Selecting a real column would work identically and mislead the reader into
-- thinking the value matters.
--
-- 67 of 364 Active homes, which is 18%. Notice what that figure really says:
-- it is 18% of all Active homes, and 283 of those homes have no neighborhood
-- at all, so they can never qualify. Among TAGGED Active homes the share is
-- far higher. Which denominator you use changes the headline completely, and
-- the sentence you write has to name it.


-- ---------------------------------------------------------------------------
-- 5. not exists, neighborhoods with no Active listings. 1 row.
select n.slug, n.name
from neighborhoods n
where not exists (
    select 1
    from rental_listings l
    where l.hood   = n.slug
      and l.status = 'Active'
);
-- morningside | Morningside

-- The not in version, which happens to work here:
select n.slug, n.name
from neighborhoods n
where n.slug not in (
    select l.hood
    from rental_listings l
    where l.status = 'Active'
);

-- The risk: that inner query selects l.hood from a table where hood is NULL
-- for 257 Active rows. So the list it returns CONTAINS NULL.
--
-- "x not in (a, b, NULL)" can never be true. For any x, SQL can only say "x is
-- not a, x is not b, and whether x equals that unknown value is unknown", and
-- unknown is not true. So the whole condition is never true and you get ZERO
-- rows back.
--
-- It returns Morningside here only because Postgres optimises this particular
-- shape. Change the query slightly and it silently returns nothing. That is
-- the worst possible failure mode: no error, no warning, and an empty result
-- that reads as "there are none".
--
-- To make it safe you must write:
--     where l.status = 'Active' and l.hood is not null
-- inside the subquery. Or just use not exists, which needs no such care and
-- says what you mean. Use not exists.


-- ---------------------------------------------------------------------------
-- 6. Two stage CTE, rooms under 1,000. 14 rows.
with active as (
    select id, hood, city, price, bedrooms
    from rental_listings
    where status = 'Active'
),
priced as (
    select
        id,
        hood,
        city,
        price,
        bedrooms,
        round(price::numeric / nullif(bedrooms, 0), 0) as per_room
    from active
)
select id, city, coalesce(hood, 'untagged') as hood_label, bedrooms, price, per_room
from priced
where per_room < 1000
order by per_room asc;

-- 14 rows, cheapest room 905.
--
-- This is the query that was impossible on day 2. "where per_room < 1000"
-- failed then because where runs before select, so the alias did not exist
-- yet. In a CTE the column is produced by a completed stage, so the next stage
-- can filter on it like any other column. That is the single most practical
-- reason to learn CTEs.
--
-- Worth saying to a stakeholder: all 14 of these are large homes. A $905 room
-- is a 6 bedroom house at $5,400, not a cheap house. "Cheapest room" and
-- "cheapest home" are different products, and Cove sells rooms.


-- ---------------------------------------------------------------------------
-- 7. Three stage CTE, the neighborhood cards.
with active as (
    select * from rental_listings where status = 'Active'
),
priced as (
    select
        id,
        hood,
        price,
        bedrooms,
        days_on_market,
        round(price::numeric / nullif(bedrooms, 0), 0) as per_room
    from active
),
by_hood as (
    select
        hood,
        count(*)                   as homes,
        min(per_room)              as cheapest_room,
        round(avg(per_room))       as avg_per_room,
        round(avg(days_on_market)) as avg_days
    from priced
    where hood is not null
    group by hood
)
select
    n.name,
    n.walk_score,
    coalesce(b.homes, 0)  as homes,
    b.cheapest_room,
    b.avg_per_room,
    b.avg_days
from neighborhoods n
left join by_hood b on b.hood = n.slug
order by homes desc, n.name;

-- Morningside appears with homes = 0 and NULLs in the money columns, which is
-- correct: there are no homes, so there is no cheapest room. A 0 there would be
-- a lie. coalesce the COUNT, never the price.
--
-- Everything from week 1 is in this query:
--   active      day 2  filtering
--   priced      day 1  the ::numeric cast and nullif guard
--   by_hood     day 3  group by with aggregates
--   left join   day 4  from neighborhoods, so nothing is lost
--   coalesce    day 3  so a 0 count shows as 0
--   on vs where day 4  the status filter is in the CTE, not on the join


-- ---------------------------------------------------------------------------
-- 8. Temp table. ALL OF THIS IS ONE RUN.
create temp table active_big as
select
    id,
    hood,
    city,
    price,
    bedrooms,
    days_on_market,
    round(price::numeric / nullif(bedrooms, 0), 0) as per_room
from rental_listings
where status    = 'Active'
  and bedrooms >= 3;

-- a) the count
select count(*) as homes from active_big;                       -- 291

-- b) by city
select city, count(*) as homes, round(avg(per_room)) as avg_per_room
from active_big
group by city
order by homes desc;

-- c) the 5 cheapest rooms
select id, city, bedrooms, price, per_room
from active_big
order by per_room asc
limit 5;

-- Three different questions, one expensive stage computed once. In Supabase
-- the editor shows the LAST result set, so put the query you care most about
-- at the bottom.
--
-- Open a new query tab and run "select count(*) from active_big" on its own:
--     ERROR: relation "active_big" does not exist
-- New Run, new connection, new session, table gone. If that had happened
-- halfway through a real afternoon with no explanation, you would have lost an
-- hour to it.


-- ---------------------------------------------------------------------------
-- 9. Pick the right tool.
--
-- a. Percentage of Active homes above the market median.
--    SCALAR SUBQUERY, or a single-row CTE cross joined in.
--    One value, needed once, used as a threshold. A CTE named "market" reads
--    better and stops you repeating the population filter, so in anything you
--    save, prefer the CTE. (The median itself needs percentile_cont, which is
--    week 2 day 2.)
--
-- b. Listing offices with at least one home over 90 days on market.
--    EXISTS.
--    "At least one" is literally what exists() asks. It can also stop scanning
--    as soon as it finds one match, where a join-and-group-by has to count them
--    all. You do not care how many, only whether.
--
-- c. Neighborhoods with no Brightline station and no listings.
--    NOT EXISTS, plus a plain where on brightline.
--    "No listings" is an anti-join. not in would be exposed to the NULL hood
--    problem from exercise 5. The brightline condition is on the neighborhoods
--    table itself, so it is an ordinary where.
--
-- d. A 5 stage pipeline producing the final neighborhood cards.
--    CTE, 5 named stages.
--    This is exactly what CTEs are for: one statement, read top to bottom,
--    each stage named after what it produces. It can be saved, reviewed,
--    pasted into a message, and later turned into a view. Nested subqueries
--    5 deep would be unreadable and undebuggable.
--
-- e. An expensive join result sliced 6 different ways this afternoon.
--    TEMP TABLE.
--    This is the one genuine case. Compute once, query 6 times, and index it
--    if the slices are slow. The alternative is paying for the expensive stage
--    6 times over. Caveat: it must all happen in one session, which in the
--    Supabase editor means one Run, and on a read-only production connection
--    it may not be permitted at all. There, a view or a materialized view is
--    the answer, which is week 2 day 5.

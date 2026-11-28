-- Week 2, Day 1 solutions

-- 1. Over or under, for its size.
select
    id,
    beds,
    price,
    round(avg(price) over (partition by beds))         as avg_for_size,
    price - round(avg(price) over (partition by beds)) as over_under
from homes_for_rent
order by over_under desc
limit 10;

-- RC-00340: 5550 against a 3 bed average of 3861, so 1689 over.
--
-- This is the honest version of "is this home expensive". Comparing it to the
-- whole-market average of 4135 would have said 1415 over, which conflates
-- "expensive" with "large". Partitioning by size removes that.
--
-- Worth noticing: you cannot order by over_under unless you repeat the whole
-- expression or alias it, and here the alias works because order by runs after
-- select. If you tried the same thing in where, it would fail. That asymmetry
-- is the execution order, again.


-- 2. The single cheapest room per neighborhood. 11 rows.
with ranked as (
    select
        id,
        hood,
        beds,
        price,
        per_room,
        row_number() over (partition by hood order by per_room asc, id) as rn
    from homes_for_rent
    where hood is not null
)
select hood, id, beds, price, per_room
from ranked
where rn = 1
order by per_room;

-- 11 rows, not 12: Morningside has no listings, so it contributes nothing.
-- That is correct HERE, because the question is "list homes". Yesterday's
-- neighborhood cards question was "describe neighborhoods", and there the
-- answer had to be 12 rows with a zero. Same data, different question,
-- different correct row count. Knowing which you were asked is the job.
--
-- ", id" in the order by is the tiebreaker. Without it, two homes at the same
-- per_room make the winner arbitrary, and it can change between runs.


-- 3. The 3 cheapest rooms per neighborhood. 33 rows.
with ranked as (
    select
        id, hood, beds, price, per_room,
        row_number() over (partition by hood order by per_room asc, id) as rn
    from homes_for_rent
    where hood is not null
)
select hood, rn, id, beds, price, per_room
from ranked
where rn <= 3
order by hood, rn;

-- 33 = 11 x 3. Every neighborhood with listings has at least 3, which you
-- should check rather than assume: if one had 2 homes you would get 32 and the
-- "3 per neighborhood" claim in your summary would be wrong.
--
-- This is the top-N-per-group pattern. Learn its shape by heart: compute the
-- row_number in a CTE, filter it in the outer query. You will write it weekly.


-- 4. The most expensive home in each neighborhood, with rank().
with ranked as (
    select
        id, hood, price,
        rank() over (partition by hood order by price desc) as rnk
    from homes_for_rent
    where hood is not null
)
select hood, id, price
from ranked
where rnk = 1
order by price desc;

-- If two homes tied at the top of a neighborhood, rank() would give BOTH a 1,
-- so that neighborhood would return 2 rows and the result would be 12 rows for
-- 11 neighborhoods. Whether that is right depends on the question:
--
--   "Which homes are the most expensive in their area?"  -> rank() is right.
--     A tie means there are genuinely two, and hiding one would be a lie.
--   "Give me exactly one home per neighborhood"          -> row_number() with
--     a deliberate tiebreaker, so the choice is explicit and stable rather
--     than arbitrary.
--
-- The failure mode to avoid: using rank() and then writing "11 neighborhoods,
-- 11 homes" in a summary, on a day when a tie made it 12.


-- 5. lag, and homes listed above the previous one. 191.
select
    listed_date,
    id,
    price,
    lag(price) over (order by listed_date, id)         as prev_price,
    price - lag(price) over (order by listed_date, id) as change
from homes_for_rent
order by listed_date, id
limit 15;

with chained as (
    select
        id,
        price,
        lag(price) over (order by listed_date, id) as prev_price
    from homes_for_rent
)
select count(*)
from chained
where prev_price is not null
  and price > prev_price;
-- 191

-- "where prev_price is not null" is doing real work: the very first row has no
-- previous price, so its comparison is NULL and it would be dropped anyway.
-- Writing the condition explicitly says you knew that, which is the difference
-- between a correct query and a lucky one.
--
-- Honest caveat on this number: 191 of 363 comparable homes is 53%, which is
-- almost exactly a coin flip, because listing order has nothing to do with
-- price. The query is correct and the metric is meaningless. Being able to say
-- that out loud is worth more than the query.


-- 6. Daily count and running total.
select
    listed_date,
    count(*)                                  as listed_that_day,
    sum(count(*)) over (order by listed_date) as running_total
from homes_for_rent
group by listed_date
order by listed_date;

-- sum(count(*)) looks wrong and is not. Read it inside out:
--   count(*)                    the aggregate, computed per group by day
--   sum(...) over (order by)    a window, running across those grouped rows
-- Windows run AFTER group by, so the window sees one row per day and
-- accumulates them. The final row's running_total is 364.
--
-- This is a legitimate and very useful shape. The alternative is a CTE that
-- does the group by, then a second query that windows over it, which is
-- clearer to read and worth preferring in anything you save:
--
--   with daily as (
--       select listed_date, count(*) as listed_that_day
--       from homes_for_rent group by listed_date
--   )
--   select listed_date, listed_that_day,
--          sum(listed_that_day) over (order by listed_date) as running_total
--   from daily order by listed_date;


-- 7. Share of neighborhood rent.
select
    hood,
    id,
    price,
    sum(price) over (partition by hood)                              as hood_total,
    round(100.0 * price / sum(price) over (partition by hood), 2)    as pct_of_hood
from homes_for_rent
where hood is not null
order by hood, pct_of_hood desc;

-- Three things worth naming:
--
-- 100.0, not 100. price is an integer and sum() of integers is an integer, so
-- 100 * price / total would do integer division. Week 1 day 3's gotcha, in a
-- new place.
--
-- No order by inside over(), deliberately. Here you want the neighborhood
-- TOTAL on every row, not a running total. Adding an order by would silently
-- turn the denominator into a cumulative sum and every percentage would be
-- wrong in a way that still looks like a percentage.
--
-- To check it: wrap this in a CTE and sum pct_of_hood grouped by hood. Every
-- neighborhood should come to 100, give or take rounding. Checking that a set
-- of shares sums to 100 takes 20 seconds and catches the above mistake
-- immediately.


-- 8. The trap.
-- Attempt A:
select id, hood, row_number() over (partition by hood order by price) as rn
from homes_for_rent
where rn <= 3;
-- ERROR:  column "rn" does not exist

-- Attempt B:
select id, hood
from homes_for_rent
where row_number() over (partition by hood order by price) <= 3;
-- ERROR:  window functions are not allowed in WHERE

-- The fix is exercise 3's shape: a CTE.
--
-- Why, in terms of execution order:
--
--     from -> where -> group by -> having -> WINDOWS -> select -> order by -> limit
--
-- A window function is defined as operating on the rows that SURVIVED
-- filtering. If where could see a window function, you would have a circular
-- definition: the filter would depend on a ranking that depends on what the
-- filter kept. SQL resolves this by putting windows strictly after where, and
-- the only way to filter on one is to finish the query and start another,
-- which is what a CTE gives you.
--
-- Same reason order by CAN see rn (it runs after select) while where cannot.
-- Once you hold the execution order in your head, both errors are obvious
-- rather than arbitrary, which is why it is worth drawing.


-- 9. The window version of the correlated subquery. 149.
with sized as (
    select
        id,
        beds,
        price,
        avg(price) over (partition by beds) as avg_for_size
    from homes_for_rent
)
select count(*)
from sized
where price > avg_for_size;
-- 149, matching week 1 day 5 exercise 3 exactly.

-- Which to ship: the window version.
--
-- Readability. "avg(price) over (partition by beds)" says what it is in one
-- line. The correlated subquery took 6 lines and repeated the status filter,
-- which is a place for the two copies to drift apart.
--
-- Performance. The correlated subquery is defined as running once per outer
-- row. Postgres often optimises it into something better, but you are relying
-- on that. The window version computes each partition's average once, by
-- design, not by the planner's goodwill. On 364 rows neither is measurable. On
-- 7,199 the difference is visible, and on millions it is the difference
-- between a query and an outage.
--
-- Honesty. Both return 149, which is the point of doing it twice: a rewrite
-- you cannot prove is equivalent is not a rewrite, it is a new query. Run the
-- old one, run the new one, compare the number. Every time.

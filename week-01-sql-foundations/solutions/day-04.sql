-- Week 1, Day 4 solutions

-- ---------------------------------------------------------------------------
-- 1. inner vs left. 117 and 400.
select count(*) as inner_rows
from rental_listings l
inner join neighborhoods n on n.slug = l.hood;     -- 117

select count(*) as left_rows
from rental_listings l
left join neighborhoods n on n.slug = l.hood;      -- 400

-- What the inner join dropped: all 283 listings whose hood is NULL.
--
-- The mechanism is day 2's NULL rule. The join condition is
-- "n.slug = l.hood". When l.hood is NULL, that comparison evaluates to NULL
-- for every single neighborhood row, and NULL is not true, so no pairing is
-- ever made. An inner join keeps only pairs, so the listing is discarded.
--
-- It also dropped Morningside from the OTHER side, since no listing matches
-- it. An inner join is symmetric about this: unmatched rows on either side
-- disappear.
--
-- The important point: 400 went in, 117 came out, and nothing warned you.
-- An inner join is a filter wearing a different name.


-- ---------------------------------------------------------------------------
-- 2. Enrich 10 Active homes with neighborhood data, losing nothing.
select
    l.id,
    l.city,
    l.price,
    n.name        as hood_name,
    n.walk_score
from rental_listings l
left join neighborhoods n on n.slug = l.hood
where l.status = 'Active'            -- left-hand table, so where is correct
order by n.walk_score desc nulls last,
         l.price asc
limit 10;

-- Two deliberate choices:
--
-- "where l.status" is on the LEFT table, so where is right. If it were on
-- n.something, putting it in where would silently convert this into an inner
-- join and lose the untagged homes.
--
-- "nulls last" matters because 257 Active homes have no walk_score at all.
-- Without it, a desc sort puts all 257 blanks at the TOP and your "most
-- walkable" list is 10 homes with no neighborhood. That is a wrong answer that
-- looks like a formatting problem, which is why it survives review.


-- ---------------------------------------------------------------------------
-- 3. The neighborhood cards. 12 rows, Morningside 0.
select
    n.name,
    n.walk_score,
    count(l.id)  as active_homes
from neighborhoods n
left join rental_listings l
       on l.hood   = n.slug
      and l.status = 'Active'
group by n.name, n.walk_score
order by active_homes desc, n.name;

-- Three things make this correct, and all 3 are easy to get wrong:
--
-- 1. It starts FROM neighborhoods. The thing you must not lose goes on the
--    left of a left join. Start from rental_listings and Morningside can never
--    appear, no matter what join type you use.
-- 2. The status filter is in the ON clause. In a where clause it would delete
--    Morningside. See exercise 4.
-- 3. count(l.id), not count(*). For Morningside the join produced one
--    NULL-padded row; count(*) would count it and report 1 home.


-- ---------------------------------------------------------------------------
-- 4. The broken version. 11 rows.
select
    n.name,
    n.walk_score,
    count(l.id)  as active_homes
from neighborhoods n
left join rental_listings l on l.hood = n.slug
where l.status = 'Active'            -- THE BUG
group by n.name, n.walk_score
order by active_homes desc;

-- What happened to Morningside, step by step:
--
-- 1. The left join runs. It produces a row for Morningside with every l.
--    column set to NULL, because nothing matched. At this moment Morningside
--    is present and correct.
-- 2. The where clause runs on that intermediate result. It tests
--    "l.status = 'Active'" against Morningside's row, where l.status is NULL.
-- 3. NULL = 'Active' evaluates to NULL. Not false, unknown.
-- 4. A where clause keeps a row only when the condition is TRUE. NULL is not
--    true, so the row is deleted.
-- 5. Result: 11 rows. Morningside is gone from the website.
--
-- The general rule, worth memorising: a where clause on a right-hand column
-- turns a left join into an inner join, because every unmatched row has NULL
-- there and NULL fails every test.
--
-- A condition on the right-hand table belongs in ON.
-- A condition on the left-hand table belongs in WHERE.
--
-- The one exception is when you WANT only the non-matches, which is exercise 6.


-- ---------------------------------------------------------------------------
-- 5. Neighborhoods with fewer than 8 Active homes. 3 rows.
select
    n.name,
    count(l.id)  as active_homes
from neighborhoods n
left join rental_listings l
       on l.hood   = n.slug
      and l.status = 'Active'
group by n.name
having count(l.id) < 8
order by active_homes asc;

--  Morningside   | 0
--  Aventura      | 5
--  Coconut Grove | 6
--
-- having, not where, because the condition is on an aggregate. Day 3.
--
-- This is a genuinely useful query for Cove: it is the supply gap list. These
-- are the 3 neighborhoods where the site has a card and almost nothing to put
-- on it, which is where host outreach should start.


-- ---------------------------------------------------------------------------
-- 6. Active listings with no neighborhood tag, by anti-join. 257.
select count(*)
from rental_listings l
left join neighborhoods n on n.slug = l.hood
where n.slug is null
  and l.status = 'Active';

-- "where <right-hand column> is null" after a left join keeps ONLY the
-- unmatched rows. This is the anti-join pattern, and it is how you answer
-- every "which of these is missing from that" question.
--
-- Note it is the SAME mechanism as the bug in exercise 4, used deliberately.
-- There it destroyed a row you wanted; here it is the entire point. The
-- difference between a bug and a technique is whether you meant it.
--
-- "where hood is null" gives the same 257 here and is simpler, so why bother?
-- Because it only works when the foreign key column is the thing you are
-- testing. The anti-join works when the failure to match is more complex: a
-- composite key, a date range, a condition in the ON clause. Learn the general
-- form on the easy case.


-- ---------------------------------------------------------------------------
-- 7. Active homes and average price, neighborhoods with walk_score >= 70.
select
    n.name,
    n.walk_score,
    count(l.id)          as active_homes,
    round(avg(l.price))  as avg_price
from neighborhoods n
left join rental_listings l
       on l.hood   = n.slug
      and l.status = 'Active'
where n.walk_score >= 70            -- LEFT table, so where is correct
group by n.name, n.walk_score
order by n.walk_score desc;

-- Why the walk_score condition goes in WHERE and not ON:
--
-- walk_score is a column on neighborhoods, which is the LEFT table of this
-- left join. Filtering the left table is what where is for, and it cannot
-- produce NULLs through the join, so there is no trap.
--
-- Putting it in the ON clause would also run, and would mean something
-- different and strange: "join a listing to this neighborhood only if the
-- neighborhood is walkable". Non-walkable neighborhoods would still appear as
-- rows, with 0 homes each, because the left join preserves them and the
-- condition only blocked the matching. You would get 12 rows with zeros, not
-- 5 rows of walkable neighborhoods.
--
-- The rule stated once more, because it is the whole lesson:
--   right-hand table condition -> ON
--   left-hand table condition  -> WHERE
-- And the reason is NULL, every time.


-- ---------------------------------------------------------------------------
-- 8. Cross join. 36.
select count(*)
from neighborhoods n
cross join rentcast_pulls p;
-- 12 x 3 = 36

-- Why a cross join is almost always a bug: it pairs every row with every row,
-- which is a question nobody asks. The legitimate uses are narrow: building a
-- calendar grid of every date crossed with every neighborhood so you can show
-- zeros, or attaching a single-row CTE of totals to every row (which cannot
-- multiply, because the right side has 1 row).
--
-- The real reason it is in this exercise: a cross join is what an ACCIDENTAL
-- join degenerates into. Forget the ON clause, or join on a column that
-- repeats, and you get something cross-join-shaped without typing the words.
--
-- What an unexpected row count after a normal join tells you:
--
--   Rows went UP   -> the join key is not unique on the right. One left row
--                     matched several right rows. Every sum() and avg() past
--                     this point is now double-counting. This is the expensive
--                     one and it does not error.
--   Rows went DOWN -> you used an inner join, or a where clause on a
--                     right-hand column, and dropped the unmatched rows.
--   Rows exploded  -> you probably have no usable ON condition at all.
--
-- The check, before every unfamiliar join:
--     select <key>, count(*) from <right table> group by <key> having count(*) > 1;
-- Zero rows back means the join cannot multiply. This takes 5 seconds and
-- catches the most costly mistake in the course.


-- ---------------------------------------------------------------------------
-- 9. Reconcile. 400, 117, 283.
select
    count(*)                             as total_listings,
    count(n.slug)                        as matched,
    count(*) - count(n.slug)             as unmatched
from rental_listings l
left join neighborhoods n on n.slug = l.hood;

-- Or more explicitly, with filter:
select
    count(*)                                    as total_listings,
    count(*) filter (where n.slug is not null)  as matched,
    count(*) filter (where n.slug is null)      as unmatched
from rental_listings l
left join neighborhoods n on n.slug = l.hood;

-- 117 + 283 = 400.
--
-- This query is a template worth keeping. Any time you join two tables in
-- anger, run the reconciliation first: how many rows, how many matched, how
-- many did not. If the matched share is 29%, as it is here, that fact belongs
-- in the first sentence of whatever you report, not in a footnote.
--
-- It is also the honest version of a sentence people say carelessly. "We have
-- 400 homes across 11 neighborhoods" is false. "We have 400 homes, 117 of
-- which are tagged to one of our 12 mapped neighborhoods" is true, and it is
-- the sentence that gets the untagged homes fixed.

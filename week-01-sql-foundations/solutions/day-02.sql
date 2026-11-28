-- Week 1, Day 2 solutions

-- ---------------------------------------------------------------------------
-- 1. Active houses with 4+ bedrooms. 108.
select count(*)
from rental_listings
where status        = 'Active'
  and property_type = 'House'
  and bedrooms     >= 4;

-- All three conditions are ANDed, so no brackets are needed. The moment you
-- add an OR, they are.


-- ---------------------------------------------------------------------------
-- 2. 3,000 to 4,000, two ways. 134 and 131.
select count(*) from rental_listings where price between 3000 and 4000;   -- 134
select count(*) from rental_listings where price >= 3000 and price < 4000; -- 131

-- The difference is 3: the homes priced at exactly 4,000.
select count(*) from rental_listings where price = 4000;                   -- 3
--
-- "between" is inclusive on BOTH ends. For integers that is usually what you
-- want, as long as you know it. For timestamps it is a bug waiting to happen,
-- because the upper bound means midnight and you lose the final day.


-- ---------------------------------------------------------------------------
-- 3. Not townhomes, counting NULL as not-a-townhome. 304.
select count(*)
from rental_listings
where property_type is distinct from 'Townhome';

-- Confirming property_type is never NULL:
select count(*) from rental_listings where property_type is null;   -- 0
--
-- It cannot be NULL, in fact: 00-schema.sql declares it "not null" AND adds a
-- check constraint limiting it to House, Townhome or Villa. So here, plain <>
-- gives the same 304.
--
-- If it COULD be NULL, <> would silently drop those rows, and
-- "is distinct from" is the operator that does not. Writing it this way costs
-- nothing and removes a class of bug permanently.


-- ---------------------------------------------------------------------------
-- 4. Active 3 bed under 4,000 in 3 named neighborhoods. 3 rows.
select id, city, price, hood
from rental_listings
where status   = 'Active'
  and bedrooms = 3
  and price    < 4000
  and hood in ('coral-gables', 'coconut-grove', 'south-miami')
order by price asc;

--     id    |    city     | price |    hood
--  RC-00147 | South Miami |  3675 | south-miami
--  RC-00313 | South Miami |  3750 | south-miami
--  RC-00221 | South Miami |  3775 | south-miami
--
-- Worth saying out loud: 0 results in Coral Gables and Coconut Grove at this
-- price. That absence IS the finding. A 3 bedroom house under $4,000 does not
-- exist in those neighborhoods in our data, and telling the owner that is more
-- useful than the 3 rows.
--
-- Also note what "bedrooms = 3" excluded: every 4, 5 and 6 bedroom home, each
-- of which also has 3 bedrooms available to share. Whether that is right
-- depends on the question, which is why you ask.


-- ---------------------------------------------------------------------------
-- 5. like vs ilike. 0, 80, 80.
select count(*) from rental_listings where formatted_address like  '%ter%';  -- 0
select count(*) from rental_listings where formatted_address like  '%Ter%';  -- 80
select count(*) from rental_listings where formatted_address ilike '%ter%';  -- 80

-- The first is 0 because "like" is case-sensitive and every one of our
-- addresses uses the street type "Ter" with a capital T. Zero rows is not an
-- error and does not look like a mistake, which is exactly why case
-- sensitivity is dangerous.
--
-- Why ilike '%ter%' is a bad filter at scale: a pattern with a LEADING
-- wildcard cannot use a normal B-tree index, because an index is sorted by the
-- start of the value. The database has to read and test every row. At 400 rows
-- that is instant. At 7 million it is a full table scan every time the page
-- loads. Week 2 day 4 covers the fix (a trigram index, or full text search).


-- ---------------------------------------------------------------------------
-- 6. tagged vs untagged, adding to 400.
select
    case when hood is null then 'untagged' else 'tagged' end  as tag_state,
    count(*)                                                  as homes
from rental_listings
group by case when hood is null then 'untagged' else 'tagged' end
order by homes desc;

--  tag_state | homes
--  untagged  |   283
--  tagged    |   117

-- Or, more compactly, with coalesce doing the labelling:
select
    case when coalesce(hood, '') = '' then 'untagged' else 'tagged' end as tag_state,
    count(*) as homes
from rental_listings
group by 1
order by 2 desc;

-- The reason this exercise exists: 283 + 117 = 400. A filter and its opposite
-- SHOULD add up to the whole table, and on day 2 you learned that with <> they
-- do not. Any time two halves of a split do not reconcile to the total, look
-- for NULLs first. It is the cause about 80% of the time.


-- ---------------------------------------------------------------------------
-- 7. On market longer than 45 days, two ways. Both 181.
select count(*) from rental_listings
where status = 'Active' and days_on_market > 45;                       -- 181

select count(*) from rental_listings
where status = 'Active' and listed_date < current_date - 45;           -- 181

-- They agree here because 01-seed.sql DERIVED listed_date from
-- days_on_market, so by construction they can never disagree.
--
-- In production they are independent: days_on_market is a number RentCast
-- calculated at the moment of the pull, and listed_date is a date RentCast
-- reported. Between pulls, days_on_market goes stale while current_date keeps
-- moving, so a home pulled 3 weeks ago has a days_on_market that is 21 days
-- too low. They will disagree, and the gap grows with the age of the pull.
--
-- Which to publish: the listed_date version, because it is computed fresh at
-- query time and does not depend on when the last pull happened. Then say so:
-- "days on market computed from listed_date as of today, not from RentCast's
-- stored value, which was last refreshed on the 24th."


-- ---------------------------------------------------------------------------
-- 8. Not kendall and not mimo, reconciling to 400. 374.
select count(*)
from rental_listings
where hood is distinct from 'kendall'
  and hood is distinct from 'mimo';

-- 374, and 374 + 26 = 400.
--
-- The naive version returns 91:
--     where hood not in ('kendall', 'mimo')
-- because all 283 NULL rows evaluate to unknown and get dropped.
--
-- The verbose equivalent, which also gives 374:
--     where (hood not in ('kendall', 'mimo') or hood is null)
--
-- "is distinct from" is shorter, says what it means, and composes cleanly when
-- you have 3 or 4 of them. It is the operator to reach for every time you are
-- excluding values from a column that is nullable.

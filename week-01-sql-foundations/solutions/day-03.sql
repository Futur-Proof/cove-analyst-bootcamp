-- Week 1, Day 3 solutions

-- ---------------------------------------------------------------------------
-- 1.
select
    property_type,
    count(*)          as homes,
    round(avg(price)) as avg_price,
    min(price)        as cheapest,
    max(price)        as dearest
from rental_listings
group by property_type
order by homes desc;

--  property_type | homes | avg_price | cheapest | dearest
--  House         |   289 |      4032 |     1700 |    7375
--  Townhome      |    96 |      4241 |     2450 |    6475
--  Villa         |    15 |      4430 |     1675 |    5850
--
-- Note the Villa row: 15 homes, the highest average, and the single cheapest
-- home in the database. With 15 rows, that average is not a fact about villas,
-- it is a fact about 15 listings. Small groups need a count printed next to
-- them or someone will quote the 4,430.


-- ---------------------------------------------------------------------------
-- 2.
select
    bedrooms,
    count(*)          as homes,
    round(avg(price)) as avg_price
from rental_listings
group by bedrooms
order by bedrooms;

--  1:25  2:62  3:150  4:107  5:40  6:16
--
-- 313 of 400 (78%) have 3 or more bedrooms. Production reports 74%. Sandbox
-- and production agreeing to a few points is a useful sanity check: it means
-- a query that looks sensible here will look sensible there.


-- ---------------------------------------------------------------------------
-- 3.
select
    count(*)             as rows_in_table,
    count(hood)          as rows_with_hood,
    count(distinct hood) as different_hoods
from rental_listings;

-- 400, 117, 11. Three questions from one column:
--   count(*)             never skips anything
--   count(hood)          skips NULLs
--   count(distinct hood) skips NULLs and duplicates


-- ---------------------------------------------------------------------------
-- 4.
select
    count(*)                                                    as all_homes,
    count(*) filter (where status = 'Active')                    as active,
    count(*) filter (where status = 'Active' and bedrooms >= 3)  as active_3_plus,
    count(*) filter (where status = 'Active' and days_on_market > 45) as active_stale
from rental_listings;

-- 400, 364, 291, 181
--
-- One pass over the table, four different criteria. The COUNTIFS version of
-- this in a spreadsheet is four formulas that each re-read the whole range,
-- and that nobody can audit afterwards.


-- ---------------------------------------------------------------------------
-- 5.
select
    city,
    count(*)          as homes,
    round(avg(price)) as avg_price
from rental_listings
group by city
having count(*) >= 20
order by avg_price desc;

-- 7 rows, Hollywood first at 4033.
--
-- "having count(*) >= 20" is doing real work here: without it you get 18 rows,
-- several of them 5 or 6 homes, with averages that swing wildly. A minimum
-- group size is how you stop publishing noise. Pick the threshold before you
-- look at the results, not after.


-- ---------------------------------------------------------------------------
-- 6.
select
    coalesce(hood, 'untagged')  as hood_label,
    count(*)                    as homes,
    round(avg(price))           as avg_price
from rental_listings
group by coalesce(hood, 'untagged')
order by homes desc;

--  untagged     | 283 | 3875
--  key-biscayne |  15 | 5553
--  ...
--
-- Grouping with coalesce puts the 283 untagged homes at the top of the result
-- as a named row. Without it they are a blank row readers skip, or they are
-- filtered out and nobody ever learns they exist.


-- ---------------------------------------------------------------------------
-- 7.
select sum(price) as total_monthly_rent
from rental_listings
where status = 'Active';

-- 1,505,225.
--
-- Why it is close to meaningless: it is the sum of ASKING rents for homes that
-- are currently listed and, by definition, NOT rented. Nobody is paying it.
-- It is not revenue, it is not market size, and it is not Cove's opportunity.
-- It also moves every time a pull adds or drops listings, so it is not even a
-- stable measure of the market.
--
-- What to report instead, depending on what was actually being asked:
--   "How big is the market?"       -> homes x median rent per room x an
--                                     occupancy assumption, with the
--                                     assumption stated
--   "What is a typical home?"      -> median price, with the count
--   "What could Cove earn?"        -> placements x fee per placement, which is
--                                     the strategy book's SAM and SOM
--
-- A sum() over a price column is one of the easiest numbers to produce and one
-- of the easiest to misuse. Always ask what decision it informs.


-- ---------------------------------------------------------------------------
-- 8. The outreach list.
select
    listing_office,
    count(*)                                        as homes,
    count(*) filter (where days_on_market > 45)     as stale_homes,
    round(100.0 * count(*) filter (where days_on_market > 45) / count(*)) as pct_stale,
    round(avg(price))                               as avg_price
from rental_listings
where status = 'Active'
group by listing_office
having count(*) >= 20
order by pct_stale desc, stale_homes desc;

--  listing_office         | homes | stale | pct
--  Keyes Company          |    33 |    21 |  64
--  BHHS EWM Realty        |    32 |    19 |  59
--  Coldwell Banker Realty |    42 |    22 |  52
--  ... 10 rows
--
-- The integer division trap, spelled out:
--   100 * 21 / 33    = 2100 / 33 = 63   (right, by luck: the multiply came first)
--   21 / 33 * 100    = 0 * 100   = 0    (wrong: 21/33 truncated to 0 first)
--   100.0 * 21 / 33  = 63.63...        (correct and cannot go wrong)
-- Write 100.0 every time and the ordering stops mattering.
--
-- Two ordering columns on purpose: percent first, then absolute count as the
-- tiebreaker. An office with 2 stale homes out of 2 is 100% and is not the
-- call you want to make first. Ranking by a ratio without a minimum group size
-- is how small denominators end up at the top of your list, which is exactly
-- why "having count(*) >= 20" is there.


-- ---------------------------------------------------------------------------
-- 9. The trap.
select
    property_type,
    round(avg(days_on_market)) as avg_days,
    count(days_on_market)      as homes_with_a_value,
    count(*)                   as homes_in_group
from rental_listings
group by property_type
order by avg_days desc;

-- In this sandbox homes_with_a_value equals homes_in_group for every row,
-- because the seed fills days_on_market for all 400.
--
-- What to check before publishing in production:
--
-- 1. The gap between count(days_on_market) and count(*). Every NULL silently
--    leaves the average. If 600 of 7,199 homes have no value, the average
--    covers 6,599 homes and your sentence must say so.
-- 2. Whether the NULLs are random or systematic. If days_on_market is missing
--    mostly for brand new listings, dropping them biases the average UPWARD,
--    and "homes sit for 45 days" becomes an overstatement caused entirely by
--    missing data. This is the dangerous case, and it is common.
-- 3. Whether avg is the right statistic at all. One home listed 400 days ago
--    drags a mean that a median would ignore. Week 2 day 2.
-- 4. Freshness. days_on_market was correct at pull time and has been going
--    stale ever since. Compute from listed_date instead, or state the pull date.
--
-- The query is 6 lines. The 4 checks are the job.

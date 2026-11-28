-- Week 1, Day 1 solutions
-- Your query does not have to match mine. The answer and the reasoning do.

-- ---------------------------------------------------------------------------
-- 1. Every distinct city, alphabetically. 18 rows.
select distinct city
from rental_listings
order by city;

-- Note: "select distinct city ... order by city" is fine. Ordering by a column
-- you did not select is NOT fine with distinct, because the database cannot
-- know which of the duplicate rows' values to sort by.


-- ---------------------------------------------------------------------------
-- 2. The 3 cheapest listings.
select id, formatted_address, price
from rental_listings
order by price asc
limit 3;


-- ---------------------------------------------------------------------------
-- 3. The 10 homes with the most bedrooms, ties broken by price descending.
select id, bedrooms, bathrooms, price
from rental_listings
order by bedrooms desc, price desc
limit 10;

-- Two columns in order by: the first decides, the second only breaks ties.
-- Swap them and you get a completely different list, which is a good thing to
-- try once so the difference is permanent in your head.


-- ---------------------------------------------------------------------------
-- 4. Annual rent, 5 highest.
select
    id,
    price,
    price * 12  as annual_rent
from rental_listings
order by annual_rent desc
limit 5;

-- price * 12 is integer * integer, which is safe. Multiplication does not
-- truncate. Only division does.
-- You may order by the alias annual_rent because order by runs AFTER select.


-- ---------------------------------------------------------------------------
-- 5. Correct per_room, 5 lowest.
select
    id,
    price,
    bedrooms,
    round(price::numeric / nullif(bedrooms, 0), 0)  as per_room
from rental_listings
order by per_room asc nulls last
limit 5;

-- Three deliberate pieces:
--   ::numeric   stops integer division truncating the remainder
--   nullif(,0)  stops a 0 bedroom home killing the whole query
--   nulls last  stops any NULL per_room appearing at the top of an asc sort,
--               which would look like "the cheapest room is blank"


-- ---------------------------------------------------------------------------
-- 6. Distinct counts in one query.
select
    count(distinct listing_office)  as offices,
    count(distinct zip_code)        as zip_codes
from rental_listings;

-- 10 and 199. Worth noticing: 199 zip codes across 400 homes is suspicious for
-- real data. It is an artefact of how this synthetic data was generated. In
-- production you would investigate, and that instinct is the point.


-- ---------------------------------------------------------------------------
-- 7. Rows 11 to 20 by listed_date descending.
select id, listed_date, city, price
from rental_listings
order by listed_date desc
limit 10 offset 10;

-- Why this is unreliable as a page 2:
--
-- listed_date is a date, not a timestamp, so dozens of homes share the same
-- value. Rows with equal sort keys have NO defined order, so the database may
-- return them differently between the page 1 query and the page 2 query. A
-- home can therefore appear on both pages, or on neither.
--
-- The fix is a tiebreaker that is unique, which means the primary key:
--
--     order by listed_date desc, id asc
--
-- Now the sort is total: no two rows can tie, so paging is stable. Cove's
-- /homes paging does exactly this, and it is the reason "Show more homes" does
-- not repeat listings.

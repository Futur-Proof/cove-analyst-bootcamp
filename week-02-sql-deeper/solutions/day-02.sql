-- Week 2, Day 2 solutions

-- 1. The three statistics.
select
    round(avg(price))                                        as mean_price,
    round(percentile_cont(0.5) within group (order by price)) as median_price,
    mode() within group (order by price)                     as modal_price,
    round(avg(price)) - round(percentile_cont(0.5) within group (order by price)) as mean_minus_median
from homes_for_rent;
-- 4135, 4075, 3475, +60

-- The mean sits 60 dollars (1.5%) above the median, and it will ALWAYS sit
-- above it for a right-skewed quantity. Rent has a hard floor at zero and no
-- ceiling, so the tail only runs one way.
--
-- 60 dollars is mild because this sandbox was generated from a near-symmetric
-- distribution. Real Miami rent data has a much longer upper tail, and the gap
-- runs to hundreds. Treat 1.5% as a floor on the error from using avg, not a
-- typical case.
--
-- The mode, 3475, is the single most common asking price. It is 600 below the
-- median, which tells you prices cluster at round numbers: agents list at 3,475
-- and 3,500, not 3,487. Useful to know before you build a price filter.


-- 2. The distribution in one row.
select
    count(*)                                                      as homes,
    round(min(per_room))                                          as lowest,
    round(percentile_cont(0.25) within group (order by per_room))  as q1,
    round(percentile_cont(0.50) within group (order by per_room))  as median,
    round(percentile_cont(0.75) within group (order by per_room))  as q3,
    round(max(per_room))                                          as highest
from homes_for_rent;
-- 364 | 905 | 1113 | 1225 | 1375 | 3175

-- The reading:
-- "Half of all rooms on Cove are between $1,113 and $1,375 a month. A quarter
--  are under $1,113, a quarter over $1,375. The cheapest room is $905 and the
--  dearest is $3,175, across 364 Active listings."
--
-- That is the whole distribution in 2 sentences, and it is far more use to
-- somebody budgeting than "the median is $1,225".
--
-- The skew is visible in the numbers: median to max is 1,950 while median to
-- min is only 320. Six numbers, and you can see the shape without a chart.


-- 3. The tails.
select
    round(percentile_cont(0.10) within group (order by per_room)) as p10,
    round(percentile_cont(0.90) within group (order by per_room)) as p90
from homes_for_rent;
-- 1044 and 1650

select count(*)
from homes_for_rent
where per_room > (select percentile_cont(0.9) within group (order by per_room)
                  from homes_for_rent);
-- 36

-- Why 36 and not 36.4:
--
-- 10% of 364 is 36.4, and you cannot have four tenths of a home. count(*)
-- returns whole rows. The p90 value itself lands between two actual homes, so
-- the number of homes strictly above it is 36.
--
-- Two further details worth knowing:
--   Using >= instead of > can change the count when several homes share the
--   exact p90 value. Here per_room is derived and rounded, so ties happen.
--   percentile_cont interpolates, so p90 (1650) may not be any home's actual
--   per_room at all. percentile_disc would return a real one.
--
-- None of this is pedantry: "the top 10% of rooms" is a phrase people put in
-- decks, and whether it means 36 homes or 37 is the kind of thing that gets
-- queried in a meeting.


-- 4. Median per room by neighborhood, with a floor.
select
    hood,
    count(*)                                                     as homes,
    round(percentile_cont(0.5) within group (order by per_room))  as median_per_room
from homes_for_rent
where hood is not null
group by hood
having count(*) >= 8
order by median_per_room asc;

--  kendall       | 11 |  983
--  little-havana | 12 | 1075
--  south-miami   | 10 | 1082
--  mimo          | 10 | 1275
--  wynwood       |  8 | 1344
--  brickell      | 10 | 1412
--  downtown      | 10 | 1417
--  key-biscayne  | 14 | 1538
--  coral-gables  | 11 | 1617
--
-- 9 of 12 neighborhoods qualify. Kendall is 39% cheaper per room than Coral
-- Gables, which is the single most useful fact on this list for a renter.
--
-- Also note what the floor removed: Aventura (5), Coconut Grove (6), and
-- Morningside (0). Those are not errors, they are suppressions, and they have
-- to be reported as such. See exercise 9.


-- 5. Mean versus median, by neighborhood.
select
    hood,
    count(*)                                                     as homes,
    round(percentile_cont(0.5) within group (order by per_room))  as median_per_room,
    round(avg(per_room))                                          as avg_per_room,
    round(avg(per_room))
      - round(percentile_cont(0.5) within group (order by per_room)) as mean_minus_median
from homes_for_rent
where hood is not null
group by hood
having count(*) >= 8
order by mean_minus_median desc;

-- Brickell has the biggest gap: median 1412, mean 1621, so +209.
-- Kendall is second at +159.
--
-- What that tells you about the listings: in Brickell, a small number of very
-- expensive rooms are dragging the mean well above what a typical room costs.
-- With 10 homes, one or two luxury towers' worth of listings is enough to do
-- it. The median is unmoved by them, which is exactly why it is the statistic
-- to publish.
--
-- Concretely: quote the mean for Brickell and you tell a renter to budget
-- $1,621 when half of the rooms are under $1,412. Over a year that is $2,500
-- of a real person's money, based on a choice of statistic nobody asked you to
-- make.
--
-- Where the gap is near zero (Wynwood +9, coral-gables -11) the distribution
-- is symmetric enough that either statistic works. Checking which groups the
-- choice matters for is 30 seconds of work and tells you where to be careful.


-- 6. Median per room by bedroom count.
select
    beds,
    count(*)                                                     as homes,
    round(percentile_cont(0.5) within group (order by per_room))  as median_per_room
from homes_for_rent
group by beds
order by beds;

--  1 |  21 | 2075
--  2 |  52 | 1432
--  3 | 140 | 1246
--  4 |  98 | 1150
--  5 |  37 | 1075
--  6 |  16 | 1015
--
-- The sentence for the owner:
--
-- "A room in a 6 bedroom house costs about half what a 1 bedroom home costs:
--  $1,015 against $2,075 a month, median, across 364 Active listings. The
--  pattern is monotonic, with no exceptions, so every extra bedroom lowers the
--  cost per room. That is Cove's product thesis, visible in our own supply
--  data, and it is the argument for focusing on 3+ bedroom houses rather than
--  on cheap homes."
--
-- Worth doing once: run this with avg instead of percentile_cont. The
-- conclusion is identical, because the pattern is so strong. When the choice
-- of statistic does not change the conclusion you can relax about it, and when
-- it does, that is itself the finding. Checking is cheap.


-- 7. Histogram of price.
select
    width_bucket(price, 2000, 6000, 8) as bucket,
    count(*)                           as homes
from homes_for_rent
group by bucket
order by bucket;

--  0 |  7      below 2000
--  1 | 16      2000 to 2500
--  2 | 31
--  3 | 58
--  4 | 58
--  5 | 66
--  6 | 53
--  7 | 32
--  8 | 20      5500 to 6000
--  9 | 23      above 6000
--
-- 10 buckets from a request for 8. width_bucket returns 0 for anything BELOW
-- the low bound and count+1 for anything ABOVE the high bound.
--
-- Why check both ends: those 2 buckets hold 30 of 364 homes, 8% of supply, and
-- they are the most interesting 8%. The 23 homes above $6,000 are the tail
-- that drags every mean in this dataset upward, and the 7 below $2,000 are the
-- cheapest supply Cove has, which is exactly what a budget-constrained renter
-- is looking for.
--
-- If you had written "order by bucket limit 8" or assumed 8 buckets and built
-- a chart with 8 bars, you would have silently dropped both tails and
-- published a histogram that accounts for 92% of the data while looking like
-- it accounts for all of it.


-- 8. Rooms furthest below their own neighborhood median.
with medians as (
    select
        hood,
        count(*)                                              as homes,
        percentile_cont(0.5) within group (order by per_room)  as hood_median
    from homes_for_rent
    where hood is not null
    group by hood
    having count(*) >= 8
)
select
    h.id,
    h.hood,
    h.beds,
    h.price,
    h.per_room,
    round(m.hood_median)              as hood_median,
    round(h.per_room - m.hood_median) as vs_median,
    m.homes                           as homes_in_hood
from homes_for_rent h
join medians m on m.hood = h.hood
order by vs_median asc
limit 10;

-- This is the /homes "best value in this neighborhood" badge.
--
-- An inner join is correct here, not a left join, and that is deliberate: the
-- question is "which homes are good value compared to their area", and a home
-- in a neighborhood with no trustworthy median cannot be answered. Dropping
-- those rows IS the intent, which is the one condition under which an inner
-- join is the right choice (week 1 day 4).
--
-- The "having count(*) >= 8" inside the CTE does double duty: it sets the
-- floor for the median AND, through the inner join, excludes those homes from
-- the result. One condition, in one place.
--
-- Note it is a join to a CTE, not a window function, because percentile_cont
-- cannot be used with over(). That restriction is why this shape exists.


-- 9. The judgement call.

-- Version A: no floor.
select
    hood,
    count(*)                                                     as homes,
    round(percentile_cont(0.5) within group (order by per_room))  as median_per_room
from homes_for_rent
where hood is not null
group by hood
order by median_per_room;
-- 11 rows. Aventura appears with a median computed from 5 homes.

-- Version B: a floor of 8.
select
    hood,
    count(*)                                                     as homes,
    round(percentile_cont(0.5) within group (order by per_room))  as median_per_room
from homes_for_rent
where hood is not null
group by hood
having count(*) >= 8
order by median_per_room;
-- 9 rows.

-- MY FLOOR: 8 Active listings.
--
-- Justification, and this has to be a reason rather than a feeling:
--
-- A median of 5 values is just the third value. Remove one listing and the
-- median jumps to the next home in the sort, which in this data moves it by
-- $100 to $300. A figure that swings 20% when a single landlord relists is not
-- a neighborhood characteristic, it is a sample of one home with extra steps.
--
-- At 8 the median is the average of the 4th and 5th values and a single change
-- moves it far less. 8 is also low enough to keep 9 of our 12 neighborhoods,
-- which matters because the whole point is a page with cards on it. A floor of
-- 30, which is the number people quote from statistics courses, would leave
-- ZERO neighborhoods and no feature.
--
-- The floor was chosen before looking at which neighborhoods it includes.
-- That ordering is the method. Choosing it afterwards, once you can see that 8
-- keeps Wynwood and 9 would not, turns a threshold into an argument.
--
-- WHAT GOES ON A SUPPRESSED CARD:
--
-- Not a blank, and not a median from 5 homes. The card reads:
--     "Too few listings to quote a typical price yet. 5 homes listed."
-- That is honest, it still shows the count (which is real), and it gives a
-- host reading the page a reason to list: the neighborhood visibly needs
-- supply. A blank card looks broken. A fabricated median is worse than broken.
--
-- THE PROVENANCE SENTENCE:
--
-- "Median price per room by neighborhood, for the 9 of 12 mapped
--  neighborhoods with 8 or more Active listings. Aventura (5 homes), Coconut
--  Grove (6) and Morningside (0) are below that floor and are shown as
--  insufficient data rather than given a figure. Price per room is the whole
--  home's asking rent divided by its bedroom count, which assumes every
--  bedroom is rentable and ignores any difference in room size. All figures
--  cover TAGGED homes only: 107 of 364 Active listings carry a neighborhood
--  tag, so 70% of our supply is not represented in any row here. Source:
--  RentCast via Postgres, as of today's query."
--
-- That paragraph is the deliverable. The SQL was 9 lines and took 4 minutes.
-- The paragraph is what makes the 9 lines usable by somebody else, and writing
-- it is the part of this job that cannot be delegated to a query.

-- Week 2, Day 3 solutions

-- 1. The span.
select
    min(listed_date)                      as first_listed,
    max(listed_date)                      as last_listed,
    max(listed_date) - min(listed_date)   as span_days
from homes_for_rent;
-- 2026-06-02 | 2026-11-28 | 179
--
-- date - date gives an integer number of days. Note what this span is NOT: it
-- is not how long Cove has been operating, it is the age of the oldest listing
-- still live. Different question, and exercise 9 is about that difference.


-- 2. Monthly counts, and the text-grouping trap.
select
    date_trunc('month', listed_date)::date as month,
    count(*)                               as homes
from homes_for_rent
group by month
order by month;

-- The broken version:
select
    to_char(listed_date, 'Mon YYYY') as month_label,
    count(*)                         as homes
from homes_for_rent
group by month_label
order by month_label;

-- Why it is unusable: to_char returns TEXT, and text sorts alphabetically. The
-- result comes back Aug, Jul, Jun, Nov, Oct, Sep. Over a year boundary it is
-- worse: "Jan 2027" sorts before "Nov 2026".
--
-- There is no fix other than not doing it. Group by the truncated DATE, which
-- sorts chronologically because it is a date, and use to_char only in the
-- select for the display label:
--
--   select date_trunc('month', listed_date)::date as month,
--          to_char(date_trunc('month', listed_date), 'Mon YYYY') as label,
--          count(*) as homes
--   from homes_for_rent group by 1 order by 1;
--
-- Also note the ::date cast. Without it date_trunc returns a timestamp, your
-- labels carry 00:00:00, and joining the result to a date column needs a cast
-- you will not be expecting.


-- 3. The gap-filled weekly spine. 26 rows.
with weeks as (
    select generate_series(
        date_trunc('week', (select min(listed_date) from homes_for_rent)),
        date_trunc('week', current_date),
        interval '1 week'
    )::date as week_start
),
listed as (
    select
        date_trunc('week', listed_date)::date as week_start,
        count(*)                              as homes
    from homes_for_rent
    group by 1
)
select
    w.week_start,
    coalesce(l.homes, 0) as homes
from weeks w
left join listed l on l.week_start = w.week_start
order by w.week_start;

-- 26 rows, and here every week happens to be non-empty, so a plain group by
-- would have given the same answer. Build it this way anyway.
--
-- The reason is that the plain version's correctness depends on your DATA, not
-- on your QUERY. The day a quiet week appears, the plain version silently
-- returns 25 rows and your chart draws a straight line across the gap, which
-- reads as "steady" when the truth was "nothing". You will not notice, because
-- nothing errors and the chart still looks like a chart.
--
-- The 4 step template, worth memorising:
--   1. generate_series a complete spine of periods
--   2. aggregate the real data to the same period
--   3. left join the data onto the spine
--   4. coalesce the count to 0
-- This is week 1 day 4 with generate_series in place of the neighborhoods
-- table. Same lesson: a missing row is not a zero.


-- 4. The moving average, with its own denominator.
with weeks as (
    select generate_series(
        date_trunc('week', (select min(listed_date) from homes_for_rent)),
        date_trunc('week', current_date),
        interval '1 week'
    )::date as week_start
),
listed as (
    select date_trunc('week', listed_date)::date as week_start, count(*) as homes
    from homes_for_rent group by 1
),
spine as (
    select w.week_start, coalesce(l.homes, 0) as homes
    from weeks w
    left join listed l on l.week_start = w.week_start
)
select
    week_start,
    homes,
    round(avg(homes) over (order by week_start
                           rows between 3 preceding and current row), 1) as ma_4w,
    count(*) over (order by week_start
                   rows between 3 preceding and current row)            as weeks_in_avg
from spine
order by week_start;

-- What to do with the first 3 rows: do not plot them as if they were 4 week
-- averages, because they are 1, 2 and 3 week averages. Two acceptable choices:
--
--   Drop them. Add "where weeks_in_avg = 4" in an outer query. The series
--   starts 3 weeks late and every point means the same thing.
--
--   Keep and label them. Plot them dashed, or show weeks_in_avg in the
--   tooltip. Useful when the early periods matter.
--
-- What is NOT acceptable is plotting them solid alongside the rest. A 1 week
-- "moving average" is just that week's value, and placing it on a smoothed
-- line implies a stability the data does not have. This is the kind of detail
-- nobody catches in review and everybody notices in a board meeting.
--
-- Printing weeks_in_avg is the habit: it makes the incompleteness visible
-- instead of something you have to remember.


-- 5. Time on market, stored vs computed, median vs mean.
select
    round(percentile_cont(0.5) within group (order by days_on_market))      as median_stored,
    round(avg(days_on_market))                                             as mean_stored,
    round(percentile_cont(0.5) within group
          (order by (current_date - listed_date)))                         as median_computed,
    count(*)                                                               as homes
from homes_for_rent;
-- 42 | 62 | 42 | 364

-- Why the two medians agree here: 01-seed.sql DERIVED listed_date from
-- days_on_market, so by construction they encode the same fact. It is an
-- artefact of the sandbox, not a property of the data model.
--
-- Why they will not agree in production: days_on_market is a number RentCast
-- computed AT THE MOMENT OF THE PULL. It is frozen. current_date keeps moving.
-- 3 weeks after a pull, every stored days_on_market is 21 days too low, and
-- the error grows every day until the next pull. With a 50 request monthly
-- quota, pulls are not frequent.
--
-- Which to publish: the computed one, current_date - listed_date, because it
-- is correct at query time regardless of when the data was pulled. Then say
-- so: "days on market computed from the listing date as of today, not from
-- RentCast's stored value, which was last refreshed on the 24th."
--
-- And the median, not the mean: 42 against 62 is a 48% overstatement. Time on
-- market is heavily right-skewed because most homes let quickly and a few sit
-- for 6 months. Cove's strategy book quotes 45 days median, and this is why.


-- 6. "Rooms added this week", three ways.
-- a) Calendar week starting Monday
select count(*) from homes_for_rent
where listed_date >= date_trunc('week', current_date);
-- 74

-- b) Trailing 7 days including today
select count(*) from homes_for_rent
where listed_date >= current_date - 7;
-- 86

-- c) Trailing 7 days ending yesterday
select count(*) from homes_for_rent
where listed_date >= current_date - 8
  and listed_date <  current_date;
-- 61

-- Three defensible definitions, 3 different numbers, a 41% spread between the
-- highest and lowest. Any of them could be put on a homepage and called "rooms
-- added this week".
--
-- Which I would ship: (c), trailing 7 days ending yesterday.
--
-- Why:
--   (a) is wrong on a Tuesday. The calendar week has 2 days in it, so the
--       number craters every Monday and climbs all week. A visitor on Monday
--       morning sees a near-empty site. The number is also not comparable to
--       the week before until Sunday night.
--   (b) includes a partial day. Today is still accumulating, so the figure
--       changes between a visitor's morning and evening, which looks
--       unreliable if anyone notices.
--   (c) is always exactly 7 complete days, so it is stable within a day,
--       comparable to any other 7 day window, and never shows a Monday cliff.
--
-- Whichever is chosen, 2 things must be true: it is written down where the
-- next person can find it, and the website and any internal report use the
-- same one. Two numbers labelled "this week" that disagree is how an analyst
-- loses credibility for something that was never a mistake.


-- 7. Age distribution of current stock.
select
    width_bucket(current_date - listed_date, 0, 180, 6) as age_bucket,
    count(*)                                            as homes,
    min(current_date - listed_date)                     as youngest_days,
    max(current_date - listed_date)                     as oldest_days
from homes_for_rent
group by age_bucket
order by age_bucket;

--  1 | 160 | 0  | 29
--  2 |  40 | 30 | 59
--  3 |  46 | 60 | 89
--  4 |  42 | 90 | 119
--  5 |  33 | 120| 149
--  6 |  43 | 150| 179
--
-- 160 of 364 homes, 44%, were listed in the last 30 days. The remaining 204
-- are spread fairly evenly across the older buckets.
--
-- This is an honest and genuinely useful statement about Cove's supply: it is
-- mostly fresh, with a persistent tail of about 200 homes that have been
-- sitting for a month or more. The 43 homes over 150 days old are the outreach
-- list, since those agents have a problem Cove can solve.
--
-- Notice that no bucket 0 or bucket 7 appears. Nothing has a negative age
-- (you cannot list in the future) and nothing is older than 179 days (the
-- oldest listing in the table). Confirming that is the habit from yesterday.


-- 8. The regression.
with weekly as (
    select
        date_trunc('week', listed_date)::date as week_start,
        count(*)                              as homes
    from homes_for_rent
    where listed_date < date_trunc('week', current_date)   -- drop the partial week
    group by 1
)
select
    count(*)                                                                      as weeks,
    round((regr_slope(homes, extract(epoch from week_start)) * 604800)::numeric, 2) as homes_per_week_change,
    round(regr_intercept(homes, extract(epoch from week_start))::numeric, 1)       as intercept,
    round(regr_r2(homes, extract(epoch from week_start))::numeric, 3)              as r_squared
from weekly;

-- A clear positive slope and a respectable R squared.
--
-- extract(epoch from date) turns the date into seconds since 1970, because a
-- regression needs numbers on both axes. Multiplying the slope by 604800
-- (seconds in a week) converts "change per second" back into "change per
-- week", which is the only unit a human can read.
--
-- The "where listed_date < date_trunc('week', current_date)" matters: with the
-- partial week included, that week is both the most extreme point and
-- incomplete, which inflates the slope. Excluding the current period from a
-- trend is not optional.
--
-- And the slope is still describing an artifact. See exercise 9. The
-- statistics are computed correctly on the rows they were given. They cannot
-- detect that the wrong rows are missing, and no amount of R squared will tell
-- you. That is the whole point of today.


-- 9. The paragraph.
--
-- "Short answer: I can tell you what our supply looks like right now, but this
--  data cannot honestly show growth over 6 months, and I want to explain why
--  before you see a chart from anyone that does.
--
--  What is real: 364 homes are listed today. 160 of them, 44%, went up in the
--  last 30 days. Half of all live listings have been on the market 42 days or
--  fewer, and 43 homes have been sitting for more than 150 days, which is our
--  best outreach list. Median rent is $4,075 a month, $1,225 per room.
--
--  Why a growth chart would mislead: the listings table holds only ACTIVE
--  homes. It is a photograph of what is live right now, not a log of what was
--  listed when. A home listed in June is only still in the table if it has
--  failed to rent for 6 months, and most June listings have been rented or
--  withdrawn and deleted. So the further back the chart looks, the fewer
--  listings it can possibly find. Group that by week and you get a line that
--  rises steeply toward today, suggesting listings quadrupled in a month. Fit
--  a trend to it and you get a confident growth rate with a good R squared.
--  Every one of those numbers would be arithmetic performed correctly on the
--  wrong rows. The identical chart would appear if our listing volume had been
--  perfectly flat all year. This is survivorship bias, and it is the single
--  most common way a snapshot table produces a wrong trend.
--
--  What we would need to change to answer it properly, cheapest first:
--
--  1. Stop deleting. Keep Inactive rows permanently, with the date they went
--     inactive. That alone turns the table from a photograph into a log, and
--     it is a one line change to the loader.
--  2. Snapshot weekly. Write a dated row per week recording how many homes
--     were live, by neighborhood. 20 lines of SQL on a schedule, and from the
--     first week onward we can measure supply honestly.
--  3. Record the pull. The rentcast_pulls table already exists for this. Each
--     pull's row tells us what the data could possibly have contained on that
--     date, which is what makes an old number interpretable later.
--
--  None of this recovers the last 6 months, which are gone. It means that in
--  3 months we can answer the question, and today we cannot. I would rather
--  tell you that than hand you the chart."
--
-- Why this is the deliverable rather than the chart:
--
-- The chart takes 4 minutes and would have been accepted. The paragraph
-- identifies a thing the business needs to start recording, which is worth
-- more than any analysis that could be run on the current data, and it is the
-- difference between an analyst who produces outputs and one whose numbers
-- people trust.

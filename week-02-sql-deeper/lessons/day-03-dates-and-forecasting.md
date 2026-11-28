# Week 2, Day 3: Dates, time on market, and a forecast in SQL

**3 hours.** The day your existing skill transfers, and the day you learn why the obvious forecast on
this data would be badly wrong.

You already know how to forecast. What you do not yet know is the date toolkit, the gap-filling
problem, and the one piece of reasoning that separates a forecast from a chart that points upwards.

---

## 0:00 to 0:10, Why this matters at Cove

The homepage has an eyebrow that says "rooms added this week". It is currently hardcoded, and
replacing it with a real count from the data is item 1 on Cove's optimization list.

That sounds like a 1 line query. It is not, and the reasons are today's lesson:

1. **"This week" has to be defined.** Calendar week starting Monday? Trailing 7 days? They give
   different numbers, and one of them is wrong on a Tuesday.
2. **The current week is incomplete.** Today is the 28th. The week starting the 23rd has 6 days in it
   so far. Comparing it to last week's 7 days makes supply look like it fell.
3. **Weeks with no listings produce no row**, so a chart built straight from a `group by` has gaps
   that look like continuity.
4. **And the big one: the obvious trend in this data is not real.** You will produce a chart that
   appears to show listings growing 10x in 6 months, and by the end of today you will be able to
   explain exactly why that chart is an artifact and what the honest version is.

That last skill is the one that gets you trusted. Anyone can draw the line.

---

## 0:10 to 1:00, Concepts

### The date types, and which one you have

| Type | Holds | Example |
| --- | --- | --- |
| `date` | A calendar day, no time | `2026-11-28` |
| `timestamp` | A day and a time, **no time zone** | `2026-11-28 14:30:00` |
| `timestamptz` | A day, a time, and a zone | `2026-11-28 14:30:00-05` |
| `interval` | A duration | `30 days`, `1 month`, `2 hours` |

In our schema (`cove/sql/00-schema.sql`):

- `listed_date` is a `date`. No time, so no zone problem.
- `created_at` and `updated_at` are `timestamptz`.

**Gotcha 1: `timestamp` without a zone is almost always a bug waiting for a deadline.** It records
"14:30" with no statement of where, so the same value means different moments to different readers.
Use `timestamptz` for anything that records when something happened. Use `date` for a calendar day
that is genuinely zone-free, like a listing date.

**Gotcha 2: `current_date` and `now()` are different things.**

```sql
select current_date;              -- 2026-11-28            (a date)
select now();                     -- 2026-11-28 15:04:11-05 (a timestamptz)
select current_timestamp;         -- same as now()
```

Mixing them produces confusing comparisons. `where created_at > current_date` means "after midnight
today", which is probably not what you meant.

### Date arithmetic

```sql
select
    current_date,
    current_date - 30                        as thirty_days_ago,
    current_date - interval '30 days'        as same_but_a_timestamp,
    current_date + interval '1 month'        as next_month,
    current_date - listed_date               as days_listed
from homes_for_rent
limit 3;
```

Rules worth knowing:

- `date - integer` gives a **date**. `current_date - 30` is 30 days ago, as a date.
- `date - interval` gives a **timestamp**, because an interval can carry a time component. That
  silent type change catches people.
- `date - date` gives an **integer**, the number of days. This is how you compute days on market
  yourself rather than trusting a stored value.
- `interval '1 month'` is calendar-aware: added to 31 January it gives 28 February, not 31 February.
  `interval '30 days'` is exactly 30 days. They are not interchangeable and the difference shows up
  in month-end reporting every time.

### `date_trunc`, which is your pivot-by-month

This is the single most useful date function there is.

```sql
select
    date_trunc('month', listed_date)::date as month,
    count(*)                               as homes_listed
from homes_for_rent
group by month
order by month;
```

`date_trunc(unit, value)` throws away everything smaller than `unit`. Truncate `2026-11-28` to
`'month'` and you get `2026-11-01`. Every date in November becomes the same value, so `group by`
buckets them together.

| Unit | `2026-11-28` becomes |
| --- | --- |
| `'day'` | 2026-11-28 |
| `'week'` | 2026-11-23 (the **Monday**) |
| `'month'` | 2026-11-01 |
| `'quarter'` | 2026-10-01 |
| `'year'` | 2026-01-01 |

**Gotcha 3: `date_trunc('week', ...)` always starts the week on Monday, with no option.** If your
business reports Sunday to Saturday, you have to shift it yourself:

```sql
-- Weeks starting Sunday
date_trunc('week', listed_date + 1) - 1
```

Discovering this at the point where your numbers disagree with someone else's weekly report is a
genuinely bad afternoon. Agree the week definition before you build anything.

**Gotcha 4: `date_trunc` returns a timestamp even when given a date.** Cast it with `::date` or your
output is full of `00:00:00`, your chart labels are ugly, and joining it to a `date` column needs a
cast you did not expect.

The alternative for labels is `to_char`:

```sql
select
    to_char(listed_date, 'YYYY-MM')      as month_label,   -- '2026-11'
    to_char(listed_date, 'Mon YYYY')     as pretty,        -- 'Nov 2026'
    extract(dow from listed_date)        as day_of_week,   -- 0 is Sunday
    extract(month from listed_date)      as month_number
from homes_for_rent
limit 3;
```

**Gotcha 5: never `group by to_char(date, 'Mon YYYY')`.** It is text, so it sorts alphabetically:
April, August, December, February. Group by the truncated date and use `to_char` only for display.

### Time on market, 2 ways that can disagree

```sql
select
    round(percentile_cont(0.5) within group (order by days_on_market))      as median_stored,
    round(percentile_cont(0.5) within group
          (order by (current_date - listed_date)))                         as median_computed,
    round(avg(days_on_market))                                             as mean_stored
from homes_for_rent;
```

| median_stored | median_computed | mean_stored |
| --- | --- | --- |
| 42 | 42 | 62 |

Two observations.

**First, the median is 42 and the mean is 62.** That is a 48% gap, and it is yesterday's lesson
arriving in a new column. Time on market is heavily right-skewed: most homes go quickly and a few sit
for 6 months. Cove's strategy book quotes **45 days median**, not the mean, and now you know why: the
mean would have said 60-something and overstated how slow the market is by half.

**Second, the 2 medians agree here, and in production they will not.** They agree because the seed
derived `listed_date` from `days_on_market`. In production, `days_on_market` is a number RentCast
calculated **at the moment of the pull** and has been going stale ever since, while
`current_date - listed_date` recomputes on every query. 3 weeks after a pull, the stored value is 21
days too low.

**The rule: compute time on market from `listed_date`, not from the stored column, and say so.**

### The gap problem

```sql
select
    date_trunc('week', listed_date)::date as week,
    count(*)                              as homes_listed
from homes_for_rent
group by week
order by week;
```

26 rows. That looks complete, and it is only complete by luck: every week in our 179 day span happens
to have at least one listing. **A week with zero listings produces no row at all**, and a chart drawn
from those rows joins the 2 surrounding weeks with a straight line, which reads as "supply was steady"
when the truth was "supply was nothing".

This is week 1 day 4's lesson in time form: **a missing row is not a zero.** The fix is the same, a
`left join` from a complete list, except now you have to generate the list.

### `generate_series`, and gap filling

```sql
select generate_series(
    date_trunc('week', current_date - interval '8 weeks'),
    date_trunc('week', current_date),
    interval '1 week'
)::date as week;
```

`generate_series(start, stop, step)` produces one row per step. It is the only way to have rows for
periods your data does not cover, and it is the backbone of every time series query you will write.

Put it together:

```sql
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
        count(*)                              as homes_listed
    from homes_for_rent
    group by 1
)
select
    w.week_start,
    coalesce(l.homes_listed, 0)  as homes_listed
from weeks w
left join listed l on l.week_start = w.week_start
order by w.week_start;
```

**Read the shape**, because it is the template for everything time-based:

1. Generate a complete spine of periods.
2. Aggregate the actual data by the same period.
3. `left join` the data onto the spine.
4. `coalesce` the count to 0.

`left join` from the spine, `coalesce` the count. Exactly week 1 day 4, with `generate_series`
standing in for the `neighborhoods` table.

### Moving averages, which is where the frame clause earns its keep

Your Excel 4 week moving average, in SQL:

```sql
with weekly as (
    select
        date_trunc('week', listed_date)::date as week_start,
        count(*)                              as homes_listed
    from homes_for_rent
    group by 1
)
select
    week_start,
    homes_listed,
    round(avg(homes_listed) over (
        order by week_start
        rows between 3 preceding and current row
    ), 1) as moving_avg_4w
from weekly
order by week_start;
```

`rows between 3 preceding and current row` is this row plus the 3 before it, so 4 weeks. Yesterday's
frame clause, doing the job it exists for.

**Gotcha 6: the first 3 rows average fewer than 4 weeks.** Row 1 averages 1 week, row 2 averages 2.
They are not wrong, they are **incomplete**, and plotting them next to the later points implies a
smoothness that is not there. Either drop the first 3 rows or label them.

**Gotcha 7: a moving average over the gap-filled spine and one over the raw rows are different
numbers.** `rows between 3 preceding` counts **rows**, not weeks. With a missing week, "3 rows back"
reaches 4 weeks into the past. Always build the moving average on the gap-filled spine.

### The honest forecast, and why today's chart is a lie

Run the weekly counts and look at the end:

| week | homes_listed |
| --- | --- |
| ... | ... |
| 2026-10-26 | 19 |
| 2026-11-02 | 16 |
| 2026-11-09 | 25 |
| 2026-11-16 | 37 |
| 2026-11-23 | 74 |

Listings appear to have quadrupled in a month. A linear trend fitted to this says Cove will have
200 listings a week by Christmas. **Both of those statements are false**, and here is why.

#### Problem 1: survivorship bias

`homes_for_rent` contains only **Active** listings. It is a snapshot of what is live right now, not a
log of what was listed when.

A home listed in June is only still in this table if it has sat unrented for 6 months. Most June
listings were rented or withdrawn and are gone. A home listed last week is almost certainly still
live.

So the further back you look, the more of that week's listings have been filtered out. **The ramp is
not growth in supply, it is decay in survival.** Exactly the same chart would appear if Cove's
listing volume had been perfectly flat all year.

This is one of the most common serious analytical errors there is, it appears in almost every
"snapshot" table, and the tell is always the same: a trend that points toward the present in a dataset
that only contains things that still exist.

**The test:** does your table contain rows for things that have ended? `rental_listings` has 400 rows
including 36 `Inactive` ones, but those 36 are only the homes that went inactive and have not been
purged. There is no record of listings that were rented and deleted. So the honest answer is: **this
data cannot support a listings-over-time trend at all.** What it can support is a statement about the
current stock and its age distribution.

#### Problem 2: the final period is incomplete

The week starting 23 November has 6 days of data because today is the 28th. Even with no bias, that
bar is short and the comparison to last week is wrong. **Always exclude the current period from a
trend**, or label it clearly as partial. In our data the final week looks like the biggest, which
makes this one easy to miss.

#### Problem 3: a linear fit on 26 points of a seasonal business

Rental markets in Miami have a season. 6 months of data cannot separate trend from season, and a
linear regression will happily fit a line through the season and call it growth. You need at least 2
full cycles before the word "trend" is honest.

#### What you can legitimately produce

```sql
-- The age distribution of current stock. Honest, useful, and not a trend.
select
    width_bucket(current_date - listed_date, 0, 180, 6) as age_bucket,
    count(*)                                            as homes,
    round(percentile_cont(0.5) within group
          (order by (current_date - listed_date)))       as median_days
from homes_for_rent
group by age_bucket
order by age_bucket;
```

And the sentence that goes with it:

> 364 homes are currently listed. Half have been on the market 42 days or fewer. This is a snapshot
> of live listings, not a log, so it cannot be used to measure listings over time: older weeks appear
> smaller only because those homes have since been rented or withdrawn. Measuring supply growth
> requires either keeping `Inactive` rows permanently, or a weekly snapshot table, neither of which
> exists yet.

That last clause is the valuable part. You have identified a thing the business needs to start
recording, which is worth more than any chart you could have drawn from what it already has.

#### Writing a trend line, for when you have honest data

Postgres has it built in, so you do not need to port your Excel formula:

```sql
with weekly as (
    select
        date_trunc('week', listed_date)::date as week_start,
        count(*)                              as homes_listed
    from homes_for_rent
    where listed_date < date_trunc('week', current_date)   -- drop the partial week
    group by 1
)
select
    count(*)                                               as weeks,
    round(regr_slope(homes_listed, extract(epoch from week_start))::numeric * 604800, 2)
                                                           as homes_per_week_change,
    round(regr_r2(homes_listed, extract(epoch from week_start))::numeric, 3) as r_squared
from weekly;
```

| Function | Gives you |
| --- | --- |
| `regr_slope(y, x)` | The slope of the least-squares line |
| `regr_intercept(y, x)` | Where it crosses zero |
| `regr_r2(y, x)` | R squared, how much of the variance the line explains |
| `corr(y, x)` | Correlation coefficient |

`extract(epoch from date)` converts a date to seconds, because the regression needs a number.
Multiplying the slope by 604,800 (seconds in a week) converts it back to "change per week".

**Gotcha 8: a high R squared on a biased dataset is a confident wrong answer.** This query will give
you a strong positive slope and a respectable R squared, and the answer is still an artifact. The
statistics cannot detect the bias, because the bias is in which rows exist, and the only defence is
knowing how your table is populated.

> **Update 2 artifacts.** Add a "time" section to "Where every Cove number comes from": the week
> definition you agreed, whether the current period is included, and whether the series is gap-filled.
> Then add the survivorship bias case to your "Cove data model" page, drawn: `rental_listings` with
> the arrow showing what gets deleted, and a note that the table is a snapshot and not a log.

---

## 1:00 to 1:45, Walk through

```sql
-- 1. The span of the data
select min(listed_date), max(listed_date), max(listed_date) - min(listed_date) as days
from homes_for_rent;
-- 2026-06-02 to 2026-11-28, 179 days

-- 2. date_trunc, four ways
select
    listed_date,
    date_trunc('week',    listed_date)::date as week,
    date_trunc('month',   listed_date)::date as month,
    date_trunc('quarter', listed_date)::date as quarter,
    to_char(listed_date, 'Mon YYYY')         as label
from homes_for_rent
order by listed_date
limit 5;
-- Note the week always starts on a Monday.

-- 3. Gotcha 5, demonstrated. Run both and read the order.
select to_char(listed_date, 'Mon YYYY') as m, count(*)
from homes_for_rent group by m order by m;
-- Aug, Jul, Jun, Nov, Oct, Sep. Alphabetical. Useless.

select date_trunc('month', listed_date)::date as m, count(*)
from homes_for_rent group by m order by m;
-- Chronological. Correct.

-- 4. Weekly counts, raw
select date_trunc('week', listed_date)::date as week, count(*) as homes
from homes_for_rent group by week order by week;
-- 26 rows. Look at the last 5. Then look at the first 5.

-- 5. The gap-filled version
with weeks as (
    select generate_series(
        date_trunc('week', (select min(listed_date) from homes_for_rent)),
        date_trunc('week', current_date),
        interval '1 week')::date as week_start
),
listed as (
    select date_trunc('week', listed_date)::date as week_start, count(*) as homes
    from homes_for_rent group by 1
)
select w.week_start, coalesce(l.homes, 0) as homes
from weeks w
left join listed l on l.week_start = w.week_start
order by w.week_start;
-- Same 26 rows here, because no week is empty. Build it this way anyway: the
-- day a week IS empty, this version is right and the other one lies.

-- 6. The 4 week moving average
with weeks as (
    select generate_series(
        date_trunc('week', (select min(listed_date) from homes_for_rent)),
        date_trunc('week', current_date),
        interval '1 week')::date as week_start
),
listed as (
    select date_trunc('week', listed_date)::date as week_start, count(*) as homes
    from homes_for_rent group by 1
),
spine as (
    select w.week_start, coalesce(l.homes, 0) as homes
    from weeks w left join listed l on l.week_start = w.week_start
)
select
    week_start,
    homes,
    round(avg(homes) over (order by week_start
                           rows between 3 preceding and current row), 1) as ma_4w,
    count(*)  over (order by week_start
                    rows between 3 preceding and current row)           as weeks_in_avg
from spine
order by week_start;
-- weeks_in_avg shows 1, 2, 3, 4, 4, 4... The first 3 rows are incomplete
-- averages. Printing that column is how you avoid charting them as if they
-- were not.

-- 7. Time on market, stored vs computed, median vs mean
select
    round(percentile_cont(0.5) within group (order by days_on_market))  as median_stored,
    round(percentile_cont(0.5) within group
          (order by (current_date - listed_date)))                      as median_computed,
    round(avg(days_on_market))                                          as mean_stored,
    count(*)                                                            as homes
from homes_for_rent;
-- 42, 42, 62, 364. The median and the mean differ by 48%.

-- 8. The chart that lies. Look at it properly.
select
    date_trunc('month', listed_date)::date as month,
    count(*)                               as homes_still_listed
from homes_for_rent
group by month
order by month;
-- June: a handful. November: most of the table.
-- Now say out loud why, before reading on.

-- 9. The honest version: age of current stock
select
    width_bucket(current_date - listed_date, 0, 180, 6) as age_bucket,
    count(*)                                            as homes,
    min(current_date - listed_date)                     as youngest,
    max(current_date - listed_date)                     as oldest
from homes_for_rent
group by age_bucket
order by age_bucket;

-- 10. The regression, and the trap
with weekly as (
    select date_trunc('week', listed_date)::date as week_start, count(*) as homes
    from homes_for_rent
    where listed_date < date_trunc('week', current_date)
    group by 1
)
select
    count(*) as weeks,
    round((regr_slope(homes, extract(epoch from week_start)) * 604800)::numeric, 2) as per_week_change,
    round(regr_r2(homes, extract(epoch from week_start))::numeric, 3)               as r_squared
from weekly;
-- A confident positive slope with a decent R squared, describing an artifact.
-- The statistics are correct. The conclusion would be wrong. That gap is the
-- most important thing in this lesson.
```

---

## 1:45 to 2:40, Your turn

`week-02-sql-deeper/exercises/day-03.sql`.

1. Return the first and last `listed_date` and the span in days. **2026-06-02 to 2026-11-28, 179
   days.**
2. Monthly listing counts, chronologically. Then write the same query grouping by
   `to_char(listed_date, 'Mon YYYY')` and explain in a comment why the second one is unusable.
3. Weekly listing counts with a gap-filled spine from the first listing to the current week, zeros
   where there is no data. **26 rows.**
4. Add a 4 week moving average to exercise 3, plus a column showing how many weeks each average is
   actually based on. In a comment, say what you would do with the first 3 rows.
5. In one row: median and mean `days_on_market`, and the median computed from `listed_date` instead.
   **42, 62, 42.** In a comment, explain why the 2 medians agree here and would not in production, and
   which you would publish.
6. "Rooms added this week." Write it 3 ways: calendar week starting Monday, trailing 7 days, and
   trailing 7 days ending yesterday. Report all 3 numbers and say which you would put on the homepage
   and why.
7. The age distribution of current stock in 6 buckets from 0 to 180 days, with the youngest and oldest
   in each bucket.
8. Run the regression on weekly counts, excluding the partial week. Report the slope and R squared.
9. **The judgement call, and the real deliverable.** Write the paragraph you would send to the owner
   in reply to "can you chart our listing growth over the last 6 months?". It has to: give them
   something real, explain why the obvious chart would mislead, name the bias, and say precisely what
   the business would need to start recording to answer the question properly. Put it in a comment at
   the end of your exercise file.

---

## 2:40 to 2:55, Check yourself

`solutions/day-03.sql`.

### Common mistakes

| What you did | What you saw | Why |
| --- | --- | --- |
| `group by to_char(date, 'Mon YYYY')` | Aug, Dec, Feb, Jan | Text sorts alphabetically. Group by the truncated date |
| No `::date` after `date_trunc` | `00:00:00` everywhere, and a failed join | `date_trunc` returns a timestamp |
| Assumed `date_trunc('week')` starts Sunday | Numbers that disagree with someone else's report | It is always Monday, with no option |
| Charted straight from a `group by` | A gap drawn as a straight line | A missing period produces no row. Gap-fill with `generate_series` |
| Included the current week in a trend | Apparent collapse, or apparent spike | The period is incomplete. Exclude or label it |
| Moving average over raw rows | A window reaching further back than intended | `rows between 3 preceding` counts rows, not weeks |
| Charted the first 3 moving-average points | Implied smoothness that is not there | Those averages cover 1, 2 and 3 weeks |
| Used `days_on_market` as if it were current | A figure too low by the age of the pull | Compute from `listed_date` |
| Used `avg(days_on_market)` | 62 instead of 42 | Right skew. 48% overstatement |
| Fitted a trend to a snapshot table | A confident, wrong growth rate | Survivorship bias. The rows that ended are not there |
| `where created_at > current_date` | Only today's rows | `current_date` is midnight. Compare timestamps to timestamps |

### Gotcha review

1. What does `date_trunc('week', ...)` use as the first day of the week, and can you change it?
2. Why must you never `group by to_char(date, 'Mon YYYY')`?
3. What is the difference between `interval '1 month'` and `interval '30 days'`?
4. A week with no listings: what does a plain `group by` give you, and what does a chart do with it?
5. Why is the median time on market 42 and the mean 62?
6. Why would the stored `days_on_market` and the computed one disagree in production?
7. Explain survivorship bias in this table in 2 sentences, as if to the owner.
8. What would Cove need to start recording to measure listing growth honestly?

---

## 2:55 to 3:00, Done when

- [ ] All 9 exercises written by me, answers matching the stated numbers
- [ ] I can write the gap-filled time series template from memory
- [ ] I exclude or label the current period without being reminded
- [ ] I can explain survivorship bias in this table in 2 sentences
- [ ] Both artifacts updated: the time section, and the snapshot-not-a-log note on the data model
- [ ] `Confidence` and `Actual` set on the card
- [ ] 3 lines in `my-answers/log.md`

**Move the card to Review, then Done.**

### Tomorrow

Indexes and `EXPLAIN`. Why the `/homes` page is fast, how to prove it, and how to prove your fix
worked rather than hoping it did.

# Week 2, Day 2: Medians, percentiles and distributions

**3 hours.** Every number Cove publishes is a median. Today you learn why, and how to produce one.

Yesterday you used `avg()` freely. Today it stops being the default, and you get the tools to say
something true about a distribution instead of something average about it.

---

## 0:00 to 0:10, Why this matters at Cove

Look at the figures in Cove's own strategy book and notice what they all have in common:

> **$1,200** median rent per bedroom. **$3,475** median monthly rent for the whole home. **45 days**
> median time a listed home sits on the market.

Three headline numbers, all medians, none of them averages. That is not a style choice. Here is the
same question answered both ways on our sandbox:

| Statistic | Whole-home rent |
| --- | --- |
| Mean (`avg`) | 4,135 |
| Median | 4,075 |
| Mode | 3,475 |

60 dollars apart, which looks harmless. It is harmless here because this is synthetic data generated
from a roughly symmetric distribution. **Real rent data is not symmetric**, and in production that
gap runs to hundreds of dollars, always in the same direction: the mean is higher, because a handful
of waterfront mansions pull it up and nothing pulls it back down. There is no such thing as a home
that rents for negative 8,000 dollars.

So: publish the mean and you overstate what a real person pays. Someone budgets against your number,
searches for homes at it, finds nothing, and stops trusting the site. That is the actual cost.

Today's other job is the one from the strategy book's follow-up list:

> Produce live home counts and median price per room for each of the 11 neighborhoods.

By 1:45 you will have it, including the decision about how small a group can get before you refuse
to publish a figure for it.

---

## 0:10 to 1:00, Concepts

### Mean, median and mode, and when each lies

| Statistic | What it is | SQL | Lies when |
| --- | --- | --- | --- |
| **Mean** | Total divided by count | `avg(price)` | The distribution is skewed, or there are outliers |
| **Median** | The middle value when sorted | `percentile_cont(0.5) within group (order by price)` | The distribution is bimodal, or the group is tiny |
| **Mode** | The most common value | `mode() within group (order by price)` | Values are continuous, so nothing repeats |

**Skew**, since the lessons have not defined it: a distribution is **right-skewed** when there is a
long tail of high values. Rent, income, house prices, time on market, page load times, and almost
every business metric you will meet are right-skewed, because they have a hard floor at zero and no
ceiling.

For a right-skewed distribution, **mean > median**, always. That is not a coincidence, it is the
definition playing out, and it is why "average" quietly overstates nearly every metric in business.

Our sandbox is deliberately mild: mean 4,135, median 4,075, so the mean is 1.5% high. Keep that in
mind as a floor rather than a typical case.

### `percentile_cont`, and the strange syntax

```sql
select
    round(percentile_cont(0.5) within group (order by price)) as median_price
from homes_for_rent;
-- 4075
```

The syntax looks unlike anything else in SQL, so take it apart:

| Piece | Means |
| --- | --- |
| `percentile_cont(0.5)` | I want the value at the 50th percentile. The argument is a fraction, 0 to 1 |
| `within group (order by price)` | Sort by `price` to work out what "the middle" is |

This is called an **ordered-set aggregate**: an aggregate that needs its input sorted before it can
compute anything. `avg()` does not care about order. A median is defined entirely by order, so the
sort has to be part of the call.

It is still an aggregate, which means it works with `group by` exactly as `avg()` does:

```sql
select
    hood,
    count(*)                                                as homes,
    round(percentile_cont(0.5) within group (order by per_room)) as median_per_room
from homes_for_rent
where hood is not null
group by hood
order by median_per_room;
```

### `percentile_cont` versus `percentile_disc`

| Function | On an even-numbered set | Returns |
| --- | --- | --- |
| `percentile_cont` | Interpolates between the 2 middle values | A value that may not exist in your data |
| `percentile_disc` | Picks the lower of the 2 middle values | Always a real value from your data |

`cont` is continuous, `disc` is discrete. On our 364 homes both give 4,075, so the distinction is
invisible today. It matters when it matters a lot:

- **Use `cont` for money, durations, scores.** A median rent of 4,062.50 is a perfectly sensible
  number even if no home is listed at it.
- **Use `disc` when the value must be a real one.** "Show me the median listing" needs an actual
  listing. "The median listing is 4,062.50" is not a listing.

**Gotcha 1: `percentile_cont` can return a value that exists nowhere in your data, and someone will
ask you to show them that home.** Know which function you used before that conversation.

### Quartiles, and the whole distribution in 1 row

```sql
select
    count(*)                                                      as homes,
    round(min(per_room))                                          as lowest,
    round(percentile_cont(0.25) within group (order by per_room))  as q1,
    round(percentile_cont(0.50) within group (order by per_room))  as median,
    round(percentile_cont(0.75) within group (order by per_room))  as q3,
    round(max(per_room))                                          as highest
from homes_for_rent;
```

| homes | lowest | q1 | median | q3 | highest |
| --- | --- | --- | --- | --- | --- |
| 364 | 905 | 1113 | 1225 | 1375 | 3175 |

**Read that row as a sentence**, because this is the skill: "Half of all rooms are between 1,113 and
1,375 a month. A quarter are under 1,113. A quarter are over 1,375. The cheapest is 905 and the
dearest is 3,175."

That sentence is worth 10 times the single number 1,225, and it is one query. The gap between q1 and
q3 is the **interquartile range**, and it is the honest measure of spread for skewed data. Note also
that the distance from the median up to the max (1,950) is far larger than the distance down to the
min (320). That asymmetry **is** the skew, visible in 6 numbers.

### Several percentiles in one call

```sql
select
    percentile_cont(array[0.1, 0.25, 0.5, 0.75, 0.9])
        within group (order by per_room) as p
from homes_for_rent;
```

Pass an array, get an array back. Useful when you want a lot of points and do not want to write the
clause 5 times.

```sql
select
    round(percentile_cont(0.10) within group (order by per_room)) as p10,
    round(percentile_cont(0.90) within group (order by per_room)) as p90
from homes_for_rent;
-- 1044 and 1650
```

**p10 to p90 is the range that excludes the weird tails on both ends.** For Cove it is the honest
answer to "what should I expect to pay for a room": between 1,044 and 1,650, with half of all rooms
between 1,113 and 1,375.

### The small group problem, which is the real lesson

```sql
select
    hood,
    count(*)                                                     as homes,
    round(percentile_cont(0.5) within group (order by per_room)) as median_per_room
from homes_for_rent
where hood is not null
group by hood
order by homes asc;
```

Aventura returns a median from 5 homes. Coconut Grove from 6. That is a number with a decimal point
and an air of authority, computed from 5 data points, which will be screenshotted into a deck and
quoted for a year.

**A median of 5 values is the third one. Change one listing and it moves hundreds of dollars.**

So you need a floor, and you need to decide it **before** you look at the results:

```sql
select
    hood,
    count(*)                                                     as homes,
    round(percentile_cont(0.5) within group (order by per_room))  as median_per_room,
    round(avg(per_room))                                          as avg_per_room
from homes_for_rent
where hood is not null
group by hood
having count(*) >= 8
order by median_per_room;
```

| hood | homes | median_per_room | avg_per_room |
| --- | --- | --- | --- |
| kendall | 11 | 983 | 1142 |
| little-havana | 12 | 1075 | 1115 |
| south-miami | 10 | 1082 | 1117 |
| mimo | 10 | 1275 | 1328 |
| wynwood | 8 | 1344 | 1353 |
| brickell | 10 | 1412 | 1621 |
| downtown | 10 | 1417 | 1436 |
| key-biscayne | 14 | 1538 | 1675 |
| coral-gables | 11 | 1617 | 1606 |

9 neighborhoods qualify. 3 do not: Morningside with 0, Aventura with 5, Coconut Grove with 6.

Now look at the 2 columns together. **Kendall's median is 983 and its mean is 1,142, a gap of 16%.**
That is one expensive outlier in 11 homes dragging the mean up. Brickell is the same story, 1,412
against 1,621. Publish the mean for Kendall and you overstate the typical room by 159 dollars a
month, which over a year is nearly 2,000 dollars of a real person's money.

**Gotcha 2: a median with no count next to it is not a finding.** Always publish `n`. Always. If
there is no room on the card for it, there is no room for the median either.

**Gotcha 3: the floor is a judgement call, and it must be made before you see the numbers.** Pick 8,
or 10, or 30, for a stated reason. Picking it afterwards, when you can see which neighborhoods it
includes, is how a threshold becomes an argument rather than a method.

### What to do with the groups you suppressed

Not silence. **Say so.** The card for Aventura should read "too few listings to quote" and not a
blank or, worse, a median from 5 homes. The sentence to a stakeholder is:

> Median price per room, by neighborhood, for the 9 neighborhoods with 8 or more Active listings.
> Aventura (5) and Coconut Grove (6) are below that floor and Morningside has none, so they are shown
> as insufficient data rather than given a figure. All figures cover tagged homes only, which is 107
> of 364 Active listings.

That is the deliverable. The SQL was 9 lines and the paragraph is the part that makes it usable.

### Histograms with `width_bucket`

```sql
select
    width_bucket(per_room, 800, 2000, 6)  as bucket,
    count(*)                              as homes
from homes_for_rent
group by bucket
order by bucket;
```

| bucket | homes | Means |
| --- | --- | --- |
| 1 | 14 | 800 to 1,000 |
| 2 | 144 | 1,000 to 1,200 |
| 3 | 122 | 1,200 to 1,400 |
| 4 | 36 | 1,400 to 1,600 |
| 5 | 26 | 1,600 to 1,800 |
| 6 | 7 | 1,800 to 2,000 |
| 7 | 15 | **over 2,000** |

`width_bucket(value, low, high, count)` splits the range from `low` to `high` into `count` equal
buckets and tells you which one each value falls into.

**Gotcha 4: it returns `count + 1` for anything above `high`, and 0 for anything below `low`.** Those
overflow buckets are easy to miss and they are often the interesting part. Here bucket 7 holds 15
rooms over 2,000 a month, which is 4% of supply and exactly the tail that drags the mean. If you had
written `order by bucket limit 6` you would never have seen them.

Read the shape: 266 of 364 rooms, 73%, fall between 1,000 and 1,400. That concentration is the real
story about Cove's supply, and it is more useful than any single statistic.

### Comparing medians across a dimension

```sql
select
    beds,
    count(*)                                                     as homes,
    round(percentile_cont(0.5) within group (order by per_room))  as median_per_room
from homes_for_rent
group by beds
order by beds;
```

| beds | homes | median_per_room |
| --- | --- | --- |
| 1 | 21 | 2075 |
| 2 | 52 | 1432 |
| 3 | 140 | 1246 |
| 4 | 98 | 1150 |
| 5 | 37 | 1075 |
| 6 | 16 | 1015 |

**This is a genuine business finding and it is Cove's entire thesis in 6 rows.** A room in a 6
bedroom house costs half what a 1 bedroom home costs. Sharing a big house is the cheapest way to live
in Miami, by a factor of 2, and the data says so monotonically with no exceptions.

Notice also that this is the one place today where you could use `avg` and reach the same conclusion,
because the pattern is so strong. Checking whether your choice of statistic changes the conclusion is
itself worth doing: when it does not, you can relax, and when it does, that is the finding.

### Medians and window functions

Yesterday's `over` works here too:

```sql
select
    id,
    hood,
    per_room,
    round(percentile_cont(0.5) within group (order by per_room)
          over (partition by hood))  as hood_median
from homes_for_rent
where hood is not null;
```

**Gotcha 5: that does not work.** Ordered-set aggregates cannot be used as window functions in
Postgres. You get:

```
ERROR: OVER is not supported for ordered-set aggregate percentile_cont
```

The workaround is a CTE and a join, which is a genuinely useful shape:

```sql
with medians as (
    select
        hood,
        percentile_cont(0.5) within group (order by per_room) as hood_median
    from homes_for_rent
    where hood is not null
    group by hood
)
select
    h.id,
    h.hood,
    h.per_room,
    round(m.hood_median)                   as hood_median,
    round(h.per_room - m.hood_median)      as vs_hood_median
from homes_for_rent h
join medians m on m.hood = h.hood
order by vs_hood_median desc
limit 5;
```

That is the `/homes` page's "below the median for this neighborhood" badge, which is the feature that
makes price per room meaningful to a visitor.

> **Build the "Where every Cove number comes from" artifact today.** One row per published figure:
> the number, the query that produced it, the population it covers, its as-of date, and what it
> excludes. Start with the 5 in today's lesson. You will add to it every week, and in week 4 it
> becomes the provenance page that ships with your feature.

---

## 1:00 to 1:45, Walk through

```sql
-- 1. The 3 statistics, side by side
select
    round(avg(price))                                        as mean_price,
    round(percentile_cont(0.5) within group (order by price)) as median_price,
    mode() within group (order by price)                     as modal_price
from homes_for_rent;
-- 4135, 4075, 3475. The mean is 1.5% above the median, and in production that
-- gap is far larger and in the same direction.

-- 2. cont vs disc
select
    percentile_disc(0.5) within group (order by price) as disc,
    percentile_cont(0.5) within group (order by price) as cont
from homes_for_rent;
-- Identical here. Try it on a tiny even-sized group to see them diverge:
select
    percentile_disc(0.5) within group (order by price) as disc,
    percentile_cont(0.5) within group (order by price) as cont
from homes_for_rent where hood = 'aventura';

-- 3. The whole distribution in one row
select
    count(*)                                                      as homes,
    round(min(per_room))                                          as lowest,
    round(percentile_cont(0.25) within group (order by per_room))  as q1,
    round(percentile_cont(0.50) within group (order by per_room))  as median,
    round(percentile_cont(0.75) within group (order by per_room))  as q3,
    round(max(per_room))                                          as highest
from homes_for_rent;
-- Say it as a sentence out loud before moving on.

-- 4. The tails
select
    round(percentile_cont(0.10) within group (order by per_room)) as p10,
    round(percentile_cont(0.90) within group (order by per_room)) as p90
from homes_for_rent;
-- 1044 and 1650

-- 5. The small group problem, visible
select
    hood,
    count(*)                                                     as homes,
    round(percentile_cont(0.5) within group (order by per_room))  as median_per_room
from homes_for_rent
where hood is not null
group by hood
order by homes asc;
-- Aventura: a median from 5 homes. Would you put that on a public web page?

-- 6. The deliverable, with a floor
select
    hood,
    count(*)                                                     as homes,
    round(percentile_cont(0.5) within group (order by per_room))  as median_per_room,
    round(avg(per_room))                                          as avg_per_room,
    round(avg(per_room)) - round(percentile_cont(0.5) within group (order by per_room)) as mean_minus_median
from homes_for_rent
where hood is not null
group by hood
having count(*) >= 8
order by median_per_room;
-- 9 rows. Look at mean_minus_median: Kendall +159, Brickell +209.
-- Those are the neighborhoods where using the average would mislead most.

-- 7. The histogram, including the overflow bucket
select width_bucket(per_room, 800, 2000, 6) as bucket, count(*) as homes
from homes_for_rent
group by bucket
order by bucket;
-- 7 buckets, not 6. Bucket 7 is "over 2000" and holds 15 rooms.

-- 8. Cove's thesis in 6 rows
select
    beds,
    count(*)                                                     as homes,
    round(percentile_cont(0.5) within group (order by per_room))  as median_per_room
from homes_for_rent
group by beds
order by beds;
-- 1 bed: 2075. 6 bed: 1015. Sharing a big house halves the cost of a room.

-- 9. Break gotcha 5 on purpose
select id, hood,
       percentile_cont(0.5) within group (order by per_room) over (partition by hood)
from homes_for_rent;
-- ERROR: OVER is not supported for ordered-set aggregate percentile_cont

-- 10. The workaround, which is the /homes badge
with medians as (
    select hood,
           percentile_cont(0.5) within group (order by per_room) as hood_median,
           count(*) as homes
    from homes_for_rent
    where hood is not null
    group by hood
)
select
    h.id, h.hood, h.beds, h.per_room,
    round(m.hood_median)              as hood_median,
    round(h.per_room - m.hood_median) as vs_median,
    m.homes                           as homes_in_hood
from homes_for_rent h
join medians m on m.hood = h.hood
where m.homes >= 8
order by vs_median asc
limit 10;
-- The 10 best-value rooms relative to their own neighborhood, excluding
-- neighborhoods too small to have a trustworthy median.
```

---

## 1:45 to 2:40, Your turn

`week-02-sql-deeper/exercises/day-02.sql`.

1. In one row: the mean, median and mode of `price` across Active homes, plus the mean minus the
   median. **4,135 / 4,075 / 3,475.**
2. The full 6 number distribution of `per_room`: count, min, q1, median, q3, max. Then write the
   one-sentence plain-English reading of it in a comment.
3. p10 and p90 of `per_room`. **1,044 and 1,650.** Then count how many homes are above p90.
   **Expected: 36.** In a comment, explain why it is 36 and not 36.4.
4. Median `per_room` by neighborhood with a count, for neighborhoods with 8 or more homes, cheapest
   first. **9 rows, Kendall first at 983.**
5. Add the mean to exercise 4 and a column for mean minus median. Which neighborhood has the biggest
   gap, and what does that tell you about its listings? **Brickell, +209.**
6. Median `per_room` by bedroom count. **6 rows, from 2,075 down to 1,015.** In a comment, write the
   sentence you would put in front of the owner.
7. A histogram of `price` from 2,000 to 6,000 in 8 buckets. **Expected: 10 buckets, not 8: bucket 0
   holds 7 homes and bucket 9 holds 23.** In a comment, say why you checked both ends.
8. Using a CTE and a join, return the 10 rooms that are furthest **below** their own neighborhood's
   median, excluding neighborhoods with fewer than 8 homes.
9. **The judgement call.** Write the query for median `per_room` by neighborhood with **no** minimum
   group size, then the version with a floor of 8. In a comment: state your floor, justify it, say
   what you would put on the card for a suppressed neighborhood, and write the full provenance
   sentence you would send with the figures.

---

## 2:40 to 2:55, Check yourself

`solutions/day-02.sql`.

### Common mistakes

| What you did | What you saw | Why |
| --- | --- | --- |
| `median(price)` | `ERROR: function median(integer) does not exist` | There is no `median` in Postgres. Use `percentile_cont` |
| Forgot `within group (order by ...)` | A syntax error | A percentile is defined by order. The sort is part of the call |
| `percentile_cont(50)` | `ERROR: percentile value 50 is not between 0 and 1` | The argument is a fraction |
| Published a median from 5 homes | A number that will move hundreds of dollars next week | Set a floor with `having count(*) >= n` |
| Published a median with no count | A figure nobody can judge | Always print `n` |
| Used `avg` for a headline rent figure | A number higher than anyone actually pays | Right skew. The mean is pulled up by the tail |
| `percentile_cont(0.5) ... over (partition by ...)` | `ERROR: OVER is not supported for ordered-set aggregate` | Use a CTE and a join |
| `width_bucket` with `limit 6` | Lost the 15 most expensive rooms | Overflow is bucket `count + 1` |
| Picked the floor after seeing the results | A threshold that is an argument, not a method | Decide first, for a stated reason |

### Gotcha review

1. Why is the mean higher than the median for rent, and is that a coincidence?
2. What is the difference between `percentile_cont` and `percentile_disc`, and when does it matter?
3. Why must a median always be published with a count?
4. What does `width_bucket` do with a value above the top of your range?
5. Why can `percentile_cont` not be used with `over (partition by ...)`, and what do you do instead?
6. Read the 6 number distribution aloud as a sentence. Can you?
7. Your floor is 8 homes. A stakeholder asks for Aventura's median anyway. What do you say?

---

## 2:55 to 3:00, Done when

- [ ] All 9 exercises written by me, answers matching the stated numbers
- [ ] I can write a median with `percentile_cont` from memory
- [ ] I never publish a median without a count, and I set the floor before looking
- [ ] I can explain right skew in one sentence
- [ ] The "Where every Cove number comes from" artifact exists, with today's 5 figures
- [ ] `Confidence` and `Actual` set on the card
- [ ] 3 lines in `my-answers/log.md`

**Move the card to Review, then Done.**

### Tomorrow

Dates, time on market, and a forecast written in SQL. Your Excel forecasting skill, ported, plus an
honest conversation about what 60 days of history can and cannot support.

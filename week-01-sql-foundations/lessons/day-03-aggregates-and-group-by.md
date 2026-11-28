# Week 1, Day 3: Aggregates and `group by`

**3 hours.** This is your PivotTable, rebuilt. If you are good at pivots, today is the day SQL starts
feeling like an upgrade rather than a tax.

---

## 0:00 to 0:10, Why this matters at Cove

A pivot table answers one shape of question: **for each X, what is the Y of Z?** For each
neighborhood, what is the median rent? For each bedroom count, how many homes? For each listing
office, how many homes are sitting past the 45 day median?

That last one is a real Cove task. The strategy book says the outreach plan is "start with agents
whose homes sit past the 45 day median". Somebody has to produce that list, by office, with counts,
and that somebody is you. It is one query, and by 1:45 today you will have written it.

The difference between your pivot and your query is that the query is reproducible, reviewable, runs
against live data, and can be pasted into a message. Nobody has to trust that you dragged the right
field into the right box.

---

## GitHub block: push, and what `origin` means

**12 minutes.** You have commits. They are all still on your laptop.

### Local and remote

A **remote** is a copy of your repo that lives somewhere else. Yours has one, nicknamed **`origin`**,
and it is your fork on github.com. The nickname is a convention, nothing more: `origin` means "the
place I cloned from".

| Action | Direction | Button in VS Code |
| --- | --- | --- |
| **Push** | Your commits go up to `origin` | **Publish Branch**, or the sync arrows |
| **Pull** | Commits from `origin` come down to you | The same sync arrows |

**Until you push, your work exists in exactly one place.** A spilled coffee loses it. Push at the end
of every lesson, minimum.

### Do this now

1. Make sure today's commits are made (Source Control panel, nothing left under Changes).
2. In the Source Control panel, click **Publish Branch**. If the branch has been pushed before, the
   button is a circular pair of arrows at the bottom-left instead, next to the branch name.
3. Open your fork on github.com. At the top you will see a yellow banner naming your branch, with a
   **Compare and pull request** button. Do not click it yet, that is tomorrow.
4. Click the **branch dropdown** on the file list (it says `main`) and switch to `w1d3-group-by`. The
   files change. You are now reading your own work on github.com.
5. Click **Commits** on the right of the file list. Every commit you made today, with its message, in
   order. Click one. You get the **diff**: red lines removed, green lines added.

Read that diff properly. It is the first time you see your own work the way a reviewer sees it, and
it is why commit messages and small commits matter: a 40 line diff with a clear message is reviewable
in a minute, a 900 line diff with the message "updates" is not reviewable at all.

### Ahead, behind, and the arrows

Next to the branch name at the bottom-left, VS Code shows numbers:

- **`1 ↑`** means 1 commit of yours is not yet on GitHub. Push.
- **`3 ↓`** means GitHub has 3 commits you do not have. Pull.
- **Both** means you and someone else have both moved. Pull first, then push.

These are counts of **commits**, not minutes or files.

### Keeping your fork up to date with the course

The course repo will gain content. Your fork does not notice.

1. On your fork's front page, GitHub shows **Sync fork** when you are behind the original.
2. Click it, then **Update branch**.
3. In VS Code, switch to `main` and click the sync arrows to bring it down.

Do that at the start of each week.

### Gotchas

1. **"Push rejected" means someone else pushed first.** Pull, then push. Never force push.
2. **Pushing a branch does not merge it.** `main` is unchanged until a pull request is merged.
3. **A pushed secret is a leaked secret.** Removing it in a later commit does not remove it from
   history. If it happens, say so and rotate the key. Do not quietly delete it.
4. **Push often. There is no cost.** The habit of pushing only "when it is finished" is how people
   lose a day's work.

---

## 0:10 to 1:00, Concepts

### An aggregate collapses many rows into one number

Everything up to now returned one output row per input row. An aggregate function does the opposite:
it reads a whole set of rows and returns a single value.

```sql
select count(*) from rental_listings;         -- 400
select sum(price) from rental_listings;       -- 1,638,775 across all 400
select round(avg(price)) from rental_listings; -- 4,097
select min(price), max(price) from rental_listings; -- 1,675 and 7,375
```

The 6 you need today:

| Function | Excel equivalent | Returns |
| --- | --- | --- |
| `count(*)` | `COUNTA` of the whole row | The number of rows |
| `count(col)` | `COUNT` ignoring blanks | The number of rows where `col` is not NULL |
| `count(distinct col)` | Remove Duplicates, then count | The number of different values |
| `sum(col)` | `SUM` | The total |
| `avg(col)` | `AVERAGE` | The mean |
| `min(col)`, `max(col)` | `MIN`, `MAX` | The extremes |

Note what is **not** on that list: there is no `median()` in standard SQL. Medians need
`percentile_cont`, which is week 2 day 2, and it matters because for rent the median is almost always
the honest number and the average almost always is not.

### `count(*)` vs `count(col)`, one more time

This is day 2's NULL lesson showing up in a new place, and it is worth 60 seconds.

```sql
select
    count(*)            as rows_in_table,    -- 400
    count(hood)         as rows_with_hood,   -- 117
    count(distinct hood) as different_hoods  -- 11
from rental_listings;
```

Three different questions, three different answers, from one column. `count(*)` never skips anything.
`count(col)` skips NULLs. `count(distinct col)` skips NULLs **and** duplicates.

**Gotcha 1: every aggregate except `count(*)` ignores NULLs, which silently changes your
denominator.** `avg(days_on_market)` divides by the count of homes that have a value, not by 400. In
this sandbox all 400 have one, so the two agree. In production they will not, and your sentence will
say "across all 7,199 homes" while your arithmetic covered 6,800.

**The habit: whenever you publish an average, publish the count of the column you averaged next to
it.** It costs 8 characters and it is the difference between a number people trust and a number
people check.

```sql
select
    round(avg(days_on_market))  as avg_days,
    count(days_on_market)       as n
from rental_listings;
-- 62 days, over 400 homes. Now the reader can see the denominator.
```

### `group by` is the pivot

```sql
select
    property_type,
    count(*)            as homes,
    round(avg(price))   as avg_price,
    min(price)          as cheapest,
    max(price)          as dearest
from rental_listings
group by property_type
order by homes desc;
```

| property_type | homes | avg_price | cheapest | dearest |
| --- | --- | --- | --- | --- |
| House | 289 | 4032 | 1700 | 7375 |
| Townhome | 96 | 4241 | 2450 | 6475 |
| Villa | 15 | 4430 | 1675 | 5850 |

Map it straight onto the pivot dialog you already know:

| PivotTable box | SQL clause |
| --- | --- |
| Rows | `group by` |
| Values | the aggregate functions in `select` |
| Filters | `where` |
| Value Filters | `having` |
| Sort | `order by` |

`group by property_type` means: sort the 400 rows into buckets by their `property_type`, then
calculate every aggregate once per bucket. 3 distinct values in, 3 rows out.

### The rule that causes the error everyone gets on day 3

**Every column in your `select` must either be in the `group by`, or be wrapped in an aggregate.
There is no third option.**

Break it and you get:

```sql
select property_type, city, count(*)
from rental_listings
group by property_type;
```

```
ERROR: column "rental_listings.city" must appear in the GROUP BY clause
       or be used in an aggregate function
```

The error is telling you something precise, not being pedantic. You asked for 3 rows (one per
property type) and each of those rows covers up to 289 homes in up to 18 different cities. Which
city should it print? There is no answer, so it refuses rather than picking one.

Your 3 options, and they are 3 genuinely different questions:

```sql
-- "Break it down by both"            18 x 3 combinations, fewer in practice
group by property_type, city

-- "Pick one city per group"          max() returns the alphabetically last
select property_type, max(city) as a_city, count(*) ...

-- "List them all in one cell"        string_agg joins them with a separator
select property_type, string_agg(distinct city, ', ') as cities, count(*) ...
```

MySQL used to let this slide and quietly pick a random city for you. That behaviour produced years of
wrong reports. Postgres refusing is a feature.

### `group by` on several columns

```sql
select
    bedrooms,
    property_type,
    count(*)          as homes,
    round(avg(price)) as avg_price
from rental_listings
group by bedrooms, property_type
order by bedrooms, property_type;
```

One output row per **combination** that actually exists in the data. If no 6 bedroom villa exists, no
row appears. A pivot table shows you a blank cell; SQL shows you nothing at all. That difference
matters when you are counting: **a missing row is not a zero.** If you need the zeros, you need a
`left join` from a list of all possible values, which is tomorrow.

### `having`, which is `where` for groups

```sql
select
    hood,
    count(*) as homes
from rental_listings
where hood is not null       -- filters ROWS, before grouping
group by hood
having count(*) >= 11        -- filters GROUPS, after grouping
order by homes desc;
```

| hood | homes |
| --- | --- |
| key-biscayne | 15 |
| mimo | 13 |
| kendall | 13 |
| little-havana | 13 |
| coral-gables | 11 |

**`where` and `having` are not interchangeable and the difference is which stage they run at.**
Remember day 1's execution order:

```
from  ->  where  ->  group by  ->  having  ->  select  ->  order by  ->  limit
```

- `where` runs **before** grouping, so it sees individual rows and cannot see a `count()`.
- `having` runs **after** grouping, so it sees the groups and their aggregates.

Which is why this errors:

```sql
select hood, count(*) from rental_listings where count(*) >= 11 group by hood;
```

```
ERROR: aggregate functions are not allowed in WHERE
```

**Gotcha 2: when both would work, use `where`.** `where status = 'Active'` before grouping means the
database aggregates 364 rows. The same condition in `having` means it aggregates all 400 and then
throws groups away. Same answer, more work. On 400 rows nobody notices. On 40 million it is the
difference between 2 seconds and 2 minutes.

**Gotcha 3: `having` without `group by` treats the whole table as one group.** It is legal and
confusing. If you meant to filter rows, you wanted `where`.

### `filter`, which is `COUNTIF` done properly

This is the one that will change how you work. You know `COUNTIFS`, and you know the pain of needing
4 of them side by side with slightly different criteria.

```sql
select
    count(*)                                         as all_homes,
    count(*) filter (where property_type = 'House')  as houses,
    count(*) filter (where bedrooms >= 3)            as beds_3_plus,
    count(*) filter (where status = 'Active'
                       and bedrooms >= 3)            as active_3_plus
from rental_listings;
```

| all_homes | houses | beds_3_plus | active_3_plus |
| --- | --- | --- | --- |
| 400 | 289 | 313 | 291 |

Four different conditions, one pass over the table, one row of output. Every aggregate takes a
`filter`, not just `count`:

```sql
select
    hood,
    count(*)                                        as homes,
    round(avg(price))                               as avg_all,
    round(avg(price) filter (where bedrooms >= 4))  as avg_big_homes,
    count(*) filter (where days_on_market > 45)     as stale
from rental_listings
where hood is not null
group by hood
order by stale desc;
```

That is a cross-tab, in 8 lines, with no dragging. `filter` is standard SQL and works in Postgres.
The older trick you will see in other people's code is
`sum(case when property_type = 'House' then 1 else 0 end)`, which does the same thing more noisily.
Read it, do not write it.

### `coalesce` plus `group by`, which is how you stop losing 283 homes

```sql
select
    coalesce(hood, 'untagged')  as hood_label,
    count(*)                    as homes,
    round(avg(price))           as avg_price
from rental_listings
group by coalesce(hood, 'untagged')
order by homes desc
limit 4;
```

| hood_label | homes | avg_price |
| --- | --- | --- |
| untagged | 283 | 3875 |
| key-biscayne | 15 | 5553 |
| mimo | 13 | 3956 |
| kendall | 13 | 3531 |

Compare that to grouping without `coalesce`, where the 283 untagged homes form their own group
labelled with a blank, which readers skip straight past, or get filtered out entirely and never
mentioned.

**The habit: group with `coalesce`, so the unknowns show up as a named category you have to talk
about.** This one practice will save you from more wrong conclusions than any other on this page,
because "untagged, 283 homes, 71% of the database" is impossible to overlook and a blank row is
trivially easy to overlook.

**Gotcha 4: you have to repeat the expression in `group by`.** `group by hood_label` using your alias
happens to work in Postgres, but not in every database, and not in older versions. Repeating the
`coalesce(...)` is the portable habit. (Grouping by position, `group by 1`, also works and is fine for
throwaway queries.)

### `distinct` versus `group by`

```sql
select distinct property_type from rental_listings;
select property_type from rental_listings group by property_type;
```

Identical results. `distinct` reads better when you want a list of values and nothing else. `group
by` is what you want the moment you need a count alongside, which is nearly always, so prefer `group
by` and you will not need to rewrite.

> **Update your artifacts.** Add to "How a query runs": where `group by` and `having` sit, and why
> `where count(*) > 5` is impossible. Add to the "NULL" page: the `count(*)` vs `count(col)` row
> counts from this sandbox, and the denominator problem with `avg`.

---

## 1:00 to 1:45, Walk through

Predict every number before you Run.

```sql
-- 1. The 3 counts, from one column
select
    count(*)             as rows_in_table,
    count(hood)          as rows_with_hood,
    count(distinct hood) as different_hoods
from rental_listings;
-- 400, 117, 11

-- 2. Your first pivot
select property_type, count(*) as homes, round(avg(price)) as avg_price
from rental_listings
group by property_type
order by homes desc;
-- House 289, Townhome 96, Villa 15

-- 3. Break the rule on purpose, and read the error
select property_type, city, count(*) from rental_listings group by property_type;
-- ERROR: column "rental_listings.city" must appear in the GROUP BY clause...
-- Read it slowly. It is the clearest error message in SQL.

-- 4. The shape of our supply
select bedrooms, count(*) as homes, round(avg(price)) as avg_price
from rental_listings
group by bedrooms
order by bedrooms;
-- 1:25  2:62  3:150  4:107  5:40  6:16
-- 313 of 400 homes have 3+ bedrooms, which is 78%. Production says 74%.
-- Noticing that your sandbox and production agree to within a few points is
-- a sanity check worth running on real data too.

-- 5. where vs having, both legal, one better
select hood, count(*) as homes
from rental_listings
where status = 'Active'          -- cheap: filters rows before grouping
group by hood
having count(*) >= 10            -- the only thing having can do
order by homes desc;

-- 6. filter, as a cross-tab
select
    count(*)                                         as all_homes,
    count(*) filter (where property_type = 'House')  as houses,
    count(*) filter (where bedrooms >= 3)            as beds_3_plus,
    count(*) filter (where status = 'Active' and bedrooms >= 3) as active_3_plus
from rental_listings;
-- 400, 289, 313, 291

-- 7. Make the untagged homes visible
select coalesce(hood, 'untagged') as hood_label, count(*) as homes
from rental_listings
group by coalesce(hood, 'untagged')
order by homes desc;
-- untagged, 283, at the top. That is the row the owner needs to know about.

-- 8. The real Cove task: outreach list by listing office
select
    listing_office,
    count(*)                                     as homes,
    count(*) filter (where days_on_market > 45)  as stale_homes,
    round(100.0 * count(*) filter (where days_on_market > 45) / count(*)) as pct_stale,
    round(avg(price))                            as avg_price
from rental_listings
where status = 'Active'
group by listing_office
having count(*) >= 20
order by pct_stale desc, stale_homes desc;
```

That final query is the deliverable from the strategy book, and it is 10 lines. Look at what it does:
filters to live listings, buckets by office, counts all homes and stale homes per office in one pass,
turns that into a percentage, drops offices too small to judge, and ranks by the thing that matters.

**One detail in there worth stopping on.** Why `100.0 *` and not `100 *`? Because `count(*)` returns
an integer, and integer divided by integer truncates. `100 * 7 / 20` is `35`, which is right by luck.
`7 / 20 * 100` is `0`, because `7 / 20` truncates to 0 first. Writing `100.0 *` forces decimal
arithmetic from the start and the bug cannot happen. This is day 1's integer division gotcha, back
again, in the place it does the most damage: percentages.

---

## 1:45 to 2:40, Your turn

`week-01-sql-foundations/exercises/day-03.sql`.

1. For each `property_type`, return the count, the average price rounded, the cheapest and the
   dearest. **House 289 / 4,032 / 1,700 / 7,375.**
2. For each bedroom count, return homes and average price, ordered by bedrooms. **3 beds: 150 homes,
   avg 3,852.**
3. In one row, return the total number of listings, how many have a `hood`, and how many distinct
   `hood` values exist. **400, 117, 11.**
4. Using `filter`, return in one row: all homes, Active homes, Active homes with 3+ bedrooms, and
   Active homes over 45 days on market. **400, 364, 291, 181.**
5. For every city with at least 20 listings, return the city, the count, and the average price,
   dearest first. **7 rows, Hollywood first at 4,033.**
6. Group by `hood` using `coalesce` so untagged homes appear as their own labelled row, with count
   and average price, largest first. **untagged 283 / 3,875.**
7. What is the total monthly rent across all Active listings? **1,505,225.** Then, in a comment, say
   why this number is almost meaningless and what you would report instead.
8. Build the outreach list: for each listing office with 20 or more Active homes, the office, home
   count, count over 45 days, percent stale as a whole number, and average price, most stale first.
   Watch the integer division.
9. **The trap.** Write a query that returns, for each `property_type`, the average `days_on_market`
   and the count of homes that average is actually based on. Then explain in a comment what you would
   have to check before publishing it in production.

---

## 2:40 to 2:55, Check yourself

`solutions/day-03.sql`.

### Common mistakes

| What you did | What you saw | Why |
| --- | --- | --- |
| Put a plain column in `select` but not `group by` | `ERROR: column ... must appear in the GROUP BY clause` | Each group covers many rows. There is no single value to print |
| `where count(*) >= 10` | `ERROR: aggregate functions are not allowed in WHERE` | `where` runs before grouping. Use `having` |
| Filtered rows in `having` instead of `where` | Right answer, more work | Filter rows early, filter groups late |
| `100 * stale / total` | 0, or a number that is right by accident | Integer division truncates. Write `100.0 *` |
| `avg(price)` to describe "typical rent" | A number pulled upward | Rents are right-skewed. The median is the honest statistic. Week 2 day 2 |
| Grouped by `hood` with no `coalesce` | 11 rows, 283 homes missing | The untagged homes formed a blank group you skipped, or were filtered out |
| Reported an average with no count | A number nobody can check | Aggregates skip NULLs. Publish the denominator |
| Expected a zero row for a combination with no data | The row simply is not there | A missing group is not a zero. You need a `left join`, which is tomorrow |

### Gotcha review

1. Why must every non-aggregated `select` column appear in the `group by`?
2. What is the difference between `where` and `having`, in terms of when they run?
3. Which do you use when both would work, and why?
4. In this table, what are `count(*)`, `count(hood)` and `count(distinct hood)`, and why are they
   different?
5. Why is `100 * a / b` a bug and `100.0 * a / b` not?
6. Why does grouping with `coalesce` change what a reader concludes?
7. A `group by bedrooms, property_type` has no row for 6 bedroom villas. Does that mean there are
   zero, or that you cannot tell?

---

## 2:55 to 3:00, Done when

- [ ] All 9 exercises written by me, answers matching the stated numbers
- [ ] I can write a grouped query with `filter` and `having` from memory
- [ ] I can state the `where` vs `having` rule in one sentence
- [ ] I always write `100.0 *` for a percentage, without thinking about it
- [ ] Both artifacts updated with today's facts
- [ ] `Confidence` and `Actual` set on the card
- [ ] 3 lines in `my-answers/log.md`

**Move the card to Review, then Done.**

### Tomorrow

Joins. Your `VLOOKUP`, except it can multiply your rows, and tomorrow is where the 283 untagged homes
finally get a row of their own.

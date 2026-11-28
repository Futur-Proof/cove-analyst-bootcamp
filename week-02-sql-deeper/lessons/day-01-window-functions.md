# Week 2, Day 1: Window functions

**3 hours.** The feature that makes SQL better than a spreadsheet rather than merely different.

Last week every aggregate collapsed your rows. Today you get the aggregate **and** keep the rows,
which unlocks ranking, running totals, row-to-row comparison, and "compare this home to its own
neighborhood" without a single subquery.

---

## 0:00 to 0:10, Why this matters at Cove

Three real asks, all impossible with what you learned last week:

1. **"Show me the 3 cheapest rooms in each neighborhood."** Not the 3 cheapest overall, 3 per
   neighborhood. `limit 3` gives you 3 rows total. `group by` collapses the homes you wanted to list.
2. **"Is this home expensive for its size?"** You did this on Friday with a correlated subquery and
   it took 8 lines. Today it is 1 line and it runs once instead of once per row.
3. **"How many listings came on each week, and what is the running total?"** A running total is the
   one thing a pivot table genuinely cannot do.

The first one is the `/homes` page's "best value in this neighborhood" badge. The second is the
lifestyle match re-ranking. The third is the week-over-week supply chart the owner will ask for in
your second week. All 3 are window functions.

---

## 0:10 to 1:00, Concepts

### A window function computes across rows without collapsing them

Compare these 2 queries on the same data:

```sql
-- group by: 6 rows out, one per bedroom count. The individual homes are gone.
select beds, count(*) as homes, round(avg(price)) as avg_price
from homes_for_rent
group by beds
order by beds;

-- window: 364 rows out, every home, each carrying its group's average
select
    id,
    beds,
    price,
    round(avg(price) over (partition by beds)) as avg_for_this_size
from homes_for_rent
order by beds, price desc;
```

| | `group by` | window function |
| --- | --- | --- |
| Rows out | One per group | Same as rows in |
| Can you see individual homes | No | Yes |
| Can you compare a row to its group | No | Yes, that is the point |
| Written as | `group by beds` | `over (partition by beds)` |

**`over (...)` is the whole syntax.** It says "compute this across a window of rows, defined by what
is in the brackets, and attach the result to every row".

So the Friday correlated subquery:

```sql
and l.price > (select avg(x.price) from rental_listings x
               where x.status = 'Active' and x.bedrooms = l.bedrooms)
```

becomes:

```sql
price > avg(price) over (partition by beds)
```

Except, and this is gotcha 1, you cannot filter on a window function directly. More on that shortly.

### `partition by` is `group by` for windows

```sql
select
    id,
    hood,
    price,
    round(avg(price) over ())                        as avg_all_homes,
    round(avg(price) over (partition by hood))       as avg_in_hood,
    round(avg(price) over (partition by beds))       as avg_for_size
from homes_for_rent
where hood is not null
order by hood, price desc;
```

Three windows on the same row, each a different comparison:

- `over ()` with empty brackets means **every row in the result**. One number, repeated on all 364
  rows. This is how you attach a grand total to every row, which in Excel is an absolute reference to
  one cell.
- `over (partition by hood)` splits the rows into neighborhoods and computes the average within each.
- `over (partition by beds)` splits them a different way, at the same time.

That last point is worth stopping on. **A single query can hold several different groupings at once.**
A `group by` query can only have one. This is the moment SQL stops being a worse spreadsheet.

### The ranking functions, and the difference between them

```sql
select
    id,
    hood,
    price,
    row_number() over (partition by hood order by price desc) as rn,
    rank()       over (partition by hood order by price desc) as rnk,
    dense_rank() over (partition by hood order by price desc) as dense
from homes_for_rent
where hood = 'kendall'
order by rn;
```

| id | hood | price | rn | rnk | dense |
| --- | --- | --- | --- | --- | --- |
| RC-00355 | kendall | 5550 | 1 | 1 | 1 |
| RC-00099 | kendall | 5475 | 2 | 2 | 2 |
| RC-00067 | kendall | 4825 | 3 | 3 | 3 |
| RC-00352 | kendall | 4525 | 4 | 4 | 4 |

No ties here, so all 3 agree. They differ the moment there is a tie, and that difference matters:

| Function | On a tie | Next value after a 2-way tie at rank 1 |
| --- | --- | --- |
| `row_number()` | Breaks it arbitrarily. 1, 2, 3, 4 | 3 |
| `rank()` | Both get 1, then skips | 3 |
| `dense_rank()` | Both get 1, no skip | 2 |

**Which to use:**

- `row_number()` when you need exactly one row per group, for instance "the single cheapest room in
  each neighborhood". **Always give it a tiebreaker** in the `order by`, or which row wins is
  arbitrary and can change between runs. `order by price desc, id` is the habit.
- `rank()` when ties genuinely should share a position, as in a leaderboard.
- `dense_rank()` when you want consecutive numbering of distinct values.

**Gotcha 2: `row_number()` with no tiebreaker is non-deterministic.** The query runs, the answer looks
right, and tomorrow a different row is "the cheapest". This is the same lesson as day 1's unstable
paging, in a new place.

### Top N per group, which is the pattern you will use most

This is the "3 cheapest rooms per neighborhood" ask, and it needs 2 steps because of gotcha 1.

```sql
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
select hood, id, beds, price, per_room, rn
from ranked
where rn <= 3
order by hood, rn;
```

**33 rows:** 3 for each of the 11 neighborhoods with listings. Morningside has none, so it
contributes nothing, which is correct here because you are listing homes, not describing
neighborhoods.

**Gotcha 1, properly: you cannot put a window function in `where` or `having`.**

```sql
select id, hood, row_number() over (partition by hood order by price) as rn
from homes_for_rent
where rn <= 3;
```

```
ERROR: column "rn" does not exist
```

And repeating the expression does not help either:

```sql
where row_number() over (partition by hood order by price) <= 3
```

```
ERROR: window functions are not allowed in WHERE
```

Why: windows are computed **after** `where`, `group by` and `having`, because they operate on the
rows that survived filtering. By the time a window function runs, `where` is long finished.

The updated execution order, which you should add to your artifact today:

```
from -> where -> group by -> having -> WINDOW FUNCTIONS -> select -> order by -> limit
```

**So filtering on a window function always needs 2 stages: a CTE to compute it, then a `where` on the
outer query.** That is the single most common reason to reach for a CTE, and it is why Friday came
before today.

### `lag` and `lead`: comparing a row to its neighbours

```sql
select
    listed_date,
    id,
    price,
    lag(price)  over (order by listed_date, id) as previous_price,
    lead(price) over (order by listed_date, id) as next_price,
    price - lag(price) over (order by listed_date, id) as change_from_previous
from homes_for_rent
order by listed_date, id
limit 10;
```

`lag(col)` gives you the value from the previous row in the window. `lead(col)` gives you the next
one. In Excel this is `=C3-C2` filled down, and it is the single most common thing people do in a
spreadsheet that has no `group by` equivalent at all.

Three details:

- **The first row's `lag` is NULL.** There is no previous row. So `price - lag(price)` is NULL for the
  first row, and day 2's lesson applies: that row silently leaves any `avg()` of the change.
- **Provide a default if you want one:** `lag(price, 1, 0)` means "go back 1 row, and use 0 if there
  is no such row". Think hard before defaulting to 0, because a fabricated 0 in a change column looks
  like a real drop.
- **`order by` inside `over` is mandatory for `lag` and `lead`.** "The previous row" is meaningless
  without an order. Postgres will error if you leave it out.

With `partition by`, `lag` resets at each group boundary, which is usually what you want:

```sql
lag(price) over (partition by hood order by listed_date, id)
```

Now the first home in each neighborhood has a NULL previous price, instead of inheriting the last
home from the previous neighborhood. Getting this wrong produces a change column that is correct
everywhere except at 11 boundaries, which is the hardest kind of bug to spot.

### Running totals, and the frame clause

```sql
select
    listed_date,
    count(*)                                            as listed_that_day,
    sum(count(*)) over (order by listed_date)           as running_total
from homes_for_rent
group by listed_date
order by listed_date;
```

Note what that does: it is a `group by` **and** a window, in one query. The `group by` collapses to
one row per day, then the window runs a cumulative sum across those rows. Windows run after
grouping, which is exactly why this works.

The reason `sum(x) over (order by ...)` is cumulative rather than a total is the **frame**. When you
write an `order by` inside `over` and nothing else, Postgres uses a default frame of:

```
range between unbounded preceding and current row
```

Which means "from the first row up to this one". Hence a running total.

You can set the frame yourself, and tomorrow's moving average needs it:

| Frame | Means |
| --- | --- |
| `rows between unbounded preceding and current row` | Everything up to here. Running total |
| `rows between 6 preceding and current row` | This row and the 6 before. A 7 period moving average |
| `rows between 3 preceding and 3 following` | A centred 7 period window |
| `rows between unbounded preceding and unbounded following` | Every row in the partition. Same as no `order by` |

**Gotcha 3: `rows` and `range` are not the same, and the difference bites on tied values.** `rows`
counts physical rows. `range` includes every row with the same value in the `order by` column. With
10 homes listed on the same date, `rows between 1 preceding` takes 1 row, while `range between 1
preceding` takes all 10 of that date plus all of the day before. Use `rows` unless you specifically
want value-based grouping, and when you use `range` know why.

**Gotcha 4: `sum(x) over (partition by y)` with no `order by` is a group total, not a running total.**
No `order by` means the frame is the whole partition. People write this expecting a running total and
get the same number on every row. If you want cumulative, you must supply `order by`.

### A window with no `order by` and no `partition by`

```sql
select
    id,
    price,
    round(100.0 * price / sum(price) over (), 2)  as pct_of_total_rent
from homes_for_rent
order by pct_of_total_rent desc
limit 5;
```

`sum(price) over ()` is the grand total, on every row, which lets you compute a share. That is a
spreadsheet's `=C2/$C$400`, and it is the cleanest demonstration of what a window is for.

### Naming a window, when you reuse it

When 3 columns share the same window, declare it once:

```sql
select
    id,
    hood,
    price,
    row_number() over w  as rn,
    rank()       over w  as rnk,
    lag(price)   over w  as previous_price
from homes_for_rent
where hood is not null
window w as (partition by hood order by price desc, id)
order by hood, rn;
```

The `window` clause sits between `having` and `order by`. It is purely about not repeating yourself,
and it means a change to the window is a change in 1 place rather than 3.

> **Update your artifacts.** Two things today. First, "How a query runs" needs a new stage: window
> functions, after `having` and before `select`. Draw it, because that position is the explanation for
> both of today's errors. Second, add a "window versus group by" panel: same data, both queries, both
> outputs side by side, and one line on what each can answer that the other cannot.

---

## 1:00 to 1:45, Walk through

Predict before you Run.

```sql
-- 1. The same question, two ways. Note the row counts.
select beds, count(*) as homes, round(avg(price)) as avg_price
from homes_for_rent group by beds order by beds;
-- 6 rows: 1:21  2:52  3:140  4:98  5:37  6:16

select id, beds, price, round(avg(price) over (partition by beds)) as avg_for_size
from homes_for_rent order by beds, price desc limit 10;
-- 364 rows. Every home, each carrying its size group's average.

-- 2. Three windows at once
select
    id, hood, beds, price,
    round(avg(price) over ())                  as avg_all,
    round(avg(price) over (partition by hood)) as avg_hood,
    round(avg(price) over (partition by beds)) as avg_size
from homes_for_rent
where hood is not null
order by price desc
limit 5;

-- 3. The most overpriced homes FOR THEIR SIZE
select
    id, beds, price,
    round(avg(price) over (partition by beds))             as avg_for_size,
    price - round(avg(price) over (partition by beds))     as over_under
from homes_for_rent
order by over_under desc
limit 3;
-- RC-00340 at 5550 against a 3 bed average of 3861, so 1689 over.
-- That is the "is this expensive" question, answered honestly.

-- 4. The 3 ranking functions, side by side
select
    id, hood, price,
    row_number() over (partition by hood order by price desc) as rn,
    rank()       over (partition by hood order by price desc) as rnk,
    dense_rank() over (partition by hood order by price desc) as dense
from homes_for_rent
where hood = 'kendall'
order by rn;

-- 5. Break gotcha 1 on purpose. Read both errors.
select id, hood, row_number() over (partition by hood order by price) as rn
from homes_for_rent
where rn <= 3;
-- ERROR: column "rn" does not exist

select id, hood
from homes_for_rent
where row_number() over (partition by hood order by price) <= 3;
-- ERROR: window functions are not allowed in WHERE

-- 6. Top N per group, done properly
with ranked as (
    select
        id, hood, beds, price, per_room,
        row_number() over (partition by hood order by per_room asc, id) as rn
    from homes_for_rent
    where hood is not null
)
select hood, id, beds, price, per_room, rn
from ranked
where rn <= 3
order by hood, rn;
-- 33 rows. 3 per neighborhood, 11 neighborhoods with listings.

-- 7. lag: row to row change
select
    listed_date, id, price,
    lag(price) over (order by listed_date, id)         as prev_price,
    price - lag(price) over (order by listed_date, id) as change
from homes_for_rent
order by listed_date, id
limit 8;
-- Row 1 has a NULL prev_price and a NULL change. There is no previous row.

-- 8. Running total of listings over time
select
    listed_date,
    count(*)                                  as listed_that_day,
    sum(count(*)) over (order by listed_date) as running_total
from homes_for_rent
group by listed_date
order by listed_date
limit 10;
-- A group by AND a window, in one query. The last row's running_total is 364.

-- 9. Gotcha 4, demonstrated
select
    hood, id, price,
    sum(price) over (partition by hood)                      as hood_total,
    sum(price) over (partition by hood order by price, id)   as hood_running
from homes_for_rent
where hood = 'aventura'
order by price, id;
-- hood_total is identical on all 5 rows. hood_running climbs to meet it.
-- The ONLY difference is the order by inside over().

-- 10. Share of total
select
    id, hood, price,
    round(100.0 * price / sum(price) over (), 3) as pct_of_all_rent
from homes_for_rent
order by pct_of_all_rent desc
limit 5;
```

---

## 1:45 to 2:40, Your turn

`week-02-sql-deeper/exercises/day-01.sql`.

1. Return every Active home with its price and the average price for its bedroom count, plus a column
   showing the difference. Most over-priced-for-its-size first. **Top row is `RC-00340`, 1,689 over.**
2. Rank homes within each neighborhood by price per room, cheapest first, using `row_number()` with a
   proper tiebreaker. Return only the single cheapest room in each neighborhood. **11 rows.**
3. Return the 3 cheapest rooms in each neighborhood. **33 rows.**
4. Using `rank()`, find every home that is the most expensive in its neighborhood. Then explain in a
   comment what would happen differently if 2 homes tied, and which function you would use if the
   requirement were "exactly one per neighborhood".
5. For homes ordered by `listed_date` then `id`, add the previous home's price and the change. Count
   how many homes were listed at a higher price than the home before them. **Expected: 191.**
6. Produce a daily listing count and a running total, ordered by date. The final running total must be
   364.
7. For each neighborhood, return each home with its share of that neighborhood's total rent as a
   percentage. The percentages within any one neighborhood must sum to 100.
8. **The trap.** Write a query that attempts to return only homes ranked in the top 3 of their
   neighborhood **without** using a CTE or subquery. Record the exact error. Then fix it, and in a
   comment explain why the error happens in terms of the execution order.
9. Rewrite Friday's exercise 3 (homes above the average for their own bedroom count) using a window
   function instead of a correlated subquery. **Same answer: 149.** In a comment, say which version
   you would ship and why.

---

## 2:40 to 2:55, Check yourself

`solutions/day-01.sql`.

### Common mistakes

| What you did | What you saw | Why |
| --- | --- | --- |
| Filtered on a window alias | `ERROR: column "rn" does not exist` | Windows run after `where`. Use a CTE |
| Put the window expression in `where` | `ERROR: window functions are not allowed in WHERE` | Same reason, stated more clearly |
| `row_number()` with no tiebreaker | A different "winner" on a later run | Arbitrary tie-breaking. Add `, id` to the `order by` |
| `sum(x) over (partition by y)` expecting cumulative | The same total on every row | No `order by` means the frame is the whole partition |
| `lag` with no `order by` inside `over` | An error | "Previous row" needs an order |
| `lag` with no `partition by` across groups | A wrong change at every group boundary | The last row of one group became the previous row of the next |
| Averaged a `lag` change column | A denominator one short | The first row's change is NULL and aggregates skip NULLs |
| Used `range` instead of `rows` | A window much wider than intended | `range` includes all rows tied on the order key |
| `group by` when the ask was "list the top 3" | Lost the individual homes | `group by` collapses. A window does not |

### Gotcha review

1. Where do window functions sit in the execution order, and what 2 errors does that explain?
2. What is the difference between `row_number()`, `rank()` and `dense_rank()` on a tie?
3. Why does `row_number()` need a tiebreaker in its `order by`?
4. What makes `sum(x) over (order by d)` cumulative rather than a total?
5. Why does `lag` usually need a `partition by`, and what breaks without it?
6. What does `over ()` with empty brackets mean, and what is the Excel equivalent?
7. When is `group by` still the right answer rather than a window?

---

## 2:55 to 3:00, Done when

- [ ] All 9 exercises written by me, answers matching the stated numbers
- [ ] I can write top-N-per-group from memory, including the CTE and the tiebreaker
- [ ] I can explain why a window function cannot go in `where`
- [ ] "How a query runs" updated with the window stage, and the window-vs-group-by panel added
- [ ] `Confidence` and `Actual` set on the card
- [ ] 3 lines in `my-answers/log.md`

**Move the card to Review, then Done.**

### Tomorrow

Medians and percentiles. Every number Cove publishes is a median, and today's `avg()` is about to
look naive.

# Week 1, Day 5: Subqueries, CTEs and temp tables

**3 hours.** Three ways to build an answer in stages. This is what your helper columns and extra tabs
were always for, and by the end of today you will know which of the 3 to reach for and why.

---

## 0:00 to 0:10, Why this matters at Cove

Every real analytical question has stages. Take the one from the strategy book:

> Produce live home counts and median price per room for each of the 11 neighborhoods, ready to power
> the neighborhood cards.

Say that out loud as steps:

1. Keep only the Active listings.
2. Work out price per room for each one.
3. Group them by neighborhood.
4. Attach the editorial name and walk score.
5. Drop any neighborhood with too few homes to quote a figure for.

In Excel that is a filtered tab, a helper column, a pivot, a `VLOOKUP` and a value filter. 5 artefacts,
4 copy-paste steps, and a workbook that nobody else can audit.

In SQL it is one statement with 5 named stages, and the whole thing fits on a screen. Today you learn
the syntax that makes that possible, and the 3 ways it can be written, and why one of them is right
almost always.

---

## GitHub block: issues are the board

**12 minutes.** You have been moving cards all week. Today you learn what they actually are.

### An issue is a unit of work with a conversation attached

An **issue** has a number, a title, a description, labels, a milestone, and a comment thread. Your 20
Kanban cards are 20 issues. The board is a view **over** them, not a separate thing.

That matters because it means the card and the work are the same object. The issue links to the PR,
the PR links to the commits, the commits contain the diff. In 3 weeks, "why is the Kendall median
different from what you said on the 4th" is answered by opening issue 4.

### Do this now

1. On your fork, go to **Issues**. You should see your 20 lesson issues.
2. Open today's. Notice the **Done when** checklist in the body: those `- [ ]` lines are real
   checkboxes you can tick from this page. Tick the ones you have finished.
3. In the right sidebar, check that it has:
   - a **Label**: `week-1` and `sql`
   - a **Milestone**: `Week 1`
   - a **Project**: `Cove Bootcamp`, with `Week`, `Skill`, `Hours`, `Actual` and `Confidence` set
4. Add a comment. Not a ritual: write the one thing that confused you today and how you resolved it.
   This is the thing you will actually reread.
5. Go to **Issues** and filter: click **Label**, pick `sql`. Then try the search box with
   `is:issue is:closed label:week-1`. That is how you find anything later.

### Labels, milestones and the board, and what each is for

| Thing | Answers | Example |
| --- | --- | --- |
| **Label** | What kind of work is this | `sql`, `python`, `seo`, `blocked` |
| **Milestone** | Which week does it belong to, and is the week done | `Week 1`, showing 4 of 5 closed |
| **Project field** | My own metadata about it | `Confidence: Shaky` |
| **Column** | Where is it right now | `In progress` |

The one that earns its keep is `Confidence`. On Friday, filter the board for `Shaky` and you have next
week's warm-up, generated for free.

### Writing an issue someone else could pick up

You will write your own issues from week 2 onward. The test is whether a stranger could do the work
without asking you a question. Four parts:

1. **Title**: the outcome, not the activity. "Neighborhood cards show live home counts" beats "work on
   neighborhoods".
2. **Context**: why this matters and who asked.
3. **Done when**: a checklist of checkable things. If "done" is a feeling, the issue is not written yet.
4. **Out of scope**: what you are deliberately not doing. This is the part everyone skips and the part
   that prevents an afternoon of surprise work.

### Gotchas

1. **A draft card on the board is not an issue.** No number, no comments, no link to code. Convert it
   the moment you start.
2. **Closing an issue does not merge anything, and merging does not close an issue unless you wrote
   `Closes #n`.** They are linked by that keyword only.
3. **Issue numbers and PR numbers share one sequence.** If your last issue was 20, your first PR is 21.
   This surprises everyone once.
4. **Your fork's issues are yours alone.** The course repo's issues are a different list. If you find
   a real bug in a lesson, open it on the course repo, where it helps the next person.

---

## 0:10 to 1:00, Concepts

### A subquery is a query inside a query

There are 3 places a subquery can go, and they behave differently enough that they are really 3
separate tools with one name.

#### Type 1: a scalar subquery, which returns exactly one value

```sql
select count(*)
from rental_listings
where status = 'Active'
  and price > (select avg(price) from rental_listings where status = 'Active');
```

**172 homes** are priced above the Active average of 4,135.

The bracketed query runs once, produces a single number, and that number is used as if you had typed
it. You can put a scalar subquery almost anywhere a value is allowed: in `where`, in `select`, in
`having`.

**Gotcha 1: if a scalar subquery returns more than one row, the query fails.**

```
ERROR: more than one row returned by a subquery used as an expression
```

That error means your subquery was not as specific as you thought. Run it on its own and look.

A useful trick is a scalar subquery in `select`, which gives every row a comparison to a total:

```sql
select
    id,
    price,
    (select round(avg(price)) from rental_listings where status = 'Active') as market_avg,
    price - (select round(avg(price)) from rental_listings where status = 'Active') as vs_market
from rental_listings
where status = 'Active'
order by vs_market desc
limit 5;
```

That is Excel's "compare each row to a cell holding the average", and it is the shape of question you
will be asked constantly. Week 2 day 1 shows you the better way to do it with a window function.

#### Type 2: a subquery with `in`, which returns a list

```sql
select id, city, price, hood
from rental_listings
where status = 'Active'
  and hood in (
      select slug
      from neighborhoods
      where walk_score >= 70
  )
order by price;
```

The inner query produces a list of slugs. The outer query keeps any listing whose `hood` is in that
list. Readable, and fine.

**Gotcha 2: `not in` with a subquery is a trap, and day 2 told you why.** If the inner query returns
even one NULL, `not in` returns **zero rows, always**. Not an error. Zero rows, which reads exactly
like "there are none".

```sql
-- DANGEROUS. If any slug in the result is NULL, this returns 0 rows.
where hood not in (select hood from rental_listings where price > 7000)
```

Two safe options: add `where <col> is not null` inside the subquery, or use `not exists`, which is
next and is the better habit.

#### Type 3: `exists` and `not exists`, which ask a yes or no question

```sql
-- Listings in a walkable neighborhood
select count(*)
from rental_listings l
where exists (
    select 1
    from neighborhoods n
    where n.slug = l.hood
      and n.walk_score >= 70
);
-- 70
```

```sql
-- Listings with no neighborhood at all. The safe "not in".
select count(*)
from rental_listings l
where not exists (
    select 1
    from neighborhoods n
    where n.slug = l.hood
);
-- 283
```

Read `exists (...)` as "is there at least one row where this is true". The `select 1` is convention:
you are not using the value, only asking whether a row exists, so there is no point selecting a real
column.

The inner query references `l.hood` from the outer query, which makes this a **correlated subquery**:
it runs conceptually once per outer row. Postgres is good at optimising these, so do not fear them,
but know that is what the shape means.

**Why `not exists` beats `not in`:** it handles NULL correctly with no special care, and it says what
you mean. Use it as your default for "rows that have no match".

#### Type 4: a subquery in `from`, which acts like a table

```sql
select count(*)
from (
    select hood
    from rental_listings
    where status = 'Active'
    group by hood
    having count(*) >= 10
) big_hoods;
-- 9
```

This is called a **derived table** or an inline view. It works, and it is where things start getting
hard to read, because 3 of these nested inside each other have to be read inside out. Which is why
CTEs exist.

**Gotcha 3: a subquery in `from` must have an alias.** Leave off `big_hoods` and you get
`ERROR: subquery in FROM must have an alias`. There is no reason for this rule beyond the standard
requiring it, and everyone hits it once.

### CTEs: the thing you will actually use

A **CTE** (Common Table Expression) is a named subquery declared up front with `with`. It is the
single most important piece of SQL syntax in this course after `select` itself.

```sql
with active as (
    select *
    from rental_listings
    where status = 'Active'
),
priced as (
    select
        id,
        hood,
        price,
        bedrooms,
        round(price::numeric / nullif(bedrooms, 0), 0) as per_room
    from active
)
select
    coalesce(hood, 'untagged')  as hood_label,
    count(*)                    as homes,
    min(per_room)               as cheapest_room
from priced
group by coalesce(hood, 'untagged')
order by homes desc
limit 3;
```

| hood_label | homes | cheapest_room |
| --- | --- | --- |
| untagged | 257 | 963 |
| key-biscayne | 14 | 1270 |
| little-havana | 12 | 944 |

**Map it onto your spreadsheet:** `active` is the filtered tab. `priced` is the tab with the helper
column. The final `select` is the pivot. Each stage has a name, each stage reads the one above it, and
the whole thing is one statement with no files and no copy-paste.

The 4 things CTEs buy you:

1. **Top-to-bottom reading order.** Nested subqueries read inside out, and nobody does that reliably.
2. **A name per stage**, which documents your reasoning for free.
3. **You can filter on a derived column.** Day 2's `where per_room < 1000` error is solved: compute it
   in one CTE, filter it in the next.
4. **Reuse.** Reference a CTE twice in the same statement. A subquery you would have to write twice.

```sql
-- Filtering on a derived column: the day 2 problem, solved properly
with calc as (
    select
        id,
        hood,
        price,
        round(price::numeric / nullif(bedrooms, 0), 0) as per_room
    from rental_listings
    where status = 'Active'
)
select *
from calc
where per_room < 1200
order by per_room;
```

**Gotcha 4: a CTE is not free, and not a temp table.** Historically Postgres always materialised a
CTE, meaning it computed the whole thing even when only 3 rows were needed. Since Postgres 12 it
usually inlines them instead, which is faster. You can force either behaviour:

```sql
with active as materialized     (select ... )   -- compute it once, up front
with active as not materialized (select ... )   -- inline it into the main query
```

You will almost never need those keywords. Know they exist for the day a CTE is unexpectedly slow,
which week 2 day 4 revisits with `EXPLAIN`.

**Gotcha 5: a CTE is gone the moment the statement ends.** It exists for one statement only. You
cannot declare it, run a `select`, then run another `select` against it. If you need that, you need a
temp table.

### Temp tables: a real table that disappears

```sql
create temp table active_homes as
select
    id,
    hood,
    city,
    price,
    bedrooms,
    round(price::numeric / nullif(bedrooms, 0), 0) as per_room,
    days_on_market
from rental_listings
where status = 'Active';

-- Now query it as many times as you like
select count(*) from active_homes;                                      -- 364
select coalesce(hood, 'untagged'), count(*) from active_homes group by 1;
select * from active_homes where per_room < 1000 order by per_room;
```

A **temp table** is a real table that exists only for your database session. It gets dropped
automatically when you disconnect, and nobody else can see it, so you cannot collide with a colleague.

| | CTE | Temp table |
| --- | --- | --- |
| Lives for | One statement | Your whole session |
| Query it again | No | Yes, as often as you like |
| Can be indexed | No | Yes |
| Shows up in `\dt` | No | Yes |
| Needs cleanup | No | Dropped on disconnect |
| Best for | Building one answer in readable stages | An expensive intermediate result you will query many times |

**When to use a temp table, honestly: rarely.** Three real cases:

1. **An expensive stage you query 5 different ways.** Compute once, slice repeatedly. This is the main
   one, and it is how you work when you are exploring.
2. **A result you want to index** before joining it to something big.
3. **Breaking a monster query into steps you can check individually.** Debugging a 6 stage CTE by
   turning each stage into a temp table and counting rows at each step is a legitimate and very
   effective technique.

**Gotcha 6, and this one will definitely get you: the Supabase SQL editor starts a new session on
every Run.** Your temp table is created and then thrown away before your next Run. So:

> **In Supabase, a temp table exercise must be one single Run.** Put the `create temp table` and every
> `select` against it in the same editor tab, and press Run once. You will get several result sets
> back, and the editor shows you the last one, so put your most important `select` at the bottom.

This is not a Supabase bug, it is how connection pooling works, and it is exactly the kind of thing
that makes a working day disappear if nobody tells you. Now somebody has.

**Gotcha 7: `create temp table` is a write.** It writes to a temporary schema, not to your real
tables, so it is safe. But on a production database where you only have read access it may be
refused, and the error (`permission denied for schema`) looks alarming and is not your fault. On
Cove's production database you will have read access only, and CTEs are the answer there.

### Which of the 3 should you use?

A decision you will make dozens of times a week, so learn it as a rule:

| Situation | Use |
| --- | --- |
| One value, used once | Scalar subquery |
| "Does a matching row exist" | `exists` |
| "Has no matching row" | `not exists`, never `not in` |
| A list from one column, no NULLs possible | `in (select ...)` |
| 2 or more stages building to one answer | **CTE.** This is the default |
| Filtering on a column you had to calculate | **CTE** |
| One expensive stage, queried many different ways in one session | Temp table |
| You want to index an intermediate result | Temp table |
| A result other people or tomorrow's query need | Neither. That is a **view**, which is week 2 day 5 |

**The default is a CTE.** If you only remember one line from today, remember that.

> **Update your artifacts.** Add a "building an answer in stages" section to your "How a query runs"
> page: the 3 tools, side by side, with the lifetime of each (one statement, one session, forever for
> a view). Then update the "Cove data model" page: you now understand what `homes_for_rent` is, which
> is a saved query, and you can mark it as derived rather than stored.

---

## 1:00 to 1:45, Walk through

```sql
-- 1. Scalar subquery. The average, then the count above it.
select round(avg(price)) from rental_listings where status = 'Active';   -- 4135

select count(*) from rental_listings
where status = 'Active'
  and price > (select avg(price) from rental_listings where status = 'Active');
-- 172

-- 2. Correlated subquery: above average FOR ITS OWN BEDROOM COUNT
select count(*)
from rental_listings l
where l.status = 'Active'
  and l.price > (
      select avg(x.price)
      from rental_listings x
      where x.status = 'Active'
        and x.bedrooms = l.bedrooms
  );
-- 149
-- A different and much better question. 172 compares a 1 bed to the whole
-- market, which is meaningless. 149 compares like with like.

-- 3. exists
select count(*) from rental_listings l
where exists (select 1 from neighborhoods n
              where n.slug = l.hood and n.walk_score >= 70);
-- 70

-- 4. not exists: the safe anti-join
select count(*) from rental_listings l
where not exists (select 1 from neighborhoods n where n.slug = l.hood);
-- 283. Same answer as yesterday's left join anti-pattern, written as a question.

-- 5. Subquery in from, which needs an alias
select count(*) from (
    select hood from rental_listings
    where status = 'Active'
    group by hood
    having count(*) >= 10
) big_hoods;
-- 9

-- Now remove the alias and read the error. Once is enough.

-- 6. The same thing as a CTE. Read how much better this is.
with big_hoods as (
    select hood, count(*) as homes
    from rental_listings
    where status = 'Active'
    group by hood
    having count(*) >= 10
)
select count(*) as hoods, sum(homes) as homes_covered
from big_hoods;

-- 7. A 3 stage CTE: the neighborhood card data
with active as (
    select * from rental_listings where status = 'Active'
),
priced as (
    select
        id, hood, price, bedrooms, days_on_market,
        round(price::numeric / nullif(bedrooms, 0), 0) as per_room
    from active
),
by_hood as (
    select
        hood,
        count(*)                                    as homes,
        count(*) filter (where bedrooms >= 3)       as homes_3_plus,
        min(per_room)                               as cheapest_room,
        round(avg(per_room))                        as avg_per_room,
        round(avg(days_on_market))                  as avg_days
    from priced
    group by hood
)
select
    n.name,
    n.walk_score,
    coalesce(b.homes, 0)  as homes,
    b.cheapest_room,
    b.avg_per_room,
    b.avg_days
from neighborhoods n
left join by_hood b on b.hood = n.slug
order by homes desc;

-- Read that query top to bottom and name every lesson in it:
--   active      day 2, filtering
--   priced      day 1, the cast and nullif
--   by_hood     day 3, group by and filter
--   left join   day 4, keeping Morningside
--   coalesce    day 2 and 3, so Morningside shows 0 and not blank
-- That is week 1, in one statement, producing a real deliverable.

-- 8. Temp table. ONE Run in Supabase, all of it together.
create temp table active_homes as
select
    id, hood, city, price, bedrooms, days_on_market,
    round(price::numeric / nullif(bedrooms, 0), 0) as per_room
from rental_listings
where status = 'Active';

select count(*) from active_homes;                       -- 364
select min(per_room), max(per_room) from active_homes;
select coalesce(hood, 'untagged') as h, count(*)
from active_homes group by 1 order by 2 desc limit 3;
select * from active_homes where per_room < 1000 order by per_room limit 5;

-- 4 queries, one expensive stage computed once. Now open a NEW query tab and
-- run "select count(*) from active_homes;" on its own.
-- ERROR: relation "active_homes" does not exist
-- That is gotcha 6, demonstrated. New Run, new session, table gone.
```

---

## 1:45 to 2:40, Your turn

`week-01-sql-foundations/exercises/day-05.sql`.

1. Using a scalar subquery, count the Active listings priced **below** the Active average.
   **Expected: 192.**
2. Rewrite exercise 1 as a CTE. Same answer, and say in a comment which version you would put in a
   report and why.
3. Using a correlated subquery, count Active listings priced above the average **for their own
   bedroom count**. **Expected: 149.** In a comment, explain why this is a better question than
   exercise 1.
4. Using `exists`, count Active listings in a neighborhood with a `walk_score` of 70 or more.
   **Expected: 67.**
5. Using `not exists`, list the neighborhoods that have no Active listings at all. **Expected: 1 row,
   Morningside.** Then write the same thing with `not in` and explain the risk in a comment.
6. Write a 2 stage CTE that computes `per_room` for Active listings and then returns only those under
   1,000, cheapest first. **Expected: 14 rows, cheapest room is 905.**
7. Write a 3 stage CTE producing one row per neighborhood with: name, walk score, Active home count,
   cheapest room, and average days on market. All 12 neighborhoods must appear, with Morningside
   showing 0 homes.
8. Create a temp table of Active 3+ bedroom homes with a `per_room` column, then run 3 different
   queries against it in the same Run: a count, a group by city, and the 5 cheapest rooms.
   **The count is 291.**
9. **Pick the right tool.** For each of these 5, name which of (scalar subquery, `exists`,
   `not exists`, CTE, temp table) you would use and why, in a comment. Do not write the query.
   a. The percentage of Active homes that are above the market median.
   b. Listing offices that have at least one home over 90 days on market.
   c. Neighborhoods with no Brightline station and no listings.
   d. A 5 stage pipeline producing the final neighborhood cards.
   e. An expensive join result you need to slice 6 different ways this afternoon.

---

## 2:40 to 2:55, Check yourself

`solutions/day-05.sql`.

### Common mistakes

| What you did | What you saw | Why |
| --- | --- | --- |
| Subquery in `from` with no alias | `ERROR: subquery in FROM must have an alias` | The standard requires it. Name it anything |
| Scalar subquery returning 2 rows | `ERROR: more than one row returned by a subquery used as an expression` | Your subquery was less specific than you thought. Run it alone |
| `not in (select ...)` | 0 rows | A NULL in the list. Use `not exists` |
| Created a temp table, then ran a separate query | `ERROR: relation "active_homes" does not exist` | Supabase starts a new session per Run. Keep it in one Run |
| Comma after the last CTE | `ERROR: syntax error at or near "select"` | `with a as (...), b as (...)` then `select`, no trailing comma |
| `with` ... and then nothing | `ERROR: syntax error at end of input` | A `with` block must be followed by a statement that uses it |
| Nested 3 subqueries | A query you could not debug | Rewrite as a CTE. Always |
| Expected the CTE to persist | Second statement failed | A CTE lives for one statement. A temp table for a session. A view forever |
| Used `avg` across all bedroom counts | 172 instead of 149 | Comparing a 1 bed to the whole market. Correlate on bedrooms |

### Gotcha review

1. What are the 3 lifetimes: a CTE, a temp table, a view?
2. Why is `not exists` safer than `not in`?
3. Why must a subquery in `from` have an alias?
4. Why does a temp table vanish between 2 Runs in the Supabase editor?
5. How does a CTE solve the day 2 "cannot filter on an alias" problem?
6. When is a temp table genuinely the right answer, and when is it just a CTE you did not write?
7. Why is "above the average for its own bedroom count" a better question than "above the average"?

---

## 2:55 to 3:00, Done when

- [ ] All 9 exercises written by me, answers matching the stated numbers
- [ ] I write CTEs by default and nest subqueries only when there is a reason
- [ ] I know why `not exists` is the safe form
- [ ] I can state the 3 lifetimes from memory
- [ ] Artifacts updated: the stages section, and `homes_for_rent` marked as derived
- [ ] `Confidence` and `Actual` set on the card
- [ ] 3 lines in `my-answers/log.md`

**Week 1 review, 20 minutes, before you close the laptop:**

- [ ] All 5 cards in **Done**
- [ ] Filter the board for `Confidence: Shaky`. Those exercises are Monday's warm-up
- [ ] Read your 5 log entries back. Write one paragraph: what can you do today that you could not on
      Monday?
- [ ] Without opening anything, write a query that returns Active 3+ bedroom homes per neighborhood
      with a median-ish figure, using a CTE, a `left join` and `coalesce`. If you can do that from
      memory, week 1 worked.

### Next week

Window functions, real medians and percentiles, date arithmetic, a forecast written in SQL (your
Excel forecasting skill, ported), indexes, `EXPLAIN`, and how the schema you have been querying all
week was actually designed.

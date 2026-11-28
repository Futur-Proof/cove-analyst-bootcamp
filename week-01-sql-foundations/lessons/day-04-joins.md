# Week 1, Day 4: Joins

**3 hours.** This is `VLOOKUP`, except more powerful and more dangerous, and the danger is the part
nobody warns you about.

---

## 0:00 to 0:10, Why this matters at Cove

Cove's `/neighborhood` page shows a card per neighborhood: the name, the editorial walkability score,
and soon the live home count and median price per room. That is the week 4 deliverable and the
strategy book lists it as your week-1 follow-up item.

Those 3 things live in 2 different tables. The names and scores are in `neighborhoods`. The homes and
prices are in `rental_listings`. Nothing gets built until you can combine them, and combining tables
is a join.

Here is the part that makes it a real lesson rather than a syntax exercise. The page must show **a
card for every mapped neighborhood**, including one that currently has 0 listings. Get the join type
wrong and that neighborhood silently disappears from the page. Not an error. Not a zero. Just gone,
and nobody notices until the person who mapped it asks where their neighborhood went.

---

## GitHub block: pull requests

**15 minutes.** The last piece. This is how your day's work gets reviewed and how your Kanban card
closes itself.

### What a pull request is

A **pull request** (PR) is a request to merge one branch into another, with a page attached that shows
exactly what changed and lets people comment line by line.

On a team, it is where review happens. On this course, solo, it is still worth doing for 3 reasons:

1. **The diff forces you to read your own work** before you call it done. You will catch things.
2. **It closes your Kanban card automatically**, with 2 words.
3. **It is the artefact of your 4 weeks.** 20 merged PRs, each with a readable diff and a description
   of what you learned, is more convincing than any certificate.

### Do this now

1. Push today's branch (yesterday's block).
2. On your fork, click the **Compare and pull request** button in the yellow banner. If it has gone,
   click **Pull requests**, then **New pull request**, and set `base: main` and
   `compare: w1d4-joins`.
3. **Check the base repository.** GitHub often defaults to opening the PR against the *original*
   course repo rather than your fork. You want **base repository: `<your-username>/cove-analyst-bootcamp`**.
   If it says `Futur-Proof/...`, click **base repository** and change it. This catches everybody once.
4. Title it `w1d4: joins`.
5. In the description, write what you learned and, on its own line:

```
Closes #4
```

Use the number of your day 4 issue. Those 2 words are what makes GitHub close the issue and move the
card to **Done** when this merges.

6. Click **Create pull request**.
7. **Now read the Files changed tab.** This is the review. Look for: a query you left half-finished, a
   comment that no longer makes sense, a hardcoded date, a `select *` you meant to replace.
8. Found something? Fix it in VS Code, commit, push. The PR updates itself. A PR is a live view of the
   branch, not a snapshot.
9. Click **Merge pull request**, then **Confirm merge**, then **Delete branch**.
10. Check your board. The card moved to **Done** by itself.

### Reading a diff

| What you see | Means |
| --- | --- |
| Green line, `+` | Added |
| Red line, `-` | Removed |
| A changed line | Shows as one red and one green |
| `...` with a number | Unchanged lines, collapsed. Click to expand |
| A file marked **renamed** | git worked out it is the same file moved |

**The habit that makes you good at this: read your own diff before anyone else does.** 2 minutes, and
it is the cheapest quality step that exists.

### `Closes #7` and friends

In a PR description or a commit message on the branch:

| Keyword | Effect |
| --- | --- |
| `Closes #7`, `Fixes #7`, `Resolves #7` | Closes issue 7 when the PR merges |
| `Refs #7`, or just `#7` | Links to issue 7 without closing it |

Only in the **description** or a commit message. In a PR *comment* afterwards, it does nothing.

### Gotchas

1. **The PR opened against the course repo, not your fork.** Change the base repository. Step 3.
2. **`Closes #7` in a comment does nothing.** Edit the description instead.
3. **The card did not move.** The "Item closed" workflow is not enabled on your board. See
   [the Kanban doc, step 4](../../docs/02-github-projects-kanban.md).
4. **Merging does not delete the branch.** Click Delete branch. A list of 20 stale branches is its own
   small tax.
5. **A PR with 1 commit and a message of "updates" is not a review artefact.** Squash-merging is fine,
   but write the description.

---

## 0:10 to 1:00, Concepts

### What a join actually does

A join takes 2 tables and produces one wider result by matching rows.

```sql
select
    l.id,
    l.city,
    l.price,
    n.name        as hood_name,
    n.walk_score
from rental_listings l
inner join neighborhoods n on n.slug = l.hood
limit 5;
```

Read it as 4 pieces:

| Piece | Meaning |
| --- | --- |
| `from rental_listings l` | Start with this table, call it `l` |
| `inner join neighborhoods n` | Also bring in this table, call it `n` |
| `on n.slug = l.hood` | A row from each pairs up when this is true |
| `l.price`, `n.name` | Pick columns from either side, qualified by the alias |

The `on` clause is the **join condition**, and it is the key relationship. `rental_listings.hood`
holds a neighborhood slug. `neighborhoods.slug` holds the same slugs. That shared value is what lets
the database know which rows belong together.

That relationship is declared in the schema, which you can read in `cove/sql/00-schema.sql:49`:

```sql
hood text references public.neighborhoods (slug)
```

`references` is a **foreign key**. It means the database will refuse to store a `hood` value that is
not a real slug in `neighborhoods`. That guarantee is why this join can never produce a garbage
match, and it is the kind of thing you check first in an unfamiliar database.

### `inner join`: only rows that match on both sides

```sql
select count(*)
from rental_listings l
inner join neighborhoods n on n.slug = l.hood;
```

**117.** Not 400.

You started with 400 listings and got 117 rows out. The 283 listings with a NULL `hood` have nothing
to match against (remember day 2: NULL is not equal to anything, including a slug), so they are
dropped. And Morningside, the neighborhood with no listings, is dropped too, because nothing on the
left matches it.

**An `inner join` is a filter.** That is the single most useful way to think about it. It quietly
removes every row that does not have a partner, on both sides, and it does so without any mention of
`where`.

### `left join`: keep everything on the left, matched or not

```sql
select count(*)
from rental_listings l
left join neighborhoods n on n.slug = l.hood;
```

**400.** Every listing survives.

For the 283 listings with no `hood`, there is no matching neighborhood row, so every `n.` column
comes back **NULL**. The listing is still there, with its id, city and price intact, and blanks where
the neighborhood data would be.

That is exactly `=IFERROR(VLOOKUP(...), "")`. The lookup failed, you kept the row, and the looked-up
columns are empty.

| Join type | Keeps | Use when |
| --- | --- | --- |
| `inner join` | Only rows with a match on both sides | You genuinely only want matched rows, and you say so |
| `left join` | Every row from the first table | You are enriching a list and must not lose any of it |
| `right join` | Every row from the second table | Never. Swap the tables and use `left join`. Nobody reads a `right join` correctly |
| `full join` | Every row from both | Reconciling 2 lists to find what is missing from each |
| `cross join` | Every combination | Deliberately building a grid. Rare, and 400 x 12 = 4,800 rows |

**The habit: default to `left join` when you are enriching a list, and only use `inner join` when
dropping unmatched rows is the point.** Then say which you used and why, in a comment.

### Direction matters, and this is the Cove bug

Everything above started `from rental_listings`. For the neighborhood cards you need the opposite,
because the thing you must not lose is the **neighborhoods**.

```sql
select
    n.name,
    count(l.id)  as homes
from neighborhoods n
left join rental_listings l
       on l.hood = n.slug
      and l.status = 'Active'
group by n.name
order by homes asc;
```

| name | homes |
| --- | --- |
| Morningside | **0** |
| Aventura | 5 |
| Coconut Grove | 6 |
| Wynwood | 8 |
| ... | |
| Key Biscayne | 14 |

**12 rows, and Morningside correctly reports 0.** That is the query the `/neighborhood` page needs.
A `left join` starting from the list you must preserve is how you get a zero instead of a missing row.

Two details in there that are doing real work:

**1. `count(l.id)`, not `count(*)`.** For Morningside the join produced one row with every `l.` column
NULL. `count(*)` counts that row and reports **1 home**, which is a lie. `count(l.id)` counts
non-NULL ids and reports **0**, which is the truth. Day 3's `count(*)` vs `count(col)` lesson,
arriving exactly where it does the most damage.

**Gotcha 1: after a `left join`, always count a column from the right-hand table, never `count(*)`.**

**2. `and l.status = 'Active'` is inside the `on`, not in a `where`.** That is the next section and it
is the most important thing today.

### The `left join` plus `where` trap

These 2 queries look equivalent. One returns 12 rows and one returns 11.

```sql
-- A: condition in the ON clause
select n.name, count(l.id) as homes
from neighborhoods n
left join rental_listings l
       on l.hood = n.slug
      and l.status = 'Active'
group by n.name;
-- 12 rows. Morningside: 0

-- B: condition in the WHERE clause
select n.name, count(l.id) as homes
from neighborhoods n
left join rental_listings l on l.hood = n.slug
where l.status = 'Active'
group by n.name;
-- 11 rows. Morningside is GONE
```

Here is why, and it is worth reading twice.

A `left join` runs first and produces its result **including** the unmatched rows padded with NULLs.
Morningside's row exists at that point, with `l.status` as NULL. Then `where` runs on that result.
`NULL = 'Active'` is NULL, which is not true, so the row is dropped.

**A `where` clause on a right-hand column turns your `left join` into an `inner join`.** Every
unmatched row fails the test, because NULL fails every test.

| Where the condition goes | What it does |
| --- | --- |
| In the `on` clause | Restricts **which rows are allowed to match**. Unmatched left rows survive with NULLs |
| In the `where` clause | Filters the **joined result**. Unmatched rows are deleted because NULL fails the test |

**The rule: a condition on the right-hand table of a `left join` belongs in the `on` clause. A
condition on the left-hand table belongs in `where`.**

The one legitimate exception is finding the non-matches on purpose, which is a genuinely useful
pattern:

```sql
-- Which neighborhoods have no listings at all?
select n.slug, n.name
from neighborhoods n
left join rental_listings l on l.hood = n.slug
where l.id is null;
-- 1 row: morningside
```

`where <right column> is null` keeps **only** the unmatched rows. This is called an anti-join and it
is how you answer every "which of these is missing from that" question. The reverse direction finds
your data quality problems:

```sql
-- Listings with no neighborhood tag. 283 of them.
select count(*)
from rental_listings l
left join neighborhoods n on n.slug = l.hood
where n.slug is null;
```

### Row multiplication, the thing `VLOOKUP` cannot do to you

`VLOOKUP` returns exactly one value. Your row count never changes. A join makes no such promise.

**If one row on the left matches 3 rows on the right, you get 3 rows out.**

Our join is safe, because `neighborhoods.slug` is the primary key, so it is unique by definition and
each listing can match at most one neighborhood. 400 listings in, at most 400 rows out.

But the moment you join to a table where the key repeats, your row count grows, and worse, your
`sum()` and `avg()` start double-counting. This is the single most common cause of an inflated number
in a report, and it is nearly invisible: the query runs, the result looks reasonable, the total is
just wrong.

**The 10 second check, before every join you have not run before:**

```sql
-- Is the join key unique on the right-hand side?
select slug, count(*)
from neighborhoods
group by slug
having count(*) > 1;
```

**Zero rows back means the key is unique and the join cannot multiply.** One or more rows back means
you are about to double-count and you need to decide what to do about it (usually: aggregate the
right side first in a CTE, which is tomorrow).

**Gotcha 2: always know your row count before and after a join.** `select count(*)` before, `select
count(*)` after. If the number changed and you did not expect it to, stop. This habit costs 5 seconds
and catches the most expensive class of mistake in this entire course.

### Table aliases are not optional in practice

```sql
select id, price, name
from rental_listings
join neighborhoods on slug = hood;
```

This might run today and break next month, the moment someone adds an `id` or a `name` column to the
other table. Then you get `ERROR: column reference "id" is ambiguous`, or, in a different situation,
no error at all and a different meaning.

Alias every table, qualify every column. `l.price`, `n.name`. It takes 2 extra characters and it
makes the query say which table each value came from, which is the thing a reviewer most needs to
know.

### Joining 3 tables

Same pattern, repeated. Each `join` adds one table and one `on`.

```sql
select
    l.id,
    l.price,
    n.name        as hood_name,
    n.walk_score,
    n.brightline
from rental_listings l
left join neighborhoods n on n.slug = l.hood
where l.status = 'Active'       -- left-hand table, so WHERE is correct here
  and l.bedrooms >= 3
order by n.walk_score desc nulls last, l.price asc
limit 10;
```

Note the `where` on `l.status`: that is a condition on the **left** table, so `where` is right. If it
were on `n.brightline` you would have to think about whether you still wanted the unmatched rows.

> **Build the "Cove data model" artifact today.** 4 tables, 2 views, what links to what, and which
> columns can be NULL. Draw it as boxes and lines, with each line labelled by its key, and mark the
> nullable columns. Put the row counts on each box. Then ask to be told what you got wrong. You will
> update this page in week 2 day 5 and week 3 day 5, and you will use it in week 4.
>
> Also add to your "NULL" page: the `left join` plus `where` trap. It is the clearest example there
> is of NULL silently changing a result.

---

## 1:00 to 1:45, Walk through

Predict every count before you Run.

```sql
-- 1. Baseline. Know your row counts before you join anything.
select count(*) from rental_listings;   -- 400
select count(*) from neighborhoods;     -- 12

-- 2. Is the join key unique on the right? ALWAYS ask this first.
select slug, count(*) from neighborhoods group by slug having count(*) > 1;
-- 0 rows. Safe. The join cannot multiply.

-- 3. inner join: a filter in disguise
select count(*) from rental_listings l
inner join neighborhoods n on n.slug = l.hood;
-- 117. You lost 283 rows and nothing warned you.

-- 4. left join: nothing lost
select count(*) from rental_listings l
left join neighborhoods n on n.slug = l.hood;
-- 400.

-- 5. See the NULLs the left join produced
select l.id, l.city, l.hood, n.name, n.walk_score
from rental_listings l
left join neighborhoods n on n.slug = l.hood
order by l.id
limit 5;
-- RC-00001 is in Hialeah with hood NULL, so name and walk_score are blank.
-- The listing survived. That is the whole point of a left join.

-- 6. The neighborhood cards query, done right
select n.name, count(l.id) as homes
from neighborhoods n
left join rental_listings l on l.hood = n.slug and l.status = 'Active'
group by n.name
order by homes asc;
-- 12 rows. Morningside: 0.

-- 7. The trap, side by side. Run both.
select count(*) from (
    select n.name, count(l.id) as homes
    from neighborhoods n
    left join rental_listings l on l.hood = n.slug and l.status = 'Active'
    group by n.name
) x;                               -- 12

select count(*) from (
    select n.name, count(l.id) as homes
    from neighborhoods n
    left join rental_listings l on l.hood = n.slug
    where l.status = 'Active'
    group by n.name
) x;                               -- 11
-- One word moved, one neighborhood gone from the website.

-- 8. count(*) vs count(l.id) after a left join
select
    n.name,
    count(*)     as wrong,
    count(l.id)  as right_answer
from neighborhoods n
left join rental_listings l on l.hood = n.slug and l.status = 'Active'
group by n.name
order by right_answer asc
limit 2;
-- Morningside: wrong = 1, right_answer = 0.
-- count(*) counted the NULL-padded row. There is no home there.

-- 9. Anti-join: what is missing
select n.slug, n.name
from neighborhoods n
left join rental_listings l on l.hood = n.slug
where l.id is null;
-- morningside

select count(*)
from rental_listings l
left join neighborhoods n on n.slug = l.hood
where n.slug is null;
-- 283. Your data quality number, in one query.

-- 10. The deliverable, as far as today's tools go
select
    n.name                                      as neighborhood,
    n.walk_score,
    n.brightline,
    count(l.id)                                 as homes,
    count(l.id) filter (where l.bedrooms >= 3)  as homes_3_plus,
    round(avg(l.price))                         as avg_price,
    min(round(l.price::numeric / nullif(l.bedrooms, 0))) as cheapest_room
from neighborhoods n
left join rental_listings l
       on l.hood = n.slug
      and l.status = 'Active'
group by n.name, n.walk_score, n.brightline
order by homes desc;
```

That last query is the neighborhood cards, minus the median, which needs week 2. Every single
decision in it is something you learned this week: the `left join` direction, the condition in `on`,
`count(l.id)`, `filter`, the `::numeric` cast, and `nullif`. Read it line by line and name the lesson
each piece came from.

---

## 1:45 to 2:40, Your turn

`week-01-sql-foundations/exercises/day-04.sql`.

1. Join listings to neighborhoods with an `inner join` and count the rows. Then do it with a `left
   join` and count again. In a comment, say exactly which rows the inner join dropped and why.
   **117 and 400.**
2. Return `id`, `city`, `price`, neighborhood `name` and `walk_score` for the 10 Active homes in the
   most walkable neighborhoods, most walkable first. Do not lose homes that have no neighborhood.
3. Produce the neighborhood card data: one row per neighborhood, with the name, walk score, and the
   count of Active homes. All 12 neighborhoods must appear. **Morningside must show 0.**
4. Now deliberately write the broken version using `where l.status = 'Active'` instead. Count the
   rows and explain in a comment what happened to Morningside. **11 rows.**
5. Which neighborhoods have fewer than 8 Active homes? Use the correct join. **3 rows: Morningside 0,
   Aventura 5, Coconut Grove 6.**
6. How many Active listings carry no neighborhood tag? Answer it with an anti-join, not with `where
   hood is null`. **Expected: 257.**
7. For each neighborhood, the count of Active homes and the average price, but only for neighborhoods
   with a `walk_score` of 70 or more. Think carefully about where that condition goes and why.
8. **Row multiplication.** `rentcast_pulls` has 3 rows and no key linking it to listings. Write a
   `cross join` between `neighborhoods` and `rentcast_pulls` and count the result. **36.** Then
   explain in a comment why a `cross join` is almost always a bug and what it tells you when you see
   an unexpected row count after a normal join.
9. Reconcile. Write one query returning 3 numbers: total listings, listings that match a
   neighborhood, listings that do not. The second and third must add to the first. **400, 117, 283.**

---

## 2:40 to 2:55, Check yourself

`solutions/day-04.sql`.

### Common mistakes

| What you did | What you saw | Why |
| --- | --- | --- |
| Used `inner join` to enrich a list | 117 rows instead of 400 | An inner join silently drops unmatched rows. It is a filter |
| Put the right-table condition in `where` | 11 rows instead of 12 | NULL fails every test, so unmatched rows got deleted. Use `on` |
| `count(*)` after a `left join` | Morningside showed 1 home | The NULL-padded row got counted. Use `count(l.id)` |
| Joined on the wrong columns | 0 rows, or far too many | `on n.slug = l.hood`. Check which column holds which |
| No table aliases | `ERROR: column reference "id" is ambiguous` | Alias every table, qualify every column |
| Did not check key uniqueness first | A total that is 3x too high | A repeated key on the right multiplies rows and double-counts sums |
| Used `right join` | A query nobody can read, including you next week | Swap the table order and use `left join` |
| Assumed the row count was unchanged | A wrong number that looked fine | Count before, count after, every time |

### Gotcha review

1. Why is an `inner join` a filter?
2. Why does putting `l.status = 'Active'` in `where` instead of `on` lose a neighborhood?
3. After a `left join`, why is `count(*)` wrong and `count(l.id)` right?
4. What single query tells you whether a join can multiply your rows?
5. What is an anti-join, and what question does it answer?
6. You join 2 tables and the row count goes from 400 to 1,180. What happened, and where do you look?
7. For the neighborhood cards, why does the query start `from neighborhoods` rather than `from
   rental_listings`?

---

## 2:55 to 3:00, Done when

- [ ] All 9 exercises written by me, answers matching the stated numbers
- [ ] I check key uniqueness before a new join without being told
- [ ] I can state the `on` vs `where` rule for a `left join` in one sentence
- [ ] The "Cove data model" artifact exists, with boxes, labelled lines and row counts
- [ ] "NULL" artifact updated with the `left join` plus `where` trap
- [ ] `Confidence` and `Actual` set on the card
- [ ] 3 lines in `my-answers/log.md`

**Move the card to Review, then Done.**

### Tomorrow

Subqueries, CTEs and temp tables. How to build an answer in stages, which is what your helper columns
and extra tabs were always for.

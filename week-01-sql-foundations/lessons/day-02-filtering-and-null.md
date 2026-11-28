# Week 1, Day 2: Filtering, and what NULL does to every answer

**3 hours.** The most important lesson in week 1. Everything after this assumes it.

Filtering looks like the easy part. It is where almost every wrong number in analytics comes from,
because a filter that is subtly wrong returns rows, looks fine, and nobody checks.

---

## 0:00 to 0:10, Why this matters at Cove

The real message, from the real strategy book:

> How many 3 bedroom homes are in Coral Gables under $4,000?

Simple question. Here are 5 different correct-looking answers you could give, all from the same
database, all defensible, all different:

| Answer | What you actually filtered |
| --- | --- |
| Count all 400 listings matching | Includes 36 homes that are no longer listed |
| Count Active only | The right population, probably |
| `bedrooms = 3` | Excludes the 4, 5 and 6 bedroom homes, which also have 3 bedrooms available |
| `bedrooms >= 3` | Includes them |
| `price < 4000` vs `price <= 4000` | Differ by every home priced at exactly 4,000 |

And the one that will actually get you into trouble: **"in Coral Gables"**. Do you mean `city =
'Coral Gables'`, which is the city RentCast reported, or `hood = 'coral-gables'`, which is Cove's
editorial tag? They are not the same set, and 283 of our 400 homes have **no** `hood` at all. Filter
on `hood` and you have quietly thrown away 71% of the database.

Today is about being the person who notices all 6 of those choices before answering.

---

## GitHub block: branches

**12 minutes.** Day 1 was repos and commits. Today is the one idea that makes the rest make sense.

### A branch is a parallel copy you can abandon

Right now every commit you make lands on a branch called **`main`**. `main` is where the real,
working version of a project lives. Nothing technically stops you working directly on it, and for a
solo course you could. Here is why you will not.

A **branch** is a parallel line of commits. You start one, you make a mess, and `main` is untouched
the whole time. If the afternoon goes badly you delete the branch and nothing is lost. If it goes
well you merge it into `main`.

For this course, the real payoffs are:

1. **One clean diff per day.** A branch called `w1d2-filtering` contains exactly what you did on day
   2, so you can see your own work as a single reviewable change.
2. **Abandoning is free.** When exercise 5 goes sideways, you throw the branch away rather than
   unpicking commits.
3. **It is how every team on earth works**, so it stops being a thing you have to learn later under
   pressure.

### Do this now

1. Look at the **bottom-left corner** of the VS Code window. It shows `main`. That is your current
   branch, and it is the single most useful indicator in the whole window. Get into the habit of
   glancing at it.
2. Click it. A menu opens at the top. Choose **Create new branch**.
3. Name it `w1d2-filtering` and press Enter.
4. Look at the bottom-left again. It now says `w1d2-filtering`. You are on your own branch.
5. Do today's exercises. Commit as you go, 2 or 3 times, exactly as you did yesterday.

### What a branch is not

- **It is not a copy of the folder.** There is one folder. Switching branches changes the contents of
  the files in place. This is unnerving the first time and completely safe.
- **It is not a backup.** It lives only on your machine until you push.
- **It does not isolate your database.** Your Supabase data is the same no matter which branch you
  are on. Branches version *files*, nothing else.

### Switching branches, and the one rule

To switch: click the branch name, pick another one.

**The rule: commit before you switch.** If you have uncommitted changes, git will either carry them
across (confusing) or refuse (annoying). Commit first, every time, and the problem does not exist.

### Naming

`w<week>d<day>-<short-slug>`. All lowercase, hyphens not spaces.

`w1d2-filtering`, `w2d4-indexes`, `w4d3-seo-metadata`.

### Gotchas

1. **Lost your changes? Check the branch name, bottom-left.** 9 times out of 10 you are on a different
   branch than you think. The work is not gone, it is on the other one.
2. **A branch created from `main` carries everything `main` had at that moment.** Create your day 2
   branch from `main`, not from your day 1 branch, or day 2's PR will include day 1's work again.
3. **Deleting a branch after merging is correct, not destructive.** The commits live on in `main`.
4. **`main` on your fork and `main` on the course repo are different branches on different repos.**
   They start identical and drift apart as you work.

---

## 0:10 to 1:00, Concepts

### `where` filters rows, one at a time

```sql
select id, city, bedrooms, price
from rental_listings
where bedrooms >= 3;
```

The database looks at each of the 400 rows on its own, asks "is this true for this row", and keeps it
if the answer is yes. That is all `where` does. It cannot compare a row to another row, it cannot see
totals, and it has no idea how many rows there are. Those come later, in `group by` (day 3) and window
functions (week 2).

### The comparison operators

| Operator | Means | Example |
| --- | --- | --- |
| `=` | Equal to | `where property_type = 'House'` |
| `<>` or `!=` | Not equal to | `where status <> 'Inactive'` |
| `<` `>` `<=` `>=` | Less, greater, or equal | `where price <= 4000` |
| `between a and b` | Between, **inclusive of both** | `where price between 3000 and 4000` |
| `in (a, b, c)` | Matches any in the list | `where hood in ('kendall', 'mimo')` |
| `like` / `ilike` | Pattern match, case-sensitive / insensitive | `where city ilike 'co%'` |
| `is null` / `is not null` | Is, or is not, unknown | `where hood is null` |

Two notes that matter immediately:

**Text comparisons need single quotes, and they are case-sensitive.** `'House'` is not `'house'`.
`where property_type = 'house'` returns 0 rows, silently, and looks exactly like "there are no
houses".

**Double quotes are not for text.** `"House"` means "the column named House", and you will get
`ERROR: column "House" does not exist`. Single quotes for values, no quotes for columns. Always.

### `and`, `or`, and the precedence trap

Combine conditions with `and` (both must be true) and `or` (either).

```sql
select count(*) from rental_listings
where bedrooms >= 3
  and price < 4000;
```

108 rows. Straightforward.

Now the trap. These 2 queries look equivalent and differ by 252 rows:

```sql
-- A
select count(*) from rental_listings
where property_type = 'House' or property_type = 'Townhome' and bedrooms >= 5;
-- 305

-- B
select count(*) from rental_listings
where (property_type = 'House' or property_type = 'Townhome') and bedrooms >= 5;
-- 53
```

**`and` binds tighter than `or`.** Query A is read by the database as:

```
property_type = 'House'  OR  (property_type = 'Townhome' AND bedrooms >= 5)
```

So it returns every house of any size, plus the big townhomes. Which was almost certainly not the
question.

**Gotcha 1, and make it a habit today: whenever a `where` clause mixes `and` with `or`, put brackets
around the `or` group.** Not because you cannot remember the precedence, but because the person
reviewing your query cannot be sure that you did.

Better still, when the `or` group is just one column, use `in`:

```sql
where property_type in ('House', 'Townhome')
  and bedrooms >= 5;
```

Shorter, unambiguous, and impossible to get wrong.

### `between` includes both ends

```sql
select count(*) from rental_listings where price between 3000 and 4000;
```

134 rows, and that includes homes at exactly 3,000 and exactly 4,000. `between` is inclusive on both
sides, which is fine for integers and **actively dangerous for dates and timestamps**.

**Gotcha 2: never use `between` on a timestamp.** `where created_at between '2026-11-01' and
'2026-11-30'` misses everything that happened on 30 November after midnight, because
`'2026-11-30'` means `2026-11-30 00:00:00`. You lose a day and the total looks plausible. Write this
instead, always:

```sql
where created_at >= '2026-11-01'
  and created_at <  '2026-12-01'
```

Greater-or-equal on the start, strictly-less-than on the end. It is correct for dates, timestamps,
time zones and leap years, and it never needs thinking about again.

### `like` and `ilike`, and the 2 wildcards

```sql
select count(*) from rental_listings where city like 'Co%';
-- 17: Coral Gables, Coconut Grove, Cutler Bay

select count(*) from rental_listings where formatted_address ilike '%ter%';
-- 80: any address containing "ter" in any case. Our addresses use "Ter" as a
--     street type, so ilike finds them and plain like '%ter%' finds 0.
```

| Wildcard | Matches |
| --- | --- |
| `%` | Any number of any characters, including none |
| `_` | Exactly one character |

- `like` is case-sensitive. `'co%'` finds nothing in our `city` column.
- `ilike` is case-insensitive and is what you want 9 times out of 10. It is a Postgres feature, not
  standard SQL, so it will not work everywhere.

**Gotcha 3: `ilike '%ter%'` matches more than you think.** Leading wildcards cannot use an index
either, so on a large table this is slow. Week 2 day 4 covers why.

### NULL, and the 6 ways it will change your answer

This is the section to reread. NULL is the reason analysts get a reputation for numbers that do not
reconcile.

**NULL means "unknown". It does not mean 0, and it does not mean empty text.**

In our data, `hood` is NULL for 283 of 400 homes, because those homes sit outside the 11 mapped
neighborhoods. The home exists, it has an address, we simply have not assigned it a Cove
neighborhood. The value is genuinely unknown, and Postgres is strict about what follows.

**1. NULL is never equal to anything, including NULL.**

```sql
select null = null;        -- null, not true
select null = 'kendall';   -- null, not false
```

A `where` clause keeps a row only when the condition is **true**. NULL is not true, so the row is
dropped. This single fact causes the next 3 problems.

**2. `=` excludes NULLs, which you wanted.**

```sql
select count(*) from rental_listings where hood = 'kendall';   -- 13
```

The 283 NULL rows are dropped. Correct: an unknown neighborhood is not Kendall as far as we know.

**3. `<>` also excludes NULLs, which you almost certainly did not want.**

```sql
select count(*) from rental_listings where hood <> 'kendall';  -- 104
```

**104, not 387.** You asked for "not Kendall" and got only the 104 homes we know are in one of the
other 10 neighborhoods. The 283 unknowns were silently dropped, because "is this unknown value
different from 'kendall'" evaluates to unknown, not to true.

13 + 104 = 117, which is the tagged count, not 400. **The 2 halves of a filter and its opposite do
not add up to the whole.** That is the moment most people lose trust in their own numbers, and now
you know why it happens.

Two fixes, depending on what you meant:

```sql
-- "not Kendall, and I am counting unknowns as not-Kendall"
where hood is distinct from 'kendall';     -- 387

-- the explicit, verbose version that does the same thing
where hood <> 'kendall' or hood is null;   -- 387
```

`is distinct from` is `<>` that treats NULL as just another value. Learn it today. It is the single
most useful operator nobody teaches.

**4. `not in` with a NULL in the list returns nothing at all.**

```sql
select count(*) from rental_listings where hood in ('kendall', 'mimo');      -- 26
select count(*) from rental_listings where hood not in ('kendall', 'mimo');  -- 91
```

91, not 374. Same reason as above: the NULL rows evaluate to unknown and get dropped.

But it gets worse. If the **list itself** contains a NULL, which happens constantly when the list
comes from a subquery, `not in` returns **zero rows, always**:

```sql
-- If any hood in the subquery result is NULL, this returns 0 rows. Not an
-- error. Zero rows, which reads exactly like "there are none".
where hood not in (select hood from rental_listings where price > 7000)
```

**Gotcha 4: prefer `not exists` over `not in` whenever the list comes from a query.** Day 5 covers
`exists` properly. Until then, if you write `not in (select ...)`, add `where <col> is not null`
inside the subquery, and say out loud why you did.

**5. Aggregates skip NULLs, which changes your denominator.**

```sql
select
    count(*)      as rows_in_table,   -- 400
    count(hood)   as rows_with_hood,  -- 117
    count(price)  as rows_with_price  -- 400
from rental_listings;
```

`count(*)` counts rows. `count(column)` counts rows where that column is not NULL. They are different
questions and the difference here is 283.

The same applies to `avg`, `sum`, `min` and `max`: they all ignore NULLs. So `avg(days_on_market)`
divides by the number of homes that **have** a days-on-market value, not by 400. If 50 homes were
missing that field, your average is over 350 homes while your sentence says 400. That is a real
mistake with real consequences, and the fix is to always report the `count()` of the column you
averaged next to the average.

**6. NULL in arithmetic poisons the whole expression.**

```sql
select null + 1;              -- null
select null || 'text';        -- null
```

Anything combined with an unknown is unknown. If `square_footage` is NULL for a home, then
`price / square_footage` is NULL, and that row quietly leaves your calculation.

`coalesce` is the escape hatch. It returns the first non-NULL argument:

```sql
select
    id,
    coalesce(hood, 'untagged')          as hood_label,
    coalesce(days_on_market, 0)         as dom
from rental_listings
limit 5;
```

Now you can group by `hood_label` and see `untagged` as a visible category of 283 homes, instead of
283 homes vanishing. **Making the unknowns visible is almost always better than filtering them out.**

### Filtering on dates

```sql
select count(*) from rental_listings
where listed_date >= current_date - 30;
-- 174 homes listed in the last 30 days
```

- `current_date` is today. `now()` is this instant, with a time and a time zone.
- `current_date - 30` subtracts 30 days from a date. For clarity you can write
  `current_date - interval '30 days'`, which returns a timestamp.
- `days_on_market > 45` uses the stored count instead. Both are valid, and **they can disagree**,
  because one is computed by RentCast at pull time and the other from the stored date. When they
  disagree, say which one you used.

**Gotcha 5: never hardcode a date in a query that will run again.** `where listed_date >=
'2026-11-01'` is right today and wrong for the rest of time. Use `current_date`, or
`date_trunc('month', current_date)` for "this month". Week 2 day 3 covers the date toolkit.

### The alias error, explained by the execution order

This fails:

```sql
select
    id,
    round(price::numeric / nullif(bedrooms, 0), 0) as per_room
from rental_listings
where per_room < 1000;
```

```
ERROR: column "per_room" does not exist
```

Remember yesterday's execution order: `from` then `where` then ... then `select`. When `where` runs,
`select` has not happened, so `per_room` does not exist yet. There is no way around that ordering.

Three ways to fix it, in increasing order of how much you will use them:

```sql
-- 1. Repeat the expression. Fine for something short, ugly for anything real.
where round(price::numeric / nullif(bedrooms, 0), 0) < 1000

-- 2. Use the view, which already has per_room computed.
select id, per_room from homes_for_rent where per_room < 1000;

-- 3. Use a CTE, so the column exists before you filter on it. Day 5.
with calc as (
    select id, round(price::numeric / nullif(bedrooms, 0), 0) as per_room
    from rental_listings
)
select * from calc where per_room < 1000;
```

Option 3 is the professional answer and it is where day 5 is heading.

> **Update your artifacts.** Two jobs today. First, add the `where`-before-`select` fact to your "How
> a query runs" page, drawn at the right stage so the alias error is visible at a glance. Second,
> create the **"NULL, and what it does to every operator"** page: build the truth table yourself
> first (what do `=`, `<>`, `in`, `not in`, `count()` and `+` each do when they meet a NULL), then ask
> for it to be drawn, and ask to be told where you got it wrong.

---

## 1:00 to 1:45, Walk through

Run these in order. **Predict the count before each Run.** When you are wrong, do not move on until
you know why.

```sql
-- 1. The whole table
select count(*) from rental_listings;                              -- 400

-- 2. The population you almost always want
select count(*) from rental_listings where status = 'Active';      -- 364

-- 3. Case sensitivity, live
select count(*) from rental_listings where property_type = 'house';  -- 0
select count(*) from rental_listings where property_type = 'House';  -- 289
-- The first one is not an error. It is a wrong answer that looks like a fact.

-- 4. The NULL split
select count(*) from rental_listings where hood = 'kendall';             -- 13
select count(*) from rental_listings where hood <> 'kendall';            -- 104
select count(*) from rental_listings where hood is null;                 -- 283
-- 13 + 104 = 117. Where did the other 283 go? Say it out loud.

-- 5. The fix
select count(*) from rental_listings where hood is distinct from 'kendall';  -- 387
-- 13 + 387 = 400. Now the halves add up to the whole.

-- 6. in, and not in
select count(*) from rental_listings where hood in ('kendall', 'mimo');      -- 26
select count(*) from rental_listings where hood not in ('kendall', 'mimo');  -- 91
-- 26 + 91 = 117 again, not 400. Same NULL, same trap, different operator.

-- 7. Precedence
select count(*) from rental_listings
where property_type = 'House' or property_type = 'Townhome' and bedrooms >= 5;   -- 305
select count(*) from rental_listings
where (property_type = 'House' or property_type = 'Townhome') and bedrooms >= 5; -- 53
-- 252 rows of difference, from 2 brackets.

-- 8. Make the unknowns visible instead of dropping them
select
    coalesce(hood, 'untagged')  as hood_label,
    count(*)                    as homes
from rental_listings
group by coalesce(hood, 'untagged')
order by homes desc
limit 5;
-- untagged comes first, with 283. That row is the most important row in the
-- database and it only exists because you used coalesce.

-- 9. The owner's actual question, answered properly
select count(*) from rental_listings
where status  = 'Active'
  and bedrooms >= 3
  and price   <= 4000
  and hood is not null;      -- 15
```

That last query returns 15, and here is the sentence that goes with it, which is the real deliverable:

> 15 Active homes have 3 or more bedrooms at $4,000 a month or less **and** carry a Cove neighborhood
> tag. Restricted to Coral Gables specifically it is lower. Note that 283 of our 400 listings have no
> neighborhood tag at all, so any neighborhood-level count covers 29% of the database. If you want
> the figure across all listed homes regardless of tag, it is a different number and I can give you
> both.

Nobody will ever be annoyed at you for that paragraph. Several people will be annoyed at you for the
bare number 15.

---

## 1:45 to 2:40, Your turn

`week-01-sql-foundations/exercises/day-02.sql`. Expected answers are given.

1. How many Active listings are houses with 4 or more bedrooms? **Expected: 108.**
2. How many listings are priced from 3,000 to 4,000? Write it twice, once with
   `between 3000 and 4000` and once with `>= 3000 and < 4000`, then explain the difference in a
   comment and say how many homes sit on the boundary. **`between`: 134. The other: 131.**
3. Count the listings that are **not** townhomes, counting a NULL `property_type` as not-a-townhome.
   `property_type` happens to never be NULL here. Say in a comment how you confirmed that, and which
   operator you would use if it could be. **Expected: 304.**
4. Return `id`, `city`, `price` and `hood` for Active 3 bedroom homes under 4,000 in any of
   `coral-gables`, `coconut-grove` or `south-miami`, cheapest first. **Expected: 3 rows, all South
   Miami, cheapest is `RC-00147` at 3,675.**
5. Count addresses containing `ter` 3 ways: `like '%ter%'`, `like '%Ter%'` and `ilike '%ter%'`.
   **Expected: 0, 80, 80.** In a comment, explain the first result, and explain why `ilike '%ter%'`
   would be a bad filter on a table of 7 million addresses even though it is correct here.
6. Produce a 2 row result labelling every listing as either `tagged` or `untagged`, with a count of
   each. The 2 counts must add up to 400. **Expected: untagged 283, tagged 117.**
7. Count Active listings on the market longer than 45 days 2 ways: using `days_on_market`, and
   using `listed_date` against `current_date`. **Both give 181 here.** In a comment, explain why they
   agree in this sandbox but would not be guaranteed to agree in production, and say which one you
   would publish.
8. **The one that catches everyone.** Write a query that returns every listing whose `hood` is not
   `kendall` and not `mimo`, and whose result count, added to the `in ('kendall','mimo')` count of
   26, equals 400. **Expected: 374.**

---

## 2:40 to 2:55, Check yourself

`solutions/day-02.sql`.

### Common mistakes

| What you did | What you saw | Why |
| --- | --- | --- |
| `where property_type = 'house'` | 0 rows | Text comparison is case-sensitive. Use `ilike` or match the real casing |
| `where property_type = "House"` | `ERROR: column "House" does not exist` | Double quotes mean a column name. Single quotes mean a value |
| `where hood != 'kendall'` | 104 instead of 387 | NULL rows were dropped. Use `is distinct from` |
| `where hood not in (...)` | 91 instead of 374 | Same NULL problem, via a different operator |
| Mixed `and` with `or`, no brackets | A number 250+ rows off | `and` binds tighter than `or` |
| `between '2026-11-01' and '2026-11-30'` on a timestamp | 1 day missing | `between` is inclusive, so the end is midnight. Use `>=` and `<` |
| Filtered on a `select` alias | `ERROR: column "per_room" does not exist` | `where` runs before `select`. Use a CTE or repeat the expression |
| `where hood is null = true` | `ERROR` or nonsense | `is null` is already the whole condition. Do not compare it to anything |
| Used `avg(days_on_market)` and said "across 400 homes" | Wrong denominator | Aggregates skip NULLs. Report `count(days_on_market)` alongside |
| Hardcoded `'2026-11-01'` | Right today, wrong forever | Use `current_date` |

### Gotcha review

Answer out loud. These are the ones that come back in week 2.

1. Why do `hood = 'kendall'` and `hood <> 'kendall'` not add up to 400?
2. What does `is distinct from` do that `<>` does not?
3. Why can `not in (select ...)` return zero rows when there are obviously matches?
4. What is the difference between `count(*)` and `count(hood)`, in this table, in rows?
5. Why should you never use `between` on a timestamp?
6. Why does `where per_room < 1000` error when `per_room` is right there in the select?
7. What does `coalesce(hood, 'untagged')` buy you over `where hood is not null`?

---

## 2:55 to 3:00, Done when

- [ ] All 8 exercises written by me, answers matching the stated numbers
- [ ] I can explain the 13 / 104 / 283 / 387 result from memory
- [ ] I bracket every mixed `and` / `or` without being reminded
- [ ] The "NULL" artifact exists, with my own truth table on it
- [ ] "How a query runs" updated with the `where`-before-`select` fact
- [ ] `Confidence` and `Actual` set on the card
- [ ] 3 lines in `my-answers/log.md`

**Move the card to Review, then Done.**

### Tomorrow

Aggregates and `group by`. Your pivot tables, in SQL. Today's NULL rules apply to every one of them,
which is why today came first.

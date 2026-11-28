# Week 1, Day 1: Reading a table

**3 hours.** Everything runs in the Supabase SQL editor in your browser. Nothing to install, nothing
to type in a terminal.

By the end of today you can open a database you have never seen, work out what is in it, and pull any
subset of columns and rows in any order you like. That is the foundation under all 20 lessons.

---

## 0:00 to 0:10, Why this matters at Cove

The owner sends a message at 9am:

> What are the 5 most expensive homes we have listed, and where are they?

In Excel this is: find the file, open it, hope it is current, sort descending by rent, read the top 5,
copy them into a reply. 4 minutes if the file is where you left it.

In SQL it is 1 query, 5 seconds, against data that is current by definition because it is the data the
website is serving. By the end of this block you will write that query without help.

The thing that makes you valuable is not speed, though. It is that you will also say **which
population the answer covers**. Our database has 400 listings, but only 364 are Active. "The 5 most
expensive" is a different list depending on which you meant, and the person asking does not know
there is a choice. Noticing the choice and naming it is the job.

---

## GitHub block: your repo and your first commit

**15 minutes, inside today's 3 hours.** Take it at the start, before the Concepts block. Every lesson
this week has one of these, building up to a workflow you will use for the rest of your career.

GitHub is confusing for exactly one reason: it has 4 ideas stacked on top of each other and tutorials
teach them all at once. Today you learn 2 of them and nothing else.

### Idea 1: a repository is a folder with a memory

A **repository** (everyone says "repo") is a project folder where every version of every file is
recorded. Not "the last save". Every save, forever, with a note saying why.

That is the entire point. In Excel the way you protect yourself is `forecast_v3_FINAL_jr.xlsx`. In a
repo there is one file, `forecast.sql`, and the history is kept for you, with who changed what, when,
and why.

You already have 2 repos:

| Repo | Where | What it is |
| --- | --- | --- |
| `Futur-Proof/cove-analyst-bootcamp` | On github.com | The course. You can read it, you cannot change it |
| Your fork | On github.com, under your username | Your copy. Your work goes here |
| Your clone | On your computer, open in VS Code | The same files, on your disk |

A **fork** is your own copy of someone else's repo. A **clone** is a copy on your machine. You made
both during setup.

### Do this now: look around on github.com

1. Open your fork. Its address is `github.com/<your-username>/cove-analyst-bootcamp`.
2. The front page shows the file list, and under it the README is displayed automatically. **That is
   what a README is for:** it is the page a stranger sees first, so it has to say what the project is
   and where to go.
3. Click into `cove/sql/` and then `00-schema.sql`. You are reading the file you ran yesterday.
4. **Click on line number 49.** The line highlights and the address bar gains `#L49`. That URL now
   points at that exact line. This is why the course writes things like
   `cove/sql/00-schema.sql:49`: it is an address you can share.
5. Click **Blame**, above the file. Every line now shows the commit that last touched it. On a real
   codebase this answers "why on earth is this here" faster than asking anyone.
6. Press the `t` key on the repo front page and type `day-02`. That is file search, and it is faster
   than clicking through folders. Press `/` instead to search inside the files.

### Idea 2: a commit is a save point with a reason

Saving a file (`Cmd/Ctrl+S`) writes it to your disk. That is not a commit. A **commit** records the
change in the repo's history with a message.

Why bother, on a solo course? Three reasons, all of which you will feel this week:

1. You can get back to any previous state, exactly.
2. You can see what you changed today versus yesterday, line by line.
3. The message is a diary of your reasoning, and week 4 asks you to read it back.

### Do this now: make your first commit

1. In VS Code, open `my-answers/log.md`. It does not exist yet, so create it: right-click in the file
   explorer, **New File**, name it `my-answers/log.md`.
2. Write today's 3 lines in it:

```
## Week 1 Day 1, <today's date>
Learned: a table has no row order, and price / bedrooms truncates.
Got stuck on: nothing yet.
Still fuzzy: why select runs almost last.
```

3. Save it (`Cmd/Ctrl+S`).
4. Click the **Source Control** icon in the left bar. It is the one that looks like a branch splitting.
   You will see `log.md` under **Changes**, and a `1` badge on the icon. **That badge is not an
   error.** It is a count of files you have changed.
5. Hover over `log.md` and click the **+**. It moves up to **Staged Changes**. **Staging** means "this
   one goes in the next commit". You stage because you often change 5 files and only want to record 3.
6. In the message box at the top, type:

```
w1d1: log for day 1, reading a table
```

7. Click **Commit**.

That is it. The change is now in your repo's history on your machine. Notice what has **not**
happened: nothing on github.com has changed yet. A commit is local. Pushing is day 3.

### The commit message rule

Write it for a stranger, because the stranger is you in 3 weeks.

| Bad | Why | Good |
| --- | --- | --- |
| `updates` | Says nothing | `w1d1: exercises 1 to 7, per_room cast` |
| `fix` | Fix what | `w1d2: fixed the <> vs is distinct from count` |
| `asdf` | You will see this at 11pm on a deadline | anything else |

Format used throughout this course: `w<week>d<day>: what changed, and anything notable`.

### Gotchas

1. **Saving is not committing.** `Cmd+S` is your disk. Commit is the repo.
2. **Committing is not pushing.** Day 3.
3. **Never commit `.env`.** It is already in `.gitignore`, which is a list of files git must ignore.
   Open `.gitignore` and read it now, so you know what is protected.
4. **If a file you expect is not in Source Control**, it is probably matched by `.gitignore`. That is
   usually deliberate. `my-answers/` is ignored on purpose, so your log stays private to your clone.
   If you want it committed, remove that line from `.gitignore` and say so in the commit message.

Full reference, when you want it: [GitHub foundations](../../docs/12-github-foundations.md).

---

## 0:10 to 1:00, Concepts

### A table is not a spreadsheet

You already know what a grid of rows and columns is. Here is what is actually different, and all 4
differences will bite you this week.

**1. Columns have types, and the type is enforced.**

In Excel, one column can hold `3000`, `$3,000`, `3000 ` with a trailing space, and `three thousand`.
The sheet does not care. In a database, `price` is declared as an `integer`, and that is all it can
ever hold. Try to put text in it and the database refuses the row rather than storing something
useless.

This feels restrictive for a week and then you realise it is the reason you can trust a database and
cannot fully trust a spreadsheet.

**2. Rows have no number and no order.**

An Excel sheet has rows 1, 2, 3. You can say "row 7". A database table has none of that. There is no
row 7, no first row, and no hidden order you can rely on. If you do not say what order you want, the
database hands rows back in whatever order was convenient, and that order can genuinely differ
between two runs of the same query.

This is not a flaw. It is what lets the database split work across 8 processors and 40 million rows.
But it means **if order matters, you must ask for it. Every time.**

**3. There is no cell reference.**

Nothing in SQL corresponds to `B7`. You never point at a single cell. You describe rows ("the Active
ones, in Kendall, with 3 or more bedrooms") and columns ("id, price, bedrooms"), and you get back
whatever matches. You might get 0 rows. You might get 400. That is normal.

**4. You cannot see the data while you work.**

This is the hardest adjustment and it only lasts a few days. In Excel you look at the data and reason
about what you see. In SQL you write a description, run it, and look at the result. Checking is a
query. Counting is a query. "Let me just have a look" is a query.

### The 4 tables you are working with

Open the Supabase **Table Editor** once, just to look, then close it and never go back. Everything
from here is the SQL editor.

| Table | Rows | One row is |
| --- | --- | --- |
| `rental_listings` | 400 | A whole home for rent, from RentCast |
| `neighborhoods` | 12 | A Cove-mapped neighborhood with editorial scores |
| `rentcast_pulls` | 3 | One pull from the RentCast API, and how much quota it burned |
| `quiz_responses` | 260 | One quiz submission, finished or abandoned |

Plus 2 **views**, which you will meet properly on day 5. For now: a view is a saved query that
behaves like a table.

| View | Rows | What it is |
| --- | --- | --- |
| `homes_for_rent` | 364 | Active listings only, public columns only |
| `neighborhood_stats` | 12 | Counts and medians per neighborhood |

### `select` and `from`, the 2 words you cannot avoid

Every query you will ever write starts with these.

```sql
select id, city, price
from rental_listings;
```

Read it as 2 instructions: **`from`** says which table to look in, **`select`** says which columns to
hand back. The semicolon ends the statement.

The result is a new table that exists only for as long as it takes to show you. It has 400 rows,
because you did not say otherwise, and 3 columns, because you asked for 3.

### `select *` and why you should distrust it

The `*` means every column.

```sql
select * from rental_listings;
```

Use it to explore a table you have never seen. **Never** use it in anything you save, share, or build
on. Three reasons:

1. You get 22 columns when you needed 3, which makes the result unreadable.
2. It includes the `raw` column, which holds the entire RentCast payload as JSON. On a wide screen
   that is one unreadable row.
3. The real problem: it breaks silently. If someone adds a column next month, every `select *` query
   starts returning something different. A query that names its columns keeps working, forever.

So: `select *` to look, named columns to do anything.

### The LIMIT habit, and why it starts today

```sql
select * from rental_listings limit 10;
```

`limit 10` means "stop after 10 rows". Get into the habit of putting a `limit` on every exploratory
query from your first day. With 400 rows it does not matter. The first time you run an unlimited
query against 40 million rows on a shared database, it matters a great deal, and you will not get a
warning first.

### Renaming a column in the output, with `as`

```sql
select
    id          as listing_id,
    price       as monthly_rent,
    bedrooms    as beds
from rental_listings
limit 5;
```

`as` renames the column **in the result only**. It changes nothing in the database. Use it to make
output readable to whoever asked, and to name calculated columns, which you will need in about 10
minutes.

Quoting rule: if your alias has a space or a capital letter you want kept, it needs double quotes:
`as "Monthly rent"`. Single quotes mean a text value and will give you a confusing error. Easiest
habit is `snake_case` aliases, no quotes, ever.

### Doing arithmetic in `select`

A `select` column does not have to be a column. It can be a calculation.

```sql
select
    id,
    price,
    bedrooms,
    price / bedrooms    as per_room_wrong
from rental_listings
limit 5;
```

That query runs and it is **wrong**, in a way that is the single most common silent error for people
coming from Excel.

**Gotcha 1: integer division truncates.** `price` is an `integer` and `bedrooms` is an `integer`, so
Postgres does integer arithmetic and throws away the remainder. 4,175 divided by 3 gives you 1,391,
not 1,391.67. No warning, no error, just a slightly wrong number everywhere.

The fix is to make one side a decimal:

```sql
select
    id,
    price,
    bedrooms,
    round(price::numeric / bedrooms, 0)  as per_room
from rental_listings
limit 5;
```

`::numeric` is a **cast**: it converts the value to a decimal type for this calculation. Now the
division is decimal division and `round(..., 0)` gives you a sensible whole number at the end.

**Gotcha 2: dividing by zero stops the query.** A studio has `bedrooms = 0`. Integer or decimal, you
get:

```
ERROR: division by zero
```

The whole query fails, not just that row. The guard is `nullif`:

```sql
round(price::numeric / nullif(bedrooms, 0), 0) as per_room
```

`nullif(bedrooms, 0)` means "give me `bedrooms`, unless it is 0, in which case give me NULL". And
dividing by NULL gives NULL, which is a result, not an error. One row shows blank, the other 399
compute, and nothing crashes.

That expression, exactly as written, is in Cove's production view. Now you know why every piece of it
is there.

### `order by`

```sql
select id, city, bedrooms, price
from rental_listings
order by price desc
limit 5;
```

| id | city | bedrooms | price |
| --- | --- | --- | --- |
| RC-00168 | Coral Gables | 6 | 7375 |
| RC-00296 | Brickell | 6 | 7150 |
| RC-00329 | Key Biscayne | 5 | 7025 |
| RC-00357 | Coral Gables | 5 | 6825 |
| RC-00335 | South Miami | 6 | 6775 |

That is this morning's question, answered.

- `asc` is smallest first and is the default. `desc` is largest first.
- Sort by several columns: `order by bedrooms desc, price asc` sorts by bedrooms, then breaks ties by
  price.
- You **can** sort by an alias you created in `select` (`order by per_room desc`). You will see on day
  2 why that works in `order by` but not in `where`.

**Gotcha 3: NULLs sort to the end on `asc` and to the front on `desc`.** That is Postgres's default
and it means your "highest first" list can open with a run of blanks. Say what you want explicitly:

```sql
order by price desc nulls last
```

**Gotcha 4: sorting by position is a trap.** `order by 4 desc` means "the 4th column in the select
list". It works until someone inserts a column, and then your query silently sorts by the wrong
thing. Always name the column.

### `limit` and `offset`, which is how paging works

```sql
select id, price from rental_listings order by price asc limit 3;
```

| id | price |
| --- | --- |
| RC-00017 | 1675 |
| RC-00341 | 1700 |
| RC-00295 | 1725 |

`offset` skips rows before it starts counting:

```sql
select id, price from rental_listings order by price asc limit 3 offset 3;
```

That gives you rows 4, 5 and 6. This is exactly how the **Show more homes** button on Cove's `/homes`
page works: page 1 is `limit 24 offset 0`, page 2 is `limit 24 offset 24`.

**Gotcha 5: `limit` without `order by` is meaningless.** "Give me 10 rows, any 10, in no particular
order" is almost never the question you were asked. If you want the top 10 of anything, you need an
`order by`, and if you want paging to be stable between pages you need an `order by` that cannot tie.
This is why Cove orders by `listed_date desc` and the `/homes` paging is reliable.

### `distinct`

```sql
select distinct property_type from rental_listings;
```

| property_type |
| --- |
| House |
| Townhome |
| Villa |

This is Excel's Remove Duplicates, and it is how you find out what values a column actually contains.
It is the first thing to run against any text column in an unfamiliar table, because it tells you the
vocabulary. Cove's constraint only allows those 3 values, so this query is also how you verify that a
constraint is doing its job.

To count the distinct values rather than list them:

```sql
select
    count(distinct city)            as cities,
    count(distinct listing_office)  as offices,
    count(distinct property_type)   as property_types
from rental_listings;
```

| cities | offices | property_types |
| --- | --- | --- |
| 18 | 10 | 3 |

### Comments

```sql
-- Two dashes make the rest of the line a comment.

/* This form
   spans lines. */
```

Comment the **why**, never the what. `-- excludes untagged homes, so this is not all 400` earns its
place. `-- select from listings` does not.

### The clause execution order, which explains 3 errors you will hit tomorrow

You write a query in this order:

```
select  ...  from  ...  where  ...  group by  ...  having  ...  order by  ...  limit ...
```

The database runs it in roughly **this** order:

```
from  ->  where  ->  group by  ->  having  ->  select  ->  order by  ->  limit
```

`select` is almost last. Hold on to that. It is the answer to "why can I use my alias in `order by`
but not in `where`" and to "why does `where count(*) > 5` error". Day 2 and day 3 cash this in.

> **Build your first artifact now.** Open the Claude panel and make the "How a query runs" page from
> [docs/11-artifacts-as-living-explainers.md](../../docs/11-artifacts-as-living-explainers.md). Type
> your own understanding of that execution order first, in your own words, wrong bits and all, then
> ask for the page. You will update it 3 more times this week.

---

## 1:00 to 1:45, Walk through

Run each of these in the Supabase SQL editor, in order. Read the output before moving on. Predict the
answer before you click **Run**, and when you are wrong, stop and work out why.

**1. What is in here?**

```sql
select * from rental_listings limit 5;
```

22 columns. Scroll right. Find `raw` and notice it is an entire JSON document in one cell. That is why
`select *` is for looking, not for using.

**2. How many rows, really?**

```sql
select count(*) from rental_listings;
```

400. Note that the editor only *displays* 100 rows at a time. The count is the truth, the scroll is
not. Never report a number you got by scrolling.

**3. Narrow it to something readable.**

```sql
select id, city, property_type, bedrooms, price
from rental_listings
limit 10;
```

**4. Add the derived column, wrongly.**

```sql
select id, price, bedrooms, price / bedrooms as per_room
from rental_listings
order by id
limit 5;
```

Look at `RC-00001`: price 4,175, bedrooms 3, and `per_room` shows 1,391. Get a calculator:
4,175 / 3 = 1,391.67. You just lost 67 cents per room on every 3 bedroom home in the database.

**5. Fix it.**

```sql
select
    id,
    price,
    bedrooms,
    round(price::numeric / nullif(bedrooms, 0), 0)  as per_room
from rental_listings
order by id
limit 5;
```

Now `RC-00001` reads 1,392.

**6. Answer the owner's question.**

```sql
select id, city, bedrooms, price
from rental_listings
order by price desc
limit 5;
```

**7. Now answer it honestly.**

```sql
select id, city, bedrooms, price, status
from rental_listings
order by price desc
limit 8;
```

Look at the `status` column. Some of those homes are `Inactive`, meaning they are no longer listed.
Did the owner want them? Almost certainly not. The correct answer to the 9am message is the top 5 of
the **364 Active** homes, and the sentence you send back says so.

This is the whole job in one query. The SQL was easy. Knowing that `status` existed and mattered is
what you are being paid for.

**8. See the extremes.**

```sql
select min(price) as cheapest, max(price) as dearest
from rental_listings;
```

1,675 and 7,375. Keep those in your head: they are your sanity check for the rest of the course. Any
"median rent" answer outside that range is a bug in your query, not a finding.

---

## 1:45 to 2:40, Your turn

Open `week-01-sql-foundations/exercises/day-01.sql`. Write your answers underneath each question, in
the Supabase editor, and save the file in VS Code as you go.

Each question states the exact expected answer so you can check yourself immediately.

1. List every distinct `city`, alphabetically. **18 rows, first is `Aventura`.**
2. Return the `id`, `formatted_address` and `price` of the 3 cheapest listings, cheapest first.
   **`RC-00017` at 1,675, then `RC-00341`, then `RC-00295`.**
3. Return `id`, `bedrooms`, `bathrooms` and `price` for the 10 homes with the most bedrooms, breaking
   ties by price descending. **First row is `RC-00168`, 6 beds, 7,375.**
4. Add a column called `annual_rent` that is the yearly cost of each home, and show the 5 highest.
   **Top value is 88,500.**
5. Add a correctly-calculated `per_room` column, and return the 5 homes with the **lowest** price per
   room. Guard the division. **The cheapest room is 905.**
6. How many distinct `listing_office` values are there, and how many distinct `zip_code` values?
   **10 offices and 199 zip codes.**
7. Using `limit` and `offset`, return rows 11 to 20 of all listings ordered by `listed_date`
   descending. Then explain in a comment why this result could be unreliable as a "page 2", and what
   you would add to make it stable.

---

## 2:40 to 2:55, Check yourself

Open `week-01-sql-foundations/solutions/day-01.sql`. Compare. The query does not have to match mine,
only the answer and the reasoning.

### Common mistakes

| What you did | What you saw | Why |
| --- | --- | --- |
| `select price / bedrooms` | A number ending in a round figure, always | Integer division truncated the remainder. Cast with `::numeric` |
| Left out `nullif` | `ERROR: division by zero` | A home with 0 bedrooms. The error kills the whole query, not one row |
| `order by price desc` with no `nulls last` | Blank rows at the top | Postgres sorts NULL first on `desc` |
| `limit 5` with no `order by` | 5 rows that are not the top 5 | A table has no order. You asked for any 5 |
| `as 'Monthly rent'` | `ERROR: syntax error at or near "'Monthly rent'"` | Single quotes are for text values. Aliases use double quotes, or no quotes |
| `order by 4 desc` | The right answer, this time | It breaks the moment a column is inserted. Name the column |
| Reported 100 rows | Wrong by 300 | The editor pages at 100. `count(*)` is the answer |
| Answered with all 400 | 36 homes that are not for rent | `status` is `Active` or `Inactive`. The question was about listed homes |

### Gotcha review

Say these out loud before you close the lesson. If you cannot, reread the relevant section.

1. Why does `price / bedrooms` give the wrong answer?
2. What does `nullif(bedrooms, 0)` do, and what breaks without it?
3. What order does a table have, if you do not write `order by`?
4. Why is `select *` fine for exploring and wrong for anything you keep?
5. Why is `limit 10` without `order by` almost never what was asked?
6. Our table has 400 rows and the view has 364. Which is "the homes we have listed"?

---

## 2:55 to 3:00, Done when

- [ ] All 7 exercises written by me, with answers matching the stated numbers
- [ ] I can write a `select` with named columns, a calculation, `order by` and `limit` without
      looking at this file
- [ ] I can explain why `price / bedrooms` is wrong, in one sentence
- [ ] The "How a query runs" artifact exists and shows the 7 stages in execution order
- [ ] `Confidence` set on the card, `Actual` hours filled in
- [ ] 3 lines in `my-answers/log.md`

**Move the card to Review, then Done.**

### Tomorrow

Filtering. `where`, and the 6 ways NULL will quietly change your answer. It is the most important
lesson in week 1 and the one that separates analysts who are trusted from analysts who are checked.

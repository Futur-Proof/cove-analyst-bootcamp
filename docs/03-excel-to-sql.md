# Excel to SQL, translated

Read this twice before week 1 day 1, and keep it open for the whole of week 1. Everything you
already know has a name in SQL. You are not starting from zero, you are starting from a different
notation.

## The one mental shift

In Excel you think about **cells**. You point at `B7`, you fill a formula down a column, and you can
see every value at once.

In SQL you think about **sets of rows**. You never point at one cell. You write a description of the
rows you want, and the database figures out how to get them. You do not see the data while you work,
which feels like flying blind for about 3 days and then feels like freedom.

The practical consequence: in Excel the unit of work is a formula applied to a cell. In SQL the unit
of work is a **query applied to a table**, and it applies to all 400 rows at once, whether there are
400 or 7,199 or 40 million.

| Excel idea | SQL idea | Note |
| --- | --- | --- |
| Worksheet | Table | A table has typed columns. A sheet does not, which is why sheets rot |
| Row | Row | Same thing. In SQL a row has no number and no fixed position |
| Column header | Column name | Fixed, typed, and part of the schema |
| Cell | A column value in a specific row | You never address it directly |
| Workbook | Database (or schema) | A container of tables |
| Range `A1:D400` | Nothing. There is no range | Rows have no order until you ask for one |

## The translation table

| In Excel you | In SQL you write | Lesson |
| --- | --- | --- |
| Open a sheet and look at it | `select * from rental_listings limit 20;` | W1 D1 |
| Hide columns you do not need | `select id, price, bedrooms from ...` | W1 D1 |
| Sort A to Z | `order by city asc` | W1 D1 |
| Sort largest first | `order by price desc` | W1 D1 |
| Filter dropdown, one value | `where hood = 'kendall'` | W1 D2 |
| Filter, several values | `where hood in ('kendall', 'mimo')` | W1 D2 |
| Filter, number range | `where price between 3000 and 4000` | W1 D2 |
| Filter, "contains" | `where formatted_address ilike '%terrace%'` | W1 D2 |
| Filter, blanks | `where hood is null` | W1 D2 |
| Filter, not blank | `where hood is not null` | W1 D2 |
| Two filters at once | `where price < 4000 and bedrooms >= 3` | W1 D2 |
| Either filter | `where hood = 'mimo' or hood = 'kendall'` | W1 D2 |
| `=COUNTA(A:A)` | `select count(*) from ...` | W1 D3 |
| `=COUNT(B:B)` on a column with blanks | `select count(hood) from ...` | W1 D3 |
| `=SUM(C:C)` | `select sum(price) from ...` | W1 D3 |
| `=AVERAGE(C:C)` | `select avg(price) from ...` | W1 D3 |
| `=MEDIAN(C:C)` | `percentile_cont(0.5) within group (order by price)` | W2 D2 |
| `=MIN`, `=MAX` | `min(price)`, `max(price)` | W1 D3 |
| `=COUNTIF(A:A,"House")` | `count(*) filter (where property_type = 'House')` | W1 D3 |
| `=SUMIF`, `=AVERAGEIF` | `sum(...) filter (where ...)`, same shape | W1 D3 |
| `=COUNTIFS` with 3 conditions | one `filter (where a and b and c)` | W1 D3 |
| PivotTable, 1 row field, 1 value field | `group by` plus an aggregate | W1 D3 |
| PivotTable with a value filter | `having` | W1 D3 |
| Remove Duplicates | `select distinct ...` | W1 D3 |
| `=VLOOKUP(A2, other!A:D, 4, FALSE)` | `left join` on a key | W1 D4 |
| `=INDEX/=MATCH` | the same `left join`. SQL does not care which side the key is on | W1 D4 |
| `=IFERROR(VLOOKUP(...), "")` | `left join` returning NULL, then `coalesce(...)` | W1 D4 |
| A lookup that found nothing, showing `#N/A` | a `left join` producing NULL | W1 D4 |
| A helper column with a formula | a column in your `select`, or a CTE | W1 D5 |
| A second sheet of intermediate results | a CTE (`with step1 as (...)`) or a temp table | W1 D5 |
| `=IF(C2>4000,"high","low")` | `case when price > 4000 then 'high' else 'low' end` | W1 D5 |
| `=RANK(C2, C:C)` | `rank() over (order by price desc)` | W2 D1 |
| Rank within each group | `rank() over (partition by hood order by price desc)` | W2 D1 |
| A running total column | `sum(price) over (order by listed_date)` | W2 D1 |
| A 7 day moving average | `avg(x) over (order by d rows between 6 preceding and current row)` | W2 D3 |
| Comparing a row to the previous row | `lag(price) over (order by listed_date)` | W2 D1 |
| `=TODAY()-E2` | `current_date - listed_date` | W2 D3 |
| `=EOMONTH`, grouping by month | `date_trunc('month', listed_date)` | W2 D3 |
| `=TEXT(E2,"yyyy-mm")` for a pivot | `to_char(listed_date, 'YYYY-MM')` | W2 D3 |
| Freeze panes, filters, format painter | Nothing. Formatting is not data | n/a |

## The 6 things that will trip you up, specifically

### 1. There is no row order

An Excel sheet has rows 1 to 400 in a fixed order. A SQL table has no order at all. If you do not
write `order by`, the database may hand you rows in any order, and that order can change between
runs for the same query. This is not a bug and there is no hidden row number to rely on.

If order matters, say so. Every time.

### 2. Blank in Excel is not NULL in SQL

In Excel a blank cell is a bit of everything: it is 0 in `SUM`, it is "" in text, and `=A1=""` is
TRUE. SQL has one specific thing called `NULL`, and it means **unknown**, not zero and not empty.

The consequences are strict and they catch everyone:

- `NULL = NULL` is not true. It is NULL. Two unknowns are not known to be equal.
- `where hood = 'kendall'` excludes NULL rows, which you probably wanted.
- `where hood != 'kendall'` **also** excludes NULL rows, which you almost certainly did not want.
  283 of our 400 homes vanish.
- `count(*)` counts rows. `count(hood)` counts rows where `hood` is not NULL. In our sandbox that is
  400 versus 117.
- `sum`, `avg`, `min` and `max` all silently skip NULLs. `avg` divides by the count of non-null
  values, not the row count, which quietly changes your denominator.

Week 1 day 2 is mostly about this. It is the single biggest source of wrong numbers in analytics.

### 3. A lookup can multiply your rows

`VLOOKUP` returns one value, always. The result has the same number of rows you started with.

A SQL join does not promise that. If a row on the left matches 3 rows on the right, you get 3 rows
out. This is correct behaviour and it is how people accidentally report 528 homes when there are 364.

**The habit that saves you:** before every join, ask "is the key unique on the right side?" If you
cannot answer, check:

```sql
select hood, count(*) from neighborhoods group by hood having count(*) > 1;
```

Zero rows back means the key is unique and the join cannot multiply. One row back means you are
about to double-count.

### 4. Types are real and they are enforced

Excel will let a column hold `3000`, `$3,000`, `3000 `, and `three thousand`. SQL will not. `price`
is an `integer`, so `'3000'` the text and `3000` the number are different things, and some operations
on the wrong type simply fail.

Two specific traps:

- **Integer division truncates.** `select 4100 / 3;` gives `1366`, not `1366.67`. You lose the
  remainder silently. Cast one side first: `4100::numeric / 3`.
- **Text sorts like text.** `'10' < '9'` is true, because `1` comes before `9`. If a numeric thing is
  stored as text, every comparison is wrong in a way that looks plausible.

### 5. The order you write a query is not the order it runs

You write:

```
select ... from ... where ... group by ... having ... order by ... limit ...
```

It runs, roughly:

```
from  ->  where  ->  group by  ->  having  ->  select  ->  order by  ->  limit
```

This explains 3 confusing errors you will hit this week:

- You cannot use a `select` alias in `where`, because `where` ran before `select` existed.
- You can use a `select` alias in `order by`, because `order by` ran after.
- `where` filters individual rows and `having` filters groups, which is why
  `where count(*) > 5` is an error and `having count(*) > 5` is not.

### 6. SQL is one statement, not a sequence of steps

In Excel you build an answer in stages across helper columns and tabs, and you can see each stage. In
SQL the natural instinct is to nest, and nested queries read inside out.

The fix is CTEs. A `with` block gives each stage a name and lets you read top to bottom, exactly like
your helper tabs:

```sql
with active as (          -- tab 1: just the live homes
    select * from rental_listings where status = 'Active'
),
per_room as (             -- tab 2: add the derived column
    select id, hood, price, bedrooms,
           round(price::numeric / nullif(bedrooms, 0), 0) as per_room
    from active
)
select hood, count(*) as homes, min(per_room) as cheapest_room
from per_room
where hood is not null
group by hood
order by cheapest_room;
```

That is 3 helper tabs, one statement, no intermediate files. Week 1 day 5 is entirely this.

## What SQL will not do for you

Be clear about the trade. You give up:

- Seeing all your data while you work. You check with queries instead.
- Ad-hoc formatting, charts in the same artefact, and manual overrides.
- Typing a value directly over a wrong one. Changing data is a deliberate, logged statement.

You get:

- The same answer every time, from a query someone else can read and check.
- Work that scales from 400 rows to 40 million with no change.
- No copy-paste step, which is where most spreadsheet errors actually come from.
- A real audit trail. "Here is the query" beats "here is the workbook" in every argument you will
  ever have about a number.

# SQL style guide

Short, and enforced by review. The purpose of a style guide is that a query you wrote 6 weeks ago
reads like one you wrote this morning.

## The rules

1. **Keywords lowercase.** `select`, not `SELECT`. The nouns in a query are your tables and columns.
   Shouting the verbs makes the nouns harder to find.
2. **One clause per line.** `select`, `from`, `join`, `where`, `group by`, `having`, `order by`,
   `limit` each start a line.
3. **One column per line in `select` when there are more than 3.** Then adding a column is a 1 line
   diff, which makes a review readable.
4. **Leading commas are fine, trailing commas are fine, pick one and keep it.** This guide uses
   trailing.
5. **Always qualify columns when more than one table is in play.** `l.price`, not `price`. The day
   someone adds a `price` column to the other table, an unqualified query becomes ambiguous and your
   query breaks or, worse, silently changes meaning.
6. **Alias tables with 1 or 2 meaningful letters.** `rental_listings l`, `neighborhoods n`. Not `a`
   and `b`.
7. **CTEs instead of nested subqueries.** A `with` block reads top to bottom. A 3 deep subquery reads
   inside out, and nobody does that well, including you.
8. **Name every derived column.** `count(*) as homes`, never bare `count(*)`. An unnamed column is
   called `count` in the result and `?column?` in some tools.
9. **Explicit join type, always.** Write `inner join`, not `join`. Write `left join`, never the
   deprecated comma-join.
10. **Put the join condition in `on` and the filter in `where`.** Except when filtering the right
    side of a `left join`, which has to go in `on` and is explained in week 1 day 4.
11. **Comment the why, not the what.** `-- excludes untagged homes, so this is not the full 400` is
    useful. `-- select from listings` is not.
12. **End statements with a semicolon.** Always. The first time you paste 2 statements into one editor
    Run you will understand why.

## The shape

```sql
-- Median price per room by neighborhood, tagged homes only.
with active as (
    select
        l.id,
        l.hood,
        l.price,
        l.bedrooms,
        round(l.price::numeric / nullif(l.bedrooms, 0), 0) as per_room
    from public.rental_listings l
    where l.status = 'Active'
      and l.bedrooms >= 3
)
select
    n.name                                            as neighborhood,
    count(a.id)                                       as homes,
    percentile_cont(0.5) within group (order by a.per_room) as median_per_room
from public.neighborhoods n
left join active a on a.hood = n.slug
group by n.name
having count(a.id) >= 5          -- fewer than 5 homes is not a median worth publishing
order by median_per_room asc;
```

## Anti-patterns that will be flagged in review

| Do not | Instead |
| --- | --- |
| `select *` in anything you save or ship | Name the columns. `select *` breaks the day someone adds a column |
| `where hood != 'kendall'` when `hood` can be NULL | `where hood is distinct from 'kendall'`. Week 1 day 2 explains why |
| `count(*)` to count non-null values | `count(column)`. They are different and the difference is 283 rows in our sandbox |
| `avg(price)` for a "typical" rent | A median. Rents are right-skewed and the mean is pulled up by mansions |
| `order by 3 desc` | `order by median_per_room desc`. Positional ordering breaks when a column is inserted |
| A 4 level nested subquery | CTEs |
| `between` on a timestamp | `>= start and < end`. `between` includes the upper bound, which swallows or drops a day |
| Rounding in the middle of a calculation | Round once, at the end, in the `select` |

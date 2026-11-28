# Week 2: SQL that earns its keep

5 lessons, 3 hours each. Statistics that are honest, time logic, your Excel forecast ported, and how
the database actually executes a query.

| Day | Lesson | What it covers |
| --- | --- | --- |
| 1 | [Window functions](lessons/day-01-window-functions.md) | `over`, `partition by`, `rank`, `row_number`, `dense_rank`, `lag`, `lead`, running totals, frames |
| 2 | [Medians, percentiles and distributions](lessons/day-02-medians-and-percentiles.md) | `percentile_cont`, quartiles, `width_bucket`, right skew, and the small-group floor |
| 3 | [Dates, time on market, and a forecast in SQL](lessons/day-03-dates-and-forecasting.md) | `date_trunc`, intervals, `generate_series`, gap filling, moving averages, `regr_slope`, survivorship bias |
| 4 | [Indexes and `EXPLAIN`](lessons/day-04-indexes-and-explain.md) | `EXPLAIN ANALYZE`, scan types, `Index Cond` vs `Filter`, composite and partial indexes, the collation trap |
| 5 | [Schema design, views and row-level security](lessons/day-05-schema-views-and-rls.md) | Types, constraints, keys, views, materialized views, roles, RLS, `upsert` |

**Deliverable:** median price per room per neighborhood with a stated minimum group size, plus a
written data dictionary for `rental_listings`.

## Day 4 needs a bigger table

With 400 rows Postgres correctly ignores every index you build, so you would learn the wrong lesson.
Before day 4, run `cove/sql/05-big-table.sql` once. It creates `listings_big`: **200,000 rows, no
indexes, on purpose.**

Read the comment at the top of that file before you run it. It describes a real bug the file had in an
earlier version, where a `random()` the planner could treat as constant was folded and all 200,000
rows got the same price. No error, perfectly uniform data, and the only way to find it was checking the
distribution of data you generated yourself.

## The theme of the week

Week 1 was about getting the right answer. **Week 2 is about whether the answer is honest.**

| Day | The honesty question |
| --- | --- |
| 1 | Is this home expensive, or just large? Compare within its own group |
| 2 | Is the mean lying to you? For rent, always, and by how much |
| 3 | Is that trend real, or an artifact of which rows still exist? |
| 4 | Is the query fast, or did you hope? `EXPLAIN` settles it |
| 5 | Is "zero rows" an empty table, or security working correctly? |

## Friday

- [ ] All 5 cards in **Done**
- [ ] Board filtered for `Shaky`
- [ ] 10 log entries read back
- [ ] From memory, nothing open: the neighborhood cards query with a median, a minimum group size, a
      `left join` keeping all 12 neighborhoods, and the provenance sentence. **That is 2 weeks in one
      query.**
- [ ] The [week 2 exit check](../docs/09-assessment.md#week-2-sql-that-earns-its-keep): 40 minutes

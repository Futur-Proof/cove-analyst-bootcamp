# Week 1: SQL foundations, and GitHub

5 lessons, 3 hours each. By Friday you can open a database you have never seen, answer any question
about it, and say what your answer excludes.

GitHub is taught in a 12 to 15 minute block at the start of each day, cumulatively, in the order you
actually need it.

| Day | Lesson | SQL | GitHub |
| --- | --- | --- | --- |
| 1 | [Reading a table](lessons/day-01-reading-a-table.md) | `select`, `from`, aliases, calculated columns, `order by`, `limit`, `offset`, `distinct`, the clause execution order | Repos, forks, reading a file on github.com, your first commit |
| 2 | [Filtering, and what NULL does to every answer](lessons/day-02-filtering-and-null.md) | `where`, every operator, `and`/`or` precedence, `in`, `between`, `ilike`, and the 6 ways NULL changes an answer | Branches, and one per day |
| 3 | [Aggregates and `group by`](lessons/day-03-aggregates-and-group-by.md) | `count`, `sum`, `avg`, `min`, `max`, `group by`, `having`, `filter`, grouping with `coalesce` | Push, remotes, `origin`, reading your own diff |
| 4 | [Joins](lessons/day-04-joins.md) | `inner` vs `left`, direction, the `on` vs `where` trap, anti-joins, row multiplication | Pull requests, diffs, `Closes #7` |
| 5 | [Subqueries, CTEs and temp tables](lessons/day-05-subqueries-ctes-temp-tables.md) | Scalar and correlated subqueries, `exists`, `not exists`, `with`, temp tables, and which to use when | Issues are the board. Labels, milestones, writing one |

**Deliverable:** the neighborhood card data, produced with a 3 stage CTE and a `left join`, with every
mapped neighborhood present including the one with zero listings.

## The 2 numbers that run through the week

**117 of 400** listings carry a neighborhood tag. **283 do not.** Almost every gotcha in week 1 is
that fact showing up somewhere new:

| Day | Where it appears |
| --- | --- |
| 1 | `nullif(bedrooms, 0)`, because an unknown is not a zero |
| 2 | `hood = 'kendall'` returns 13 and `hood <> 'kendall'` returns 104, which do not sum to 400 |
| 3 | `count(*)` is 400 and `count(hood)` is 117 |
| 4 | An `inner join` returns 117 of 400 rows and nothing warns you |
| 5 | `not in (select hood ...)` can return zero rows, silently |

**Morningside** is a neighborhood with 0 listings, put in the seed on purpose. It is the only way to
learn what a `left join` is for, and what a `where` clause does to one.

## Before you start

- [ ] [Setup](../docs/00-setup.md) complete, and the sandbox returns 400 / 364 / 117 / 260
- [ ] [Your board](../docs/02-github-projects-kanban.md) created with 6 columns, 5 fields, 20 cards
- [ ] [Excel to SQL](../docs/03-excel-to-sql.md) read **twice**
- [ ] [Claude as a pair mentor](../docs/01-claude-as-pair-mentor.md) read

## Files

```
lessons/      the 5 lessons. One 3 hour sitting each
exercises/    7 to 9 questions per day, each with its exact expected answer
solutions/    open these at 2:40, not before
```

## Friday

- [ ] All 5 cards in **Done**
- [ ] Filter the board for `Confidence: Shaky`. Those are Monday's warm-up
- [ ] Read your 5 log entries back and write a paragraph on what changed
- [ ] The [week 1 exit check](../docs/09-assessment.md#week-1-sql-foundations): 30 minutes, nothing open

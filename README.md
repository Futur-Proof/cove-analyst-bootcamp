# Cove Analyst Bootcamp

A 4 week, hands-on course that takes an analyst who knows Excel and forecasting and nothing else,
and turns them into someone who writes SQL every day, writes functional Python, and ships a real
product with Claude as a pair mentor.

The product is **Cove**, a Miami housemate marketplace. Cove matches compatible housemates in real
houses, townhomes and villas, never apartments or condos. The promise is "Find a roommate who feels
like home." The course builds against Cove's real stack: a Postgres database of rental listings, a
REST API layer, a static responsive site, and a search presence that has to be earned.

**The plan and the business case live on one page:** [`docs/plan/index.html`](docs/plan/index.html).
Open it in a browser first. It is the same layout and brand system as the Cove Strategy Book.

## Who this is for

You can build a pivot table, write `VLOOKUP`, and forecast a series in Excel. You have never written
a line of SQL or Python. You have never used an IDE, git, or an API. That is the starting line, and
nothing in here assumes otherwise.

## What you will be able to do at the end

1. **SQL, proficient.** This is the priority and roughly half the course. Joins, aggregates, CTEs,
   window functions, percentiles, date logic, indexes, `EXPLAIN`, schema design, constraints, views,
   row-level security, and upserts. You will answer any question about Cove's 7,199 homes from the
   database and say out loud what the number does and does not include.
2. **Python, intermediate and functional.** Not a software engineer. Someone who can call an API,
   page through its results, reshape the data, load it into Postgres, and handle the errors that
   actually happen.
3. **Claude as a pair mentor.** Not a code vending machine. You will learn to make it explain,
   review, and quiz you, and you will learn the three situations where you must not let it write the
   code for you.
4. **Ship something.** A live feature on the Cove site, driven by your own SQL, deployed, with
   metadata and structured data that search engines can read, verified in Google Search Console.

## The 4 weeks

| Week | Focus | Days | You finish with |
| --- | --- | --- | --- |
| [1](week-01-sql-foundations/) | SQL foundations | 5 | Every Cove listing question answered with `SELECT`, `WHERE`, `GROUP BY`, `JOIN`, CTEs |
| [2](week-02-sql-deeper/) | SQL that earns its keep, and Postgres as a system | 5 | Window functions, percentiles, time on market, indexes, `EXPLAIN`, schema design, a forecast written in SQL |
| [3](week-03-python-and-apis/) | Python and APIs | 5 | A loader that pulls a paged REST API and upserts it into Postgres without creating duplicates |
| [4](week-04-cove-ship-it/) | Ship a Cove feature | 5 | Live neighborhood cards, responsive, indexed by Google, with a data dictionary behind them |

Each day is one lesson file, 60 to 90 minutes of reading and 2 to 4 hours of work. Five days a week,
20 lessons, 20 Kanban cards.

## Read these before day 1

| Doc | Why |
| --- | --- |
| [Setup](docs/00-setup.md) | VS Code, Python, Postgres client, git, the GitHub CLI, your Supabase access |
| [Claude as a pair mentor](docs/01-claude-as-pair-mentor.md) | How to prompt it, how to make it teach instead of answer, and when to close it |
| [GitHub Projects as your Kanban](docs/02-github-projects-kanban.md) | The board, the fields, the issue conventions, and the `gh` commands |
| [Excel to SQL](docs/03-excel-to-sql.md) | Your pivot tables and lookups, translated. Read this one twice |
| [Excel to Python](docs/04-excel-to-python.md) | Your formulas and fill-downs, translated |

Reference material you will come back to: the [SQL style guide](docs/05-sql-style-guide.md), the
[SEO and Search Console guide](docs/06-seo-and-search-console.md), the
[responsive UX guide](docs/07-responsive-ux.md), the [glossary](docs/08-glossary.md), and the
[exit rubric](docs/09-assessment.md).

## How a day works

Every lesson has the same six parts, in the same order:

1. **Why this matters at Cove.** The real question someone will ask you.
2. **Concepts.** Explained from zero. No term is used before it is defined.
3. **Walk through.** Code you read and run, with the output shown.
4. **Your turn.** Exercises in `exercises/`. Solutions in `solutions/`, which you open last.
5. **Ask Claude.** Three prompts that make it teach rather than hand you the answer.
6. **Done when.** A checklist. Move the Kanban card when every box is ticked.

## The sandbox database

You do not need Cove's production credentials to take this course. `cove/sql/` builds a local
Postgres copy of the real schema with 400 synthetic listings shaped like the real 7,199.

```bash
createdb cove_local
psql cove_local -f cove/sql/00-schema.sql
psql cove_local -f cove/sql/01-seed.sql
psql cove_local -f cove/sql/02-views.sql
psql cove_local -f cove/sql/03-indexes.sql
psql cove_local -f cove/sql/04-roles-and-rls.sql
psql cove_local -c "select count(*) from public.homes_for_rent;"
```

Every exercise in all 4 weeks runs against this. Nothing you do here can touch production data.

## Ground rules

1. **You write the code.** Claude explains, reviews, and quizzes. It does not type your exercises.
   The moment it does, the week is wasted.
2. **Numbers get a provenance sentence.** Every figure you report names its source, its freshness,
   and what it excludes. "3,475" is not an answer. "Median monthly rent is $3,475 across all 7,199
   RentCast homes pulled in November 2026, which excludes any home without a listed price" is.
3. **Nothing ships from a dirty tree.** Commit, then deploy. Never the other way around.
4. **Secrets stay out of the repo.** API keys live in `.env`, which is git-ignored. A publishable key
   in the browser is fine. A secret key in the browser is an incident.

## License

MIT. See [LICENSE](LICENSE).

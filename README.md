# Cove Analyst Bootcamp

**A 4 week, 60 hour course that takes an analyst who knows Excel and forecasting, and nothing else,
and turns them into someone who writes SQL every day, writes functional Python, and ships a real
feature on a real product.**

The product is **Cove**, a Miami housemate marketplace. Cove matches compatible housemates in real
houses, townhomes and villas, never apartments or condos. The promise is "Find a roommate who feels
like home." You learn against Cove's actual stack: a Postgres database of rental listings, a REST API
layer, a static responsive site, and a search presence that has to be earned.

**20 lessons. 3 hours each. 5 days a week. Written to be worked alone.** Every concept is explained
from zero, every example prints its output, and every exercise states its exact expected answer, so
you always know whether you got it right without asking anyone.

---

## Never used GitHub before? Start here.

You are on a GitHub page right now. It is a website that stores projects and their entire history. If
the layout is unfamiliar, these 5 things are all you need to know today:

1. **This page is the README.** It is the file GitHub shows first when anyone opens a project. It is
   the front door and the map.
2. **The file list is above this text.** Click a folder to go in, click a file to read it. Click the
   back arrow or the project name at the top to come back.
3. **Everything in this course is a plain text file you can read in the browser.** Nothing is hidden.
   Click [`docs/00-setup.md`](docs/00-setup.md) right now to see what a lesson page looks like.
4. **Blue text is a link.** Every link on this page goes somewhere in this project.
5. **You will make your own copy** (a "fork") in setup, so your work is yours and you cannot break
   anything here.

**Your first 3 clicks, in order:**

| Step | Click this | Time |
| --- | --- | --- |
| 1 | **[Setup](docs/00-setup.md)** — install VS Code, make your copy, build the practice database | 90 min |
| 2 | **[Your Kanban board](docs/02-github-projects-kanban.md)** — create the board and the 20 cards | 15 min |
| 3 | **[Week 1, Day 1](week-01-sql-foundations/lessons/day-01-reading-a-table.md)** — your first lesson | 3 hours |

**You will not need to type a single terminal command.** Everything runs in a browser tab or a button
inside VS Code. The GitHub vocabulary is taught a piece at a time inside the week 1 lessons, in the
order you actually need it, and the full reference is
[GitHub foundations](docs/12-github-foundations.md).

---

## The plan and the business case

**[Open the plan page](https://futur-proof.github.io/cove-analyst-bootcamp/plan/)** — the whole 4 weeks
and the Cove business on one page, in Cove's own brand system. Read it before day 1 so you know what
you are building and why anyone cares. (Source: [`docs/plan/index.html`](docs/plan/index.html).)

---

## Who this is for

You can build a pivot table, write `VLOOKUP`, and forecast a series in Excel. You have never written
a line of SQL or Python. You have never used an IDE, git, or an API. That is the starting line, and
nothing in here assumes otherwise.

## What you can do at the end

1. **SQL, proficient.** The priority, and roughly half the course. Filtering, joins, aggregates,
   subqueries, CTEs, temp tables, window functions, percentiles, date logic, indexes, `EXPLAIN`,
   schema design, constraints, views, row-level security and upserts. You will answer any question
   about Cove's homes from the database and say out loud what the number does and does not include.
2. **Python, intermediate and functional.** Not a software engineer. Someone who can call an API, page
   through its results, reshape the data, load it into Postgres, and handle the errors that actually
   happen.
3. **Claude as a pair mentor.** Not a code vending machine. You will make it explain, review and quiz
   you, and you will learn the 3 situations where you must close the chat.
4. **Ship something.** A live feature on the Cove site, driven by your own SQL, deployed, with
   metadata and structured data that search engines can read, verified in Google Search Console.
5. **6 explainer pages you built and kept updating**, which are the evidence that the 4 weeks
   happened.

---

## The itinerary

Each row is one 3 hour lesson. Click any day to read it, including before you start.

### Week 1: SQL foundations, and GitHub

Reading a database, filtering it honestly, and building an answer in stages. GitHub is taught in a
12 to 15 minute block at the start of each day, cumulatively.

| Day | Lesson | SQL you learn | GitHub you learn |
| --- | --- | --- | --- |
| 1 | [Reading a table](week-01-sql-foundations/lessons/day-01-reading-a-table.md) | `select`, `from`, aliases, calculated columns, `order by`, `limit`, `offset`, `distinct`, the clause execution order | Repos, forks, reading a file on github.com, your first commit |
| 2 | [Filtering, and what NULL does to every answer](week-01-sql-foundations/lessons/day-02-filtering-and-null.md) | `where`, all the operators, `and`/`or` precedence, `in`, `between`, `like`/`ilike`, and the 6 ways NULL changes a result | Branches, and one branch per day |
| 3 | [Aggregates and `group by`](week-01-sql-foundations/lessons/day-03-aggregates-and-group-by.md) | `count`, `sum`, `avg`, `min`, `max`, `group by`, `having`, `filter`, `coalesce` grouping | Push, `origin`, remotes, reading your own diff |
| 4 | [Joins](week-01-sql-foundations/lessons/day-04-joins.md) | `inner` vs `left`, join direction, the `on` vs `where` trap, anti-joins, row multiplication | Pull requests, diffs, `Closes #7` |
| 5 | [Subqueries, CTEs and temp tables](week-01-sql-foundations/lessons/day-05-subqueries-ctes-temp-tables.md) | Scalar and correlated subqueries, `exists`, `not exists`, `with`, temp tables, and which to use when | Issues are the board. Labels, milestones, writing an issue |

**Week 1 deliverable:** the neighborhood card data, produced with a 3 stage CTE and a `left join`,
with every mapped neighborhood present including the one with zero listings.

### Week 2: SQL that earns its keep

Statistics that are honest, time logic, your Excel forecast ported to SQL, and how the database
actually executes your query.

| Day | Lesson | What you learn |
| --- | --- | --- |
| 1 | [Window functions](week-02-sql-deeper/lessons/day-01-window-functions.md) | `over`, `partition by`, `rank`, `row_number`, `dense_rank`, `lag`, `lead`, running totals, and why a window is not a `group by` |
| 2 | [Medians, percentiles and distributions](week-02-sql-deeper/lessons/day-02-medians-and-percentiles.md) | `percentile_cont`, `percentile_disc`, quartiles, `width_bucket`, why rent is right-skewed and the average lies |
| 3 | [Dates, time on market, and a forecast in SQL](week-02-sql-deeper/lessons/day-03-dates-and-forecasting.md) | `date_trunc`, intervals, generating a date series, gap filling, moving averages, a trend line, and the limits of a 60 day history |
| 4 | [Indexes and `EXPLAIN`](week-02-sql-deeper/lessons/day-04-indexes-and-explain.md) | `EXPLAIN ANALYZE`, seq scan vs index scan, composite and partial indexes, why a leading wildcard kills an index, and how to prove a fix |
| 5 | [Schema design, views and row-level security](week-02-sql-deeper/lessons/day-05-schema-views-and-rls.md) | Types, `not null`, check constraints, foreign keys, primary keys, views, materialized views, roles, RLS, and `upsert` |

**Week 2 deliverable:** median price per room per neighborhood, with confidence about small groups,
plus a written data dictionary for `rental_listings`.

### Week 3: Python and APIs

Enough Python to be dangerous in the right way, and the full path from a third-party API to a row in
your database.

| Day | Lesson | What you learn |
| --- | --- | --- |
| 1 | [Python for people who know Excel](week-03-python-and-apis/lessons/day-01-python-fundamentals.md) | Variables, types, strings, numbers, `None`, indentation, `if`, comparison, f-strings, and running a file in VS Code |
| 2 | [Lists, dicts, loops and functions](week-03-python-and-apis/lessons/day-02-data-structures-and-functions.md) | Lists, dicts, `for`, list comprehensions, functions, `try`/`except`, reading and writing JSON |
| 3 | [APIs: requests, status codes, pagination](week-03-python-and-apis/lessons/day-03-apis-and-pagination.md) | HTTP, endpoints, methods, headers, keys, the status codes that matter, paging, retries, 429s and quota arithmetic |
| 4 | [pandas, and SQL versus pandas](week-03-python-and-apis/lessons/day-04-pandas-and-reshaping.md) | DataFrames, filtering, `groupby`, `merge`, when pandas is right and when it is the wrong tool for a thing SQL does better |
| 5 | [The loader: upsert, idempotency, logging](week-03-python-and-apis/lessons/day-05-the-loader.md) | Writing to Postgres from Python, `on conflict do update`, making a job safe to re-run, logging a pull, and secrets in `.env` |

**Week 3 deliverable:** a loader that pulls a paged API and upserts it into Postgres, safe to run
twice, with a row written to the pull log.

### Week 4: Ship a Cove feature

A spec, a phased build, a responsive page, metadata that search engines read, and proof that Google
can see it.

| Day | Lesson | What you learn |
| --- | --- | --- |
| 1 | [Responsive UX, and writing the spec](week-04-cove-ship-it/lessons/day-01-responsive-ux-and-the-spec.md) | Mobile first, fluid type, grid and flex, breakpoints, touch targets, contrast, and turning a vague ask into a phased spec |
| 2 | [Build the neighborhood cards](week-04-cove-ship-it/lessons/day-02-build-the-cards.md) | Fetching from a REST API in the browser, rendering, loading and empty states, and the responsive card grid |
| 3 | [SEO: metadata, structured data, sitemap](week-04-cove-ship-it/lessons/day-03-seo-and-metadata.md) | Crawl, index and rank; `title`, description, canonical, Open Graph, JSON-LD, `robots.txt`, and generating a sitemap from the database |
| 4 | [Google Search Console](week-04-cove-ship-it/lessons/day-04-search-console.md) | Verifying a property, submitting a sitemap, URL Inspection, the 4 reports, every exclusion reason, and how to ask Claude for metadata properly |
| 5 | [Deploy, document, and the final artifact](week-04-cove-ship-it/lessons/day-05-deploy-and-handover.md) | Shipping from a clean tree, the data dictionary, the provenance page, reading your own log back, and the capstone |

**Week 4 deliverable:** live neighborhood cards, responsive, indexed, with a data dictionary and a
provenance page behind every number on them.

---

## How a day works

Every lesson is the same 3 hours, in the same order. Full detail in
[the lesson format](docs/LESSON-FORMAT.md).

| Time | Block |
| --- | --- |
| 0:00 to 0:15 | **GitHub block** (week 1 only), then **Why this matters at Cove** |
| 0:15 to 1:00 | **Concepts.** Every idea from zero, with output shown |
| 1:00 to 1:45 | **Walk through.** Code you run, with the exact expected output |
| 1:45 to 2:40 | **Your turn.** 7 to 9 exercises, each with its expected answer |
| 2:40 to 2:55 | **Check yourself.** Solutions, plus a common mistakes table and a gotcha review |
| 2:55 to 3:00 | **Done when.** Tick the checklist, move the card, write 3 lines in your log |

---

## Read these before day 1

| Doc | Why | Read when |
| --- | --- | --- |
| **[Setup](docs/00-setup.md)** | VS Code, your copy of the course, the practice database, Python | First |
| **[Your Kanban board](docs/02-github-projects-kanban.md)** | The board, the 6 columns, the 5 fields, the 20 cards | Second |
| **[Excel to SQL](docs/03-excel-to-sql.md)** | Every pivot and lookup you know, translated. **Read this twice** | Third |
| **[Claude as a pair mentor](docs/01-claude-as-pair-mentor.md)** | How to make it teach instead of answer, and when to close it | Third |
| **[AI coding fundamentals](docs/10-ai-coding-fundamentals.md)** | Context, sessions, permissions, steering, planning. Adapted from Matt Pocock's AI Coding Crash Course | Before week 1 |
| **[Artifacts as living explainers](docs/11-artifacts-as-living-explainers.md)** | The 6 pages you build and keep updating. The highest-return habit in the course | End of day 1 |
| **[The lesson format](docs/LESSON-FORMAT.md)** | How a 3 hour sitting is structured, and your learning log | Skim |

Reference, for when you need it:

| Doc | Covers |
| --- | --- |
| [GitHub foundations](docs/12-github-foundations.md) | Every git and GitHub word, the daily 6-button loop, and what to do when something breaks |
| [Excel to Python](docs/04-excel-to-python.md) | Formulas and fill-downs, translated. Read before week 3 |
| [SQL style guide](docs/05-sql-style-guide.md) | How your SQL should look, and the anti-patterns review will flag |
| [SEO and Search Console](docs/06-seo-and-search-console.md) | Crawl, index, rank, every tag, every exclusion reason, 10 gotchas |
| [Responsive UX](docs/07-responsive-ux.md) | Mobile first, breakpoints, type scale, touch targets, contrast |
| [Glossary](docs/08-glossary.md) | Every term in the course, defined in one line |
| [Exit rubric](docs/09-assessment.md) | What you must be able to do unaided, per week |

---

## The practice database

**[Full walkthrough with every click](cove/sql/README.md).**

You practise in **Supabase**, hosted Postgres in a browser tab, which is what Cove actually runs on.
Nothing to install. 5 files to paste and Run, once, in setup. 400 synthetic listings shaped like
Cove's real 7,199, plus 12 neighborhoods, a pull log and 260 quiz responses.

The seed is deterministic, so every solution file quotes an exact number and your 400 rows are
identical to everyone else's.

**Everything in it is synthetic.** No real address, owner, agent or listing. You cannot leak anything
by sharing a screenshot, and nothing you do can touch production.

**The one number to remember:** 117 of 400 listings carry a neighborhood tag. 283 do not. Production
is worse: 1,201 of 7,199. Every neighborhood figure you ever report has to say which population it
covers.

---

## Ground rules

1. **You write the code.** Claude explains, reviews and quizzes. It does not type your exercises. The
   repo's [`CLAUDE.md`](CLAUDE.md) puts it in mentor mode automatically, and it will refuse. That
   refusal is the feature.
2. **Numbers get a provenance sentence.** Every figure names its source, its freshness, and what it
   excludes. "3,475" is not an answer. "Median monthly rent is $3,475 across all 7,199 RentCast homes
   pulled in November 2026, which excludes any home without a listed price" is.
3. **Nothing ships from a dirty tree.** Commit, then deploy. Never the other way round.
4. **Secrets stay out of the repo.** Keys live in `.env`, which is git-ignored. A publishable key in
   the browser is fine. A secret key in the browser is an incident.
5. **One card in progress.** Ever.

## Credits

The AI coding fundamentals track is adapted from Matt Pocock's
[AI Coding Crash Course](https://www.aihero.dev/workshops/ai-coding-crash-course)
([exercise repo](https://github.com/ai-hero-dev/ai-coding-crash-course)), rewritten in our own words
and applied to SQL, Python and shipping a feature. If you want the original, against a TypeScript
codebase, take his course.

## License

MIT. See [LICENSE](LICENSE).

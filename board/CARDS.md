# The 20 cards

One per lesson. Create them on your fork's **Issues** tab, add each to the `Cove Bootcamp` board, and
set `Week` and `Skill`.

**The fast way, about 5 minutes for all 20:** paste a whole week's block below into a single new issue
titled `Week 1`. Every `- [ ]` line in a GitHub issue body becomes a real checkbox, and hovering one
gives you a **Convert to issue** button. One click per lesson, no typing. Repeat for weeks 2 to 4 and
you have 4 parent issues and 20 children.

**The thorough way, about 15 minutes:** create each one from the `Course lesson` issue template and
paste in its block. Slower, and it means you have actually read the course plan before starting it.
Most people regret skipping that.

Set these fields on every card: `Week`, `Skill`, `Hours` (your estimate, before you start), `Actual`
(what it really took), `Confidence` (Shaky / OK / Solid, set at the end).

---

## Week 1: SQL foundations, and GitHub

Milestone: `Week 1`. Labels: `week-1`, `sql`.

- [ ] **W1 D1: Reading a table** &middot; `Skill: SQL` &middot; [lesson](../week-01-sql-foundations/lessons/day-01-reading-a-table.md)
      <br/>Open a database you have never seen and pull any subset of rows and columns. Plus: repos, forks, your first commit.
      <br/>*Done when:* 7 exercises match the stated numbers; I can explain why `price / bedrooms` is wrong; the "How a query runs" artifact exists.

- [ ] **W1 D2: Filtering, and what NULL does to every answer** &middot; `Skill: SQL` &middot; [lesson](../week-01-sql-foundations/lessons/day-02-filtering-and-null.md)
      <br/>The most important lesson in week 1. Plus: branches, one per day.
      <br/>*Done when:* 8 exercises match; I can explain the 13 / 104 / 283 / 387 result from memory; the "NULL" artifact exists with my own truth table.

- [ ] **W1 D3: Aggregates and `group by`** &middot; `Skill: SQL` &middot; [lesson](../week-01-sql-foundations/lessons/day-03-aggregates-and-group-by.md)
      <br/>Your PivotTable, rebuilt. Plus: push, remotes, reading your own diff.
      <br/>*Done when:* 9 exercises match; I can state the `where` vs `having` rule in one sentence; I write `100.0 *` for a percentage without thinking.

- [ ] **W1 D4: Joins** &middot; `Skill: SQL` &middot; [lesson](../week-01-sql-foundations/lessons/day-04-joins.md)
      <br/>`VLOOKUP`, except it can multiply your rows. Plus: pull requests, diffs, `Closes #7`.
      <br/>*Done when:* 9 exercises match; I check key uniqueness before a new join unprompted; the "Cove data model" artifact exists with labelled lines.

- [ ] **W1 D5: Subqueries, CTEs and temp tables** &middot; `Skill: SQL` &middot; [lesson](../week-01-sql-foundations/lessons/day-05-subqueries-ctes-temp-tables.md)
      <br/>Building an answer in stages. Plus: issues are the board.
      <br/>*Done when:* 9 exercises match; I write CTEs by default; I can state the 3 lifetimes from memory.

---

## Week 2: SQL that earns its keep

Milestone: `Week 2`. Labels: `week-2`, `sql`.

- [ ] **W2 D1: Window functions** &middot; `Skill: SQL` &middot; [lesson](../week-02-sql-deeper/lessons/day-01-window-functions.md)
      <br/>The aggregate **and** the rows. Ranking, running totals, row-to-row comparison.
      <br/>*Done when:* 9 exercises match; I can write top-N-per-group from memory including the tiebreaker.

- [ ] **W2 D2: Medians, percentiles and distributions** &middot; `Skill: SQL` &middot; [lesson](../week-02-sql-deeper/lessons/day-02-medians-and-percentiles.md)
      <br/>Every number Cove publishes is a median. Today you learn why.
      <br/>*Done when:* 9 exercises match; I never publish a median without a count; the "Where every Cove number comes from" artifact exists.

- [ ] **W2 D3: Dates, time on market, and a forecast in SQL** &middot; `Skill: SQL` &middot; [lesson](../week-02-sql-deeper/lessons/day-03-dates-and-forecasting.md)
      <br/>Your Excel forecasting skill, ported, plus the reason the obvious chart would be a lie.
      <br/>*Done when:* 9 exercises match; I can write the gap-filled time series template from memory; I can explain survivorship bias in this table in 2 sentences.

- [ ] **W2 D4: Indexes and `EXPLAIN`** &middot; `Skill: SQL` &middot; [lesson](../week-02-sql-deeper/lessons/day-04-indexes-and-explain.md)
      <br/>Stop guessing why a query is slow. Needs `cove/sql/05-big-table.sql` run first.
      <br/>*Done when:* 9 exercises done with before-and-after plans; I know `Index Cond` from `Filter` without thinking; I have made a query slower with an index on purpose.

- [ ] **W2 D5: Schema design, views and row-level security** &middot; `Skill: SQL` &middot; [lesson](../week-02-sql-deeper/lessons/day-05-schema-views-and-rls.md)
      <br/>Why every design decision you have been querying for 2 weeks is there.
      <br/>*Done when:* 9 exercises done including the host table design; `docs/data-dictionary.md` started, 21 columns; I can tell `permission denied` from silent-zero-rows.

---

## Week 3: Python and APIs

Milestone: `Week 3`. Labels: `week-3`, `python`.

- [ ] **W3 D1: Python for people who know Excel** &middot; `Skill: Python` &middot; [lesson](../week-03-python-and-apis/lessons/day-01-python-fundamentals.md)
      <br/>Types, `None`, indentation as syntax, paths, and the 3 ways API data is incomplete.
      <br/>*Done when:* 9 exercises run; I have seen `KeyError`, `None + 1` and the `None` nested object and know which is which.

- [ ] **W3 D2: Lists, dicts, loops and functions** &middot; `Skill: Python` &middot; [lesson](../week-03-python-and-apis/lessons/day-02-data-structures-and-functions.md)
      <br/>Yesterday's loop becomes one line, and you write the first 2 loader functions.
      <br/>*Done when:* 10 exercises run; `reject_reason` and `clean_record` work on all 250 records; I write the nested-None idiom without thinking.

- [ ] **W3 D3: APIs, status codes and pagination** &middot; `Skill: API` &middot; [lesson](../week-03-python-and-apis/lessons/day-03-apis-and-pagination.md)
      <br/>No key and no network needed. The local stand-in rate-limits you and counts your quota.
      <br/>*Done when:* 10 exercises run; my `fetch_all` has a request guard; my retry never retries a 401; the "How a request becomes a row" artifact exists.

- [ ] **W3 D4: pandas, and when it is the wrong tool** &middot; `Skill: Python` &middot; [lesson](../week-03-python-and-apis/lessons/day-04-pandas-and-reshaping.md)
      <br/>The 3 things pandas is best at, and the 4 situations where reaching for it is a mistake.
      <br/>*Done when:* 10 exercises run; I pass `how=` to every merge; I know `groupby` drops NULL keys by default.

- [ ] **W3 D5: The loader** &middot; `Skill: Python` &middot; [lesson](../week-03-python-and-apis/lessons/day-05-the-loader.md)
      <br/>Everything this week in one script, safe to run twice.
      <br/>*Done when:* 10 exercises done including all 3 deliberate breakages; it runs twice with 400 listings and 117 tags unchanged; the handover note is written.

---

## Week 4: Ship a Cove feature

Milestone: `Week 4`.

- [ ] **W4 D1: Responsive UX, and writing the spec** &middot; `Skill: UX` &middot; [lesson](../week-04-cove-ship-it/lessons/day-01-responsive-ux-and-the-spec.md)
      <br/>Today you do not write the feature, you make it buildable.
      <br/>*Done when:* the spec exists with 5 parts; at least 5 holes found by the grilling, each with a decision; the issue is filed with 6 phases as a task list.

- [ ] **W4 D2: Build the neighborhood cards** &middot; `Skill: UX` &middot; [lesson](../week-04-cove-ship-it/lessons/day-02-build-the-cards.md)
      <br/>Phases 1 to 4: fetch, render, states, and the honesty rule.
      <br/>*Done when:* 12 cards render correctly for Kendall, Aventura and Morningside; all 3 non-loaded states reachable and distinct; all 22 assertions pass against **my** `cards.js`.

- [ ] **W4 D3: SEO, metadata and structured data** &middot; `Skill: SEO` &middot; [lesson](../week-04-cove-ship-it/lessons/day-03-seo-and-metadata.md)
      <br/>The page works for people. Today it starts working for machines.
      <br/>*Done when:* 4 titles under 60 and 4 descriptions in range, written by me; the metadata script is idempotent; the sitemap is generated from the database; the 3 paragraph report is honest about `/homes`.

- [ ] **W4 D4: Google Search Console** &middot; `Skill: SEO` &middot; [lesson](../week-04-cove-ship-it/lessons/day-04-search-console.md)
      <br/>Stop reasoning about what Google can see and go and look.
      <br/>*Done when:* a property is verified or I used a fallback and said which; all 4 URLs inspected with both canonicals; I have **evidence** about whether the cards are indexed.

- [ ] **W4 D5: Deploy, document, and the capstone** &middot; `Skill: UX` &middot; [lesson](../week-04-cove-ship-it/lessons/day-05-deploy-and-handover.md)
      <br/>Ship it, write the 4 documents, read your 20 log entries back.
      <br/>*Done when:* deployed and verified; `docs/data-dictionary.md` with gaps **measured**; `docs/provenance.md` with 6+ figures; the handover note under 300 words; the capstone artifact published with evidence.

---

## Cards that are not lessons

Add these 7 as you go. They are the artifact pages from
[docs/11-artifacts-as-living-explainers.md](../docs/11-artifacts-as-living-explainers.md), and they all
get `Skill: Agent`.

- [ ] **How a query runs** &middot; created W1 D1, updated W1 D2, D3, D5 and W2 D1
- [ ] **NULL, and what it does to every operator** &middot; created W1 D2, updated W1 D3, D4
- [ ] **Cove's data model** &middot; created W1 D4, updated W2 D5, W3 D5
- [ ] **Where every Cove number comes from** &middot; created W2 D2, updated every week
- [ ] **How a request becomes a row** &middot; created W3 D2, finished W3 D3 and D5
- [ ] **How Google sees Cove** &middot; created W4 D3, updated W4 D4, D5
- [ ] **4 weeks, what I can now do** &middot; the capstone, W4 D5

## Weekly review cards

Add 4. 20 minutes each, on the Friday.

- [ ] **Week 1 review** &middot; all 5 cards Done, filter the board for `Shaky`, read the 5 log entries back, and write the neighborhood cards query from memory
- [ ] **Week 2 review** &middot; same, plus the week 2 question from [the exit rubric](../docs/09-assessment.md)
- [ ] **Week 3 review** &middot; same, plus explaining the loader's idempotency without notes
- [ ] **Week 4 review** &middot; the full exit rubric, including "What is the median rent on Cove?" scored out of 8
